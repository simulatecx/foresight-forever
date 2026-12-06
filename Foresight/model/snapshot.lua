-- Foresight character snapshot: captures the live character into the plain-table shape
-- model/loadout.lua consumes. Every game read goes through Guards; missing/secret
-- values land as 0 with a note so downstream math never explodes.
--
-- API-shape caveat: Forever runs the Mainline (12.x) addon API over classic-era
-- mechanics; exact stat API indices need one beta pass (see QA checklist).

local _, HM = ...
if not HM then HM = _G.Foresight or {}; _G.Foresight = HM end

local Guards = HM.Guards
local Snapshot = {}
HM.Snapshot = Snapshot

local function statIndex(i)
    -- UnitStat indices: 1 Strength, 2 Agility, 3 Stamina, 4 Intellect, 5 Spirit.
    local v = Guards.call(_G.UnitStat, "player", i)
    return Guards.number(v) or 0
end

-- THE one source for school identities (S25). SCHOOLS: name -> GetSpellBonusDamage
-- index. SCHOOL_MASKS: the SpellEffect/gen.spells school BITMASK -> pool name
-- (single-school masks only; physical and multi-school masks return nil so consumers
-- fall back to the generic pool - honest degrade, never a guess).
local SCHOOLS = { holy = 2, fire = 3, nature = 4, frost = 5, shadow = 6, arcane = 7 }
local SCHOOL_MASKS = { [2] = "holy", [4] = "fire", [8] = "nature",
                       [16] = "frost", [32] = "shadow", [64] = "arcane" }
Snapshot.SCHOOLS = SCHOOLS
Snapshot.SCHOOL_MASKS = SCHOOL_MASKS

-- Pool name for a spell's school mask, or nil (physical/multi-school/unknown).
function Snapshot.schoolPoolName(mask)
    return type(mask) == "number" and SCHOOL_MASKS[mask] or nil
end

-- S25: RETAIN all six school totals (GetSpellBonusDamage(school) returns the TOTAL
-- for that school - generic + school-specific baked in by the client; the pool law,
-- tagged in formulas.lua F.schoolPoolLaw). best stays for back-compat consumers.
local function schoolDamagePools()
    local pools, best = {}, 0
    for name, idx in pairs(SCHOOLS) do
        local v = Guards.number(Guards.call(_G.GetSpellBonusDamage, idx)) or 0
        pools[name] = v
        if v > best then best = v end
    end
    return pools, best
end

function Snapshot.capture()
    if not _G.UnitStat then
        return nil, "not in game client"
    end
    local _, classToken = _G.UnitClass("player")
    local pools, bestPool = schoolDamagePools()
    local snapshot = {
        classToken = classToken,
        level = Guards.number(Guards.call(_G.UnitLevel, "player")) or 60,
        notes = {},
        stats = {
            strength = statIndex(1),
            agility = statIndex(2),
            stamina = statIndex(3),
            intellect = statIndex(4),
            spirit = statIndex(5),
            spellDamage = bestPool,
            schoolDamage = pools, -- S25: all six retained, not just the max
            healingPower = Guards.number(Guards.call(_G.GetSpellBonusHealing)) or 0,
            attackPower = Guards.number(Guards.call(_G.UnitAttackPower, "player")) or 0,
            rangedAttackPower = Guards.number(Guards.call(_G.UnitRangedAttackPower, "player")) or 0,
            spellCritPct = Guards.number(Guards.call(_G.GetSpellCritChance, SCHOOLS.fire)) or 0,
            meleeCritPct = Guards.number(Guards.call(_G.GetCritChance)) or 0,
            rangedCritPct = Guards.number(Guards.call(_G.GetRangedCritChance)) or 0,
            hastePct = Guards.number(Guards.call(_G.GetHaste)) or 0,
            -- Chance caps (S56): +hit from gear/talents. Secret/absent -> 0, so the
            -- caps math degrades to the BASE tables (never an error, maybe pessimistic).
            hitPct = Guards.number(Guards.call(_G.GetHitModifier)) or 0,
            spellHitPct = Guards.number(Guards.call(_G.GetSpellHitModifier)) or 0,
            -- effectiveArmor is return #2 on both the classic and mainline UnitArmor
            -- shapes; #3 exists only on classic (live-verified: #3 read 0 on Forever).
            armor = Guards.number(Guards.select(2, _G.UnitArmor, "player")) or 0,
            avoidancePct = (Guards.number(Guards.call(_G.GetDodgeChance)) or 0)
                + (Guards.number(Guards.call(_G.GetParryChance)) or 0),
            -- Pool maxima read straight off the live sheet (beta-verified 2026-10-11:
            -- the classic 10hp/stamina + 15mana/int rules hold only ABOVE the ~20 base
            -- points, so deriving pools from them overstated low levels - 340 shown vs
            -- a real 267). Deltas still use the per-point rules, marginal-only.
            maxHealth = Guards.number(Guards.call(_G.UnitHealthMax, "player")) or 0,
            maxMana = Guards.number(Guards.call(_G.UnitPowerMax, "player", 0)) or 0,
        },
        weaponSpeed = Guards.number(Guards.call(_G.UnitAttackSpeed, "player")) or 2.0,
        -- Main-hand damage range (UnitDamage #1/#2): the per-swing baseline the imbue
        -- comparison and future proc expected-values sit on.
        weaponDamageMin = Guards.number(Guards.select(1, _G.UnitDamage, "player")) or 0,
        weaponDamageMax = Guards.number(Guards.select(2, _G.UnitDamage, "player")) or 0,
        -- Ranged weapon (S59, the Orc Hunter field report: "Ranged 597 vs melee
        -- 77.2" - the ranged lens was a RAP-only index with NO weapon damage, the
        -- exact v0.34.0 melee trap). UnitRangedDamage #1/#2/#3 = speed/min/max;
        -- 0/absent (no ranged weapon) keeps the lens on its honest stat index.
        rangedSpeed = Guards.number(Guards.select(1, _G.UnitRangedDamage, "player")) or 0,
        rangedDamageMin = Guards.number(Guards.select(2, _G.UnitRangedDamage, "player")) or 0,
        rangedDamageMax = Guards.number(Guards.select(3, _G.UnitRangedDamage, "player")) or 0,
        talents = Snapshot.captureTalents(),
    }
    -- Race (racial-impact modelling): UnitRace #2 is the locale-free token ("Scourge"
    -- for Undead), #3 the numeric raceID - the generated race_racials key.
    local raceToken = Guards.select(2, _G.UnitRace, "player")
    snapshot.raceToken = type(raceToken) == "string" and raceToken or nil
    snapshot.raceId = Guards.number(Guards.select(3, _G.UnitRace, "player"))
        or (HM.Racials and HM.Racials.raceIdForToken(snapshot.raceToken)) or nil
    -- Main-hand weapon class for instant-attack normalization (SIM-engine): dagger /
    -- oneHand / twoHand. Reading your own equipped item id is never secret; nil when
    -- unavailable (headless) - consumers fall back to actual speed and say so.
    local mhId = Guards.number(Guards.call(_G.GetInventoryItemID, "player", 16))
    -- Item info rides HM.Client (core/client.lua) - the ONE namespacing swap point
    -- (the GetItemInfo live catch, 2026-10-12).
    if mhId and HM.Client then
        local equipLoc = Guards.select(9, HM.Client.getItemInfo, mhId)
        local classID = Guards.number(Guards.select(12, HM.Client.getItemInfo, mhId))
        local subclassID = Guards.number(Guards.select(13, HM.Client.getItemInfo, mhId))
        if classID == 2 then
            snapshot.weaponType = (subclassID == 15 and "dagger")
                or (equipLoc == "INVTYPE_2HWEAPON" and "twoHand") or "oneHand"
        end
        -- Weapon skill for the chance caps (S56). The equipped main-hand's skill
        -- line via C_SkillInfo (presence-detected; a shipped Forever stats addon is
        -- the API evidence - docs/SINSTATS-ANALYSIS.md). Druid IN FORM normalizes to
        -- the level cap (reproduces the known flat 5/9 form miss through the same
        -- table). Absent/unreadable -> assume trained to cap: the miss math then
        -- shows BASE miss and the train-your-weapon insight can never fire falsely.
        snapshot.weaponSkill = Snapshot.captureWeaponSkill(classToken, subclassID)
    end
    -- Dual-wield flag (white-swing miss penalty): an off-hand WEAPON, not a shield.
    local ohId = Guards.number(Guards.call(_G.GetInventoryItemID, "player", 17))
    if ohId and HM.Client then
        local ohClass = Guards.number(Guards.select(12, HM.Client.getItemInfo, ohId))
        snapshot.dualWield = (ohClass == 2) or nil
    end
    return snapshot
end

-- SkillLine ids per weapon subclass (game data; Enum.ItemWeaponSubclass order).
local WEAPON_SKILL_LINE = {
    [0] = 44,   -- 1H axe
    [1] = 172,  -- 2H axe
    [2] = 45,   -- bows
    [3] = 46,   -- guns
    [4] = 54,   -- 1H mace
    [5] = 160,  -- 2H mace
    [6] = 229,  -- polearm
    [7] = 43,   -- 1H sword
    [8] = 55,   -- 2H sword
    [10] = 136, -- staff
    [13] = 162, -- fist/unarmed
    [15] = 173, -- dagger
    [16] = 176, -- thrown
    [18] = 226, -- crossbow
    [19] = 228, -- wand
}
local UNARMED_LINE = 162

function Snapshot.captureWeaponSkill(classToken, subclassID)
    local getLine = _G.C_SkillInfo and _G.C_SkillInfo.GetSkillLineInfoByID
    local level = Guards.number(Guards.call(_G.UnitLevel, "player")) or 60
    local cap = level * 5
    if not getLine then return cap end
    local lineId = WEAPON_SKILL_LINE[subclassID] or UNARMED_LINE
    if classToken == "DRUID" then
        local form = Guards.number(Guards.call(_G.GetShapeshiftForm)) or 0
        if form > 0 then return cap end -- form attacks normalize (flat 5/9)
    end
    local info = Guards.call(getLine, lineId)
    if type(info) == "table" then
        local rank = Guards.number(info.rank) or 0
        local mod = Guards.number(info.modifier) or 0
        if rank > 0 then return rank + mod end
    end
    return cap
end

-- Active consumable buffs we know (CONSUME-buffs, secret-safe): spellId is NeverSecret,
-- so probing the generated buffsBySpell index via C_UnitAuras.GetPlayerAuraBySpellID is
-- legal everywhere; in aura-secret contexts we degrade to none (display-only law) since
-- aura VALUES (expiry) may be secret. Returns { {spellId, itemId, expirationTime?} }.
function Snapshot.captureActiveBuffs()
    local found = {}
    local index = HM.gen and HM.gen.buffsBySpell
    local getAura = _G.C_UnitAuras and _G.C_UnitAuras.GetPlayerAuraBySpellID
    if not (index and getAura) or Guards.aurasSecret() then return found end
    for spellId, itemId in pairs(index) do
        local aura = Guards.call(getAura, spellId)
        if aura then
            found[#found + 1] = {
                spellId = spellId, itemId = itemId,
                expirationTime = type(aura) == "table"
                    and Guards.number(aura.expirationTime) or nil,
            }
        end
    end
    table.sort(found, function(a, b) return a.spellId < b.spellId end)
    return found
end

-- Current talent allocation. On Forever this walks C_Traits and maps each purchased
-- node's spell back to our generated talent id (via spellRanks); on a classic client it
-- falls back to the old globals. All reads route through the TalentAPI adapter.
function Snapshot.captureTalents()
    local talents = {}
    if not (HM.TalentAPI and HM.TalentAPI.available()) then
        return talents -- headless, or no talent surface: verify tracks the API shape
    end
    for _, t in ipairs(HM.TalentAPI.captureSelected() or {}) do
        if (t.rank or 0) > 0 then
            talents[#talents + 1] = {
                talentId = t.talentId, nodeId = t.nodeID, rank = t.rank, maxRank = t.maxRank,
                name = t.name, spellID = t.spellID,
                tier = t.tier, column = t.column, -- present only on the classic fallback
            }
        end
    end
    return talents
end

return Snapshot
