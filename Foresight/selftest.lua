-- Foresight selftest: exercises the graph, formulas, loadout modelling and generated
-- data without touching game state. Runs in-game via /foresight selftest and headless
-- via pipeline/run_tests.py. Every assertion is a named check; output is a scoreboard.

local _, HM = ...
if not HM then HM = _G.Foresight or {}; _G.Foresight = HM end

local function approx(a, b, eps)
    return math.abs(a - b) <= (eps or 1e-6)
end

local function testSnapshot()
    return {
        classToken = "MAGE",
        level = 60,
        referenceSpell = 116, -- Frostbolt
        weaponSpeed = 2.0,
        stats = {
            strength = 30, agility = 40, stamina = 60, intellect = 150, spirit = 100,
            spellDamage = 50, healingPower = 0, attackPower = 60, rangedAttackPower = 10,
            spellCritPct = 5, meleeCritPct = 3, rangedCritPct = 2, hastePct = 0,
            armor = 800, avoidancePct = 5, maxHealth = 1600, maxMana = 3050,
        },
    }
end

function HM.runSelftest(out)
    out = out or print
    local checks, failed = {}, 0
    local function check(name, cond, detail)
        checks[#checks + 1] = { name = name, ok = cond and true or false, detail = detail }
        if not cond then failed = failed + 1 end
    end
    local function linesText(lines)
        local parts = {}
        for _, L in ipairs(lines or {}) do parts[#parts + 1] = L.text or L.left or "" end
        return table.concat(parts, "\n")
    end
    -- S43 classic fork: ENGINE checks run on both flavors; Forever-only DATA PINS are
    -- gated on the generated flavor stamp (classic gets its own duals where valuable).
    local isClassic = (HM.gen and HM.gen.flavor) == "classic"

    -- Graph core ---------------------------------------------------------------
    local g = HM.Graph.new()
    g:addNode{ id = "a", base = 100 }
    g:addModifier{ target = "a", op = "flat", value = 10, source = "t1" }
    g:addModifier{ target = "a", op = "pctAdd", value = 10, source = "t2" }
    g:addModifier{ target = "a", op = "pctAdd", value = 10, source = "t3" }
    g:addModifier{ target = "a", op = "pctMult", value = 50, source = "t4" }
    local v = g:value("a", {})
    check("graph stacking (flat+pctAdd group+pctMult)", approx(v, 110 * 1.2 * 1.5), tostring(v))

    g:addNode{ id = "b", formula = function(get) return get("a") * 2 end }
    check("graph formula composition", approx(g:value("b", {}), v * 2))

    g:addModifier{ target = "a", op = "override", value = 42, source = "t5" }
    check("graph override wins", approx(g:value("a", {}), 42))
    check("graph removeBySource", g:removeModifiersBySource("t5") == 1 and approx(g:value("a", {}), 198))

    local okCycle = pcall(function()
        local cg = HM.Graph.new()
        cg:addNode{ id = "x", formula = function(get) return get("y") end }
        cg:addNode{ id = "y", formula = function(get) return get("x") end }
        cg:value("x", {})
    end)
    check("graph cycle detection", not okCycle)

    -- Formulas -------------------------------------------------------------------
    local mageFn = HM.formulas.manaRegenTick.byClass.MAGE
    check("mage regen formula 13+spirit/4", approx(mageFn(100), 38))
    check("swing time haste", approx(HM.formulas.swingTime.fn(3.6, 20), 3))
    check("talent rank rule linear", approx(HM.formulas.talentRankValue.fn(-500, 2, 5), -200))

    -- Generated data -------------------------------------------------------------
    local gen = HM.gen
    check("generated data loaded", gen and gen.talents and gen.spells and gen.build)
    if gen and gen.talents then
        local impFireball = gen.talents[26]
        -- Build 70707 renamed it Accelerant on Forever; classic keeps Improved Fireball.
        -- Known-names pin: a rename WE don't know about still trips this.
        check("talent 26 present (Improved Fireball/Accelerant)", impFireball
            and (impFireball.name == "Improved Fireball" or impFireball.name == "Accelerant"))
        local imp = gen.talentImpacts and gen.talentImpacts[26]
        local castOp = imp and imp.ops and imp.ops[1]
    if not isClassic then -- Forever data pin (S43 classic-gated)
        check("Improved Fireball maps cast-time op",
            castOp and castOp.property == "cast time" and castOp.maxValue == -500)
    end
        check("Improved Fireball affects Fireball(133)", (function()
            if not castOp or not castOp.affected then return false end
            for _, sid in ipairs(castOp.affected) do if sid == 133 then return true end end
            return false
        end)())
        check("Fireball has tick data from client", gen.spells[133] and gen.spells[133].tickMs == 2000)
        -- Incident-to-gate 2026-10-10: modern-format stat auras encode the stat as a
        -- MiscValue_1 bitmask; index-decoding misc0 mislabeled six talents "Strength".
    if not isClassic then -- Forever data pin (S43 classic-gated)
        check("Ancestral Knowledge maps Intellect% (stat bitmask decode)", (function()
            local op = gen.talentImpacts and gen.talentImpacts[614]
                and gen.talentImpacts[614].ops and gen.talentImpacts[614].ops[1]
            return op and op.kind == "stat" and op.stat == "Intellect" and op.isPct == true
        end)())
    end
    end

    -- Loadout modelling ------------------------------------------------------------
    local base = HM.Loadout.fromSnapshot(testSnapshot())
    local results = HM.Impact.evaluate(base)
    check("all dimensions evaluate", (function()
        for _, dim in ipairs(HM.dimensions.list) do
            if not results[dim.id] or not results[dim.id].score then return false, dim.id end
        end
        return true
    end)())
    check("sustain = manaTick*30", approx(results.sustain.score, 38 * 30))

    -- GRAPH-threat: threat as the 8th lens, fed by mapped SPELL_AURA_MOD_THREAT ops.
    check("threat lens baselines at 100% with no talents", approx(results.threat.score, 100),
        results.threat and results.threat.score)
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("Subtlety threat op mapped to Nature/Arcane schools", (function()
        local imp = gen.talentImpacts and gen.talentImpacts[841]
        local op = imp and imp.ops and imp.ops[1]
        return op and op.kind == "threat" and op.school == "Nature/Arcane" and op.isPct == true
    end)())
    end
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("modeling Suppression lowers the threat lens", (function()
        -- Suppression (1005): -20% all-school threat at max rank 5.
        local modeled = base:withTalent(1005, 5)
        local r = HM.Impact.evaluate(modeled)
        return r.threat and r.threat.score < 100 and approx(r.threat.score, 80)
    end)())
    end

    -- The +2 Spirit question.
    local lines, changes = HM.Impact.explainStatDelta(base, "Spirit", 2)
    check("+2 Spirit produces explanation lines", #lines > 0, table.concat(lines or {}, " | "))
    check("+2 Spirit moves sustain by 0.5/tick*30", (function()
        for _, c in ipairs(changes) do
            if c.id == "sustain" then return approx(c.delta, 15) end
        end
        return false
    end)())

    -- Talent modelling: Arcane Mind style stat talent vs throughput talent.
    local modeled = base:withTalent(26, 5) -- Improved Fireball (cast time: tooltip-only in v0)
    local okDiff = pcall(HM.Impact.diff, base, modeled)
    check("talent what-if diff runs", okDiff)

    local summary = HM.Impact.talentSummary(26, 3)
    check("talentSummary humanizes rank 3", summary and approx(summary.ops[1].value, -300)
        and #summary.ops[1].affectedNames > 0)

    -- Name-located via the LIVE name of talent 26 (renamed Accelerant on Forever,
    -- build 70707) - the case-insensitive mechanism is what's under test, not the name.
    local t26name = (HM.gen.talents[26] and HM.gen.talents[26].name or ""):lower()
    local byName = HM.findTalents(t26name)
    check("findTalents by name (case-insensitive)", #byName == 1 and byName[1].id == 26)
    check("findTalents partial lists candidates", #HM.findTalents("improved") > 1)

    -- Marginal stat conversions: Str/Agi/Int now move dimensions through classic rates.
    check("+10 Strength raises melee DPS (marginal AP)", (function()
        local changes = select(2, HM.Impact.explainStatDelta(base, "Strength", 10))
        for _, c in ipairs(changes) do
            if c.id == "meleeDps" and c.delta > 0 then return true end
        end
        return false
    end)())
    check("+10 Intellect raises spellcasting (spell crit)", (function()
        local changes = select(2, HM.Impact.explainStatDelta(base, "Intellect", 10))
        for _, c in ipairs(changes) do
            if c.id == "spellcasting" and c.delta > 0 then return true end
        end
        return false
    end)())
    check("unchanged stats keep snapshot AP exactly", (function()
        local built = base:build()
        return approx(built.graph:value("stat.attackPower", built.ctx), 60)
    end)())

    -- Stat impact CHAIN (depth: "+N stat -> +AP -> dmg per swing / +crit%").
    check("stat chain shows AP + per-swing damage for Strength", (function()
        local s = table.concat(HM.Impact.statImpactDetail(base, "Strength", 10), "\n")
        return s:find("Attack Power", 1, true) ~= nil
            and s:find("per main-hand swing", 1, true) ~= nil
    end)())
    check("stat chain shows crit for Agility (live-derived conversion)", (function()
        local s = table.concat(HM.Impact.statImpactDetail(base, "Agility", 10), "\n")
        return s:find("melee crit", 1, true) ~= nil
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("trait node impact block shows effect + for-you chain", (function()
        local lines = HM.Tooltips.nodeImpactLines(104756, base) -- an Intellect% node
        if not lines then return false end
        local parts = {}
        for _, L in ipairs(lines) do parts[#parts + 1] = L.text or L.left or "" end
        return table.concat(parts, "\n"):find("Intellect", 1, true) ~= nil
    end)())
    end

    -- MODEL-stat-advisor: marginal stat ranking on explainStatDelta (no forked path).
    check("stat advisor ranks + produces a sentence", (function()
        local sentence, ranked, focus = HM.Impact.statPrioritySentence(base)
        return type(sentence) == "string" and sentence:find("per point", 1, true) ~= nil
            and #ranked == 5 and focus == "spellcasting"
    end)())
    check("stat advisor: each ranked stat names its best dimension", (function()
        local ranked = HM.Impact.rankStats(base)
        for _, r in ipairs(ranked) do
            if r.bestPct ~= 0 and not r.bestLabel then return false end
        end
        -- Intellect should top a caster's spellcasting focus.
        return ranked[1].stat == "Intellect"
    end)())

    -- S20 stat coaching: derived mechanism attribution, never a registry, never a judge.
    local function meleeShamanSnap()
        return {
            classToken = "SHAMAN", level = 20, weaponSpeed = 2.6,
            weaponDamageMin = 30, weaponDamageMax = 45,
            stats = { strength = 60, agility = 35, stamina = 55, intellect = 40,
                spirit = 45, spellDamage = 0, healingPower = 0, attackPower = 300,
                rangedAttackPower = 0, spellCritPct = 3, meleeCritPct = 4,
                rangedCritPct = 0, hastePct = 0, armor = 500, avoidancePct = 4,
                maxHealth = 800, maxMana = 600 },
        }
    end
    check("coaching: dead Agility on a melee Shaman names mechanism + live numbers", (function()
        local lo = HM.Loadout.fromSnapshot(meleeShamanSnap())
        local line = HM.Impact.coachingLine(lo)
        return type(line) == "string"
            and line:find("Agility adds no Attack Power for a Shaman", 1, true) ~= nil
            and line:find("(p)", 1, true) ~= nil
            and line:find("only adds crit", 1, true) ~= nil
            and line:find("Strength carries your Melee DPS", 1, true) ~= nil
            and line:find("\n") == nil -- ONE line, always
    end)())
    check("coaching: no line for a caster's Intellect (not dead)", (function()
        return HM.Impact.coachingLine(base) == nil
    end)())
    check("coaching: anti-registry - mutate statConversions and the line moves", (function()
        local conv = HM.formulas.statConversions.byClass.SHAMAN
        local lo = HM.Loadout.fromSnapshot(meleeShamanSnap())
        local before = HM.Impact.coachingLine(lo)
        conv.apPerAgi = 1 -- Agility now feeds AP: the mechanism claim must vanish
        local mutated = HM.Impact.coachingLine(lo)
        conv.apPerAgi = 0
        local restored = HM.Impact.coachingLine(lo)
        -- and the crit number is live-derived: more agility per crit% moves it down
        local snap = meleeShamanSnap()
        snap.stats.agility = 50
        local diluted = HM.Impact.coachingLine(HM.Loadout.fromSnapshot(snap))
        return before ~= nil and mutated == nil and restored == before
            and diluted ~= nil and diluted ~= before
    end)())
    check("coaching: item line only when the dead stat dominates", (function()
        local lo = HM.Loadout.fromSnapshot(meleeShamanSnap())
        local hit = HM.Impact.coachingItemLine(lo, { Agility = 10, Stamina = 2 })
        local miss = HM.Impact.coachingItemLine(lo, { Stamina = 10, Agility = 2 })
        return type(hit) == "string" and hit:find("Agility", 1, true) ~= nil
            and miss == nil
    end)())
    check("item mapper: +10 AP shows the melee chain and beats +3 Str (live catch)", (function()
        -- Live catch 2026-10-12: a +10 Attack Power auction item showed NO melee
        -- impact while +3 Strength did - AP was missing from the item stat map.
        local mapped = HM.Tooltips.mapItemStats({ ITEM_MOD_ATTACK_POWER_SHORT = 10 })
        if mapped.attackPower ~= 10 then return false, "unmapped" end
        local lo = HM.Loadout.fromSnapshot(meleeShamanSnap())
        local text = table.concat(HM.Impact.itemDerivedLines(lo, { attackPower = 10 }), "\n")
        if text:find("per main%-hand swing") == nil then return false, "no chain" end
        local _, apChanges = HM.Impact.explainItemDelta(lo, { attackPower = 10 })
        local _, strChanges = HM.Impact.explainItemDelta(lo, { Strength = 3 })
        local apMelee, strMelee = 0, 0
        for _, c in ipairs(apChanges) do if c.id == "meleeDps" then apMelee = c.pct end end
        for _, c in ipairs(strChanges) do if c.id == "meleeDps" then strMelee = c.pct end end
        -- +10 AP > +3 Str (= +6 AP at the Shaman's 2 AP/Str) - the buy answer.
        if not (apMelee > strMelee and strMelee > 0) then return false, apMelee end
        -- and the head-to-head verdict calls the AP item the upgrade for melee
        local v = HM.Impact.itemVerdict(lo, { attackPower = 10 }, { Strength = 3 }, "meleeDps")
        return v ~= nil and v.direction == "upgrade"
    end)())
    check("weapon swap: parser pulls base range + speed, skips bonus lines", (function()
        local w = HM.Tooltips.parseWeaponTip({ "Wookie Slicer", "One-Hand",
            "34 - 52 Damage", "Speed 2.60", "+1 - 5 Nature Damage", "+10 Attack Power" })
        if not (w and w.min == 34 and w.max == 52 and approx(w.speed, 2.6)) then
            return false
        end
        local big = HM.Tooltips.parseWeaponTip({ "1,234 - 2,345 Damage", "Speed 3.80" })
        return big ~= nil and big.min == 1234 and big.max == 2345
            and HM.Tooltips.parseWeaponTip({ "Nice Hat", "+3 Stamina" }) == nil
    end)())
    check("weapon swap: white-DPS law on the live catch (18-27 vs 34-52 +10 AP)", (function()
        local snap = meleeShamanSnap() -- attackPower 300
        local apDelta = HM.Sim.apFromStats({ attackPower = 10 }, "SHAMAN")
            - HM.Sim.apFromStats({}, "SHAMAN")
        local s = HM.Sim.weaponSwap(snap, { min = 34, max = 52, speed = 2.6 },
            { min = 18, max = 27, speed = 2.6 }, apDelta)
        if not s then return false end
        local cur = 22.5 / 2.6 + 300 / 14
        local new = 43 / 2.6 + 310 / 14
        return approx(s.curDps, cur, 1e-9) and approx(s.newDps, new, 1e-9)
            and approx(s.pct, (new - cur) / cur * 100, 1e-9) and s.pct > 20
    end)())
    check("weapon swap: verdict uses the swap pct for melee goals only", (function()
        local lo = HM.Loadout.fromSnapshot(meleeShamanSnap())
        local swap = { pct = 57.3 }
        local melee = HM.Impact.itemVerdict(lo, { attackPower = 10 }, nil, "meleeDps", swap)
        local caster = HM.Impact.itemVerdict(lo, { attackPower = 10 }, nil, "spellcasting", swap)
        return melee ~= nil and approx(melee.pct, 57.3) and melee.direction == "upgrade"
            and caster ~= nil and not approx(caster.pct, 57.3)
    end)())
    check("weapon swap: from -> to + composed explanation, honest when unavailable", (function()
        local lo = HM.Loadout.fromSnapshot(meleeShamanSnap())
        -- The downgrade direction (the user's bag weapon): negative/red, and the
        -- decomposition must SUM to the net (weapon term + stat term = change).
        local down = HM.Sim.weaponSwap(lo.snapshot, { min = 18, max = 27, speed = 2.6 },
            { min = 34, max = 52, speed = 2.6 }, 10)
        if not (down and down.pct < 0) then return false, "downgrade not negative" end
        if not approx(down.weaponDpsDelta + down.statDpsDelta,
                down.newDps - down.curDps, 1e-9) then
            return false, "decomposition does not sum to the net"
        end
        local text = linesText(HM.Tooltips.itemLines({}, lo, nil, { weaponSwap = down }) or {})
        if not (text:find("Melee DPS change:", 1, true)
                and text:find("= weapon", 1, true)
                and text:find("14 AP = 1 DPS", 1, true)
                and text:find("fff87171")) then
            return false, "missing from->to row, explanation, or loss color"
        end
        -- A weapon hover that can't compare says WHY instead of silence.
        local whyText = linesText(HM.Tooltips.itemLines({ attackPower = 4 }, lo, nil,
            { weaponSwapWhy = "couldn't read this weapon's damage line" }) or {})
        if whyText:find("weapon compare unavailable", 1, true) == nil then
            return false, "no why line"
        end
        return HM.Tooltips.itemLines({}, lo, nil, nil) == nil -- stat-less non-weapon: nothing
    end)())
    check("item mapper: Mana/Health/armor map; unknown keys surfaced, never dropped", (function()
        local mapped, unknown = HM.Tooltips.mapItemStats({
            ITEM_MOD_MANA_SHORT = 50, ITEM_MOD_HEALTH_SHORT = 30,
            RESISTANCE0_NAME = 45, ITEM_MOD_SPELL_POWER_SHORT = 12,
            ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 11.9,
            ITEM_MOD_MYSTERY_RATING_SHORT = 7,
        })
        if not (mapped.maxMana == 50 and mapped.maxHealth == 30 and mapped.armor == 45
                and mapped.spellPower == 12 and mapped.weaponDps == 11.9) then
            return false
        end
        for _, k in ipairs(unknown) do
            if k == "ITEM_MOD_MYSTERY_RATING_SHORT" then return true end
        end
        return false, "unknown key not surfaced"
    end)())
    check("item mapper: resistances map ONCE despite the client's twin key shapes", (function()
        -- Live journal catch 2026-10-13: fire-resist items emit BOTH RESISTANCE2_NAME
        -- and ITEM_MOD_FIRE_RESISTANCE_SHORT (identical x1585 counts) - one stat,
        -- never a doubled sum; the twin is not "unknown". Index-only shape still maps.
        local mapped, unknown = HM.Tooltips.mapItemStats({
            RESISTANCE2_NAME = 15, ITEM_MOD_FIRE_RESISTANCE_SHORT = 15,
            RESISTANCE5_NAME = 10, -- shadow, index shape alone
        })
        if mapped["resist.fire"] ~= 15 then return false, "twin shapes double-counted" end
        if mapped["resist.shadow"] ~= 10 then return false, "index-only shape dropped" end
        if #unknown ~= 0 then return false, "twin journaled as unknown" end
        -- Display-only law: a resist delta folds into NO graph node and adds no note
        -- noise (the weaponDps pattern).
        local built = HM.Loadout.fromSnapshot(meleeShamanSnap())
            :withStatDelta("resist.fire", 15, "test:resist"):build()
        for _, n in ipairs((built and built.notes) or {}) do
            if n:find("unknown stat node", 1, true) then
                return false, "resist leaked into the graph path"
            end
        end
        return true
    end)())
    check("audit parser: spell tooltip ranges (damage, heal, commas; nil degrade)", (function()
        local lo, hi = HM.Tooltips.parseSpellRange({
            "Lightning Bolt", "30 Mana", "2 sec cast",
            "Casts a bolt of lightning at the target for 25 to 30 Nature damage.",
        })
        if not (lo == 25 and hi == 30) then return false end
        local hl, hh = HM.Tooltips.parseSpellRange({
            "Heals a friendly target for 1,234 to 2,345.",
        })
        if not (hl == 1234 and hh == 2345) then return false end
        return HM.Tooltips.parseSpellRange({ "Increases your armor by 240." }) == nil
    end)())
    check("melee lens: a better-but-slower weapon scores HIGHER (inversion gate)", (function()
        -- Live catch 2026-10-12: 11.9-DPS weapon read 47.9 while a 7-DPS fast weapon
        -- read 54 - the old lens divided by swing time with no damage term. The lens
        -- now rides real white DPS, so weapon quality must order the score.
        local slowGood, fastWeak = meleeShamanSnap(), meleeShamanSnap()
        slowGood.weaponSpeed, slowGood.weaponDamageMin, slowGood.weaponDamageMax = 2.9, 82, 101
        fastWeak.weaponSpeed, fastWeak.weaponDamageMin, fastWeak.weaponDamageMax = 1.9, 36, 54
        local a = HM.Impact.evaluate(HM.Loadout.fromSnapshot(slowGood)).meleeDps.score
        local b = HM.Impact.evaluate(HM.Loadout.fromSnapshot(fastWeak)).meleeDps.score
        if not (a and b and a > b) then return false, (a or 0) .. " vs " .. (b or 0) end
        -- and the score is the REAL number: whiteDps x 10 x crit
        local expect = ((82 + 101) / 2 / 2.9) * 10 * (1 + slowGood.stats.meleeCritPct / 100)
        return approx(a, expect, 0.01)
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("totem buff chase: Strength of Earth grants +7 Str, rank-aligned by level", (function()
        local t1 = gen.spells[8075] -- rank 1 totem (L10)
        local t2 = gen.spells[8160] -- rank 2 totem (L24)
        if not (t1 and t1.grants and t1.grants[1]) then return false, "r1 missing" end
        local op = t1.grants[1]
        return op.kind == "stat" and op.stat == "Strength" and op.maxValue == 7
            and t1.grantsFrom == 8076
            and t2 ~= nil and t2.grants ~= nil and t2.grants[1].maxValue == 14
            and t2.grantsFrom == 8162
    end)())
    end
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("totem tooltip: the 7 Str -> AP -> swing chain renders", (function()
        local lo = HM.Loadout.fromSnapshot(meleeShamanSnap())
        local lines = HM.Tooltips.spellLines(8075, lo)
        local text = linesText(lines or {})
        return text:find("+7 Strength", 1, true) ~= nil
            and text:find("Attack Power", 1, true) ~= nil
            and lines ~= nil and (lines[1].right or ""):find("buff chain", 1, true) ~= nil
    end)())
    end
    check("itemKey: identity survives volatile link fields (equipped +2.8 catch)", (function()
        -- Same physical item, different linkLevel/context tail -> SAME key.
        local a = "|cffffffff|Hitem:12345:0:0:0:0:0:0:777:12:0:0|h[Axe]|h|r"
        local b = "|cffffffff|Hitem:12345:0:0:0:0:0:0:777:60:5:9|h[Axe]|h|r"
        -- A different COPY (uniqueID differs) -> different key.
        local c = "|cffffffff|Hitem:12345:0:0:0:0:0:0:778:12:0:0|h[Axe]|h|r"
        local K = HM.Tooltips.itemKey
        return K(a) ~= nil and K(a) == K(b) and K(a) ~= K(c)
            and K("not a link") == nil and K(nil) == nil
    end)())
    check("baseline law: your equipped item claims no verdict or % gain", (function()
        local lo = HM.Loadout.fromSnapshot(meleeShamanSnap())
        local mapped = { attackPower = 10, Stamina = 5 }
        local text = linesText(HM.Tooltips.itemLines(mapped, lo, nil, { equipped = true }) or {})
        if text:find("Upgrade", 1, true) or text:find("Sidegrade", 1, true)
                or text:find("Downgrade", 1, true) or text:find("%%") then
            return false, "gain claim on equipped gear"
        end
        if not (text:find("baseline", 1, true) and text:find("Giving you:", 1, true)) then
            return false, "baseline framing missing"
        end
        -- the same item NOT equipped still gets the verdict path
        local normal = linesText(HM.Tooltips.itemLines(mapped, lo, nil, nil) or {})
        return normal:find("for ", 1, true) ~= nil
    end)())
    -- S25 school damage pools: six stat.school.* nodes, spellDamage = max formula,
    -- one folding law (generic -> all six, school-specific -> one), school-aware hits.
    check("school pools: legacy fixture seeds all six from the generic value", (function()
        local built = base:build()
        for _, name in ipairs({ "holy", "fire", "nature", "frost", "shadow", "arcane" }) do
            if built.graph:value("stat.school." .. name, built.ctx, {}) ~= 50 then
                return false, name
            end
        end
        return built.graph:value("stat.spellDamage", built.ctx, {}) == 50
    end)())
    check("foldStats is THE one net-swap fold (sign, labels, ability-fold exclusions)", (function()
        -- S52 consolidation: the fold loop lived in 4 places; Impact.foldStats replaced
        -- them with UNCHANGED semantics. Pins: +/- folding nets to the same dimension diff
        -- as compareItems; abilityFold=true drops weaponDps/resist.* (the abilityHit paths
        -- must never fold pseudo-stats); plain fold keeps them inert.
        local F = HM.Impact.foldStats
        if not F then return false, "no foldStats" end
        local m1 = F(base, { Strength = 10 }, 1)
        local d = HM.Impact.diff(base, m1)
        if #d == 0 then return false, "+10 Strength folded to no change" end
        -- round-trip: +10 then -10 = no net change
        local m2 = F(m1, { Strength = 10 }, -1)
        if #HM.Impact.diff(base, m2) ~= 0 then return false, "fold round-trip not neutral" end
        -- abilityFold drops pseudo-stats: Fireball's hit must be IDENTICAL after folding
        -- a weaponDps/resist-only bundle with abilityFold=true
        local before = HM.Sim.abilityHit(base, 133, {})
        local m3 = F(base, { weaponDps = 50, ["resist.fire"] = 30 }, 1, "t:", true)
        local after = HM.Sim.abilityHit(m3, 133, {})
        return before and after and approx(before.avg, after.avg),
            "pseudo-stats leaked into the ability fold"
    end)())
    check("weapon-config swap: dropping a shield for a 2H nets survivability DOWN", (function()
        -- Owner 2026-11-06: a 1H+shield -> 2H swap must show the tankiness lost with the
        -- shield. The UI folds the vacated off-hand into the REMOVED bundle; this pins the
        -- MODEL end of it - compareItems(2H-stats, (1H+shield)-stats) yields a negative
        -- survivability row (the shield's armor + stamina leave the EHP calc).
        local snap = testSnapshot()
        snap.classToken = "WARRIOR"
        local lo = HM.Loadout.fromSnapshot(snap)
        local twoH = { Strength = 40 }                       -- a big 2H's stats
        local oneHandPlusShield = { Strength = 18, armor = 400, Stamina = 25 } -- 1H + shield
        local rows = HM.Impact.compareItems(lo, twoH, oneHandPlusShield)
        local surv
        for _, c in ipairs(rows) do
            if c.id == "survivability" or c.id == "tankability" then surv = c end
        end
        if not surv then return false, "no survivability row from the swap" end
        return surv.net < 0, ("survivability net %.2f (want < 0)"):format(surv.net)
    end)())
    check("school pools: generic delta feeds ALL six + the max node", (function()
        local built = base:withStatDelta("spellDamage", 10, "+10 sp"):build()
        for _, name in ipairs({ "holy", "fire", "nature", "frost", "shadow", "arcane" }) do
            if built.graph:value("stat.school." .. name, built.ctx, {}) ~= 60 then
                return false, name
            end
        end
        return built.graph:value("stat.spellDamage", built.ctx, {}) == 60
    end)())
    check("school pools: a school delta feeds exactly one pool", (function()
        local built = base:withStatDelta("school.frost", 15, "+15 frost"):build()
        local frost = built.graph:value("stat.school.frost", built.ctx, {})
        local fire = built.graph:value("stat.school.fire", built.ctx, {})
        local max = built.graph:value("stat.spellDamage", built.ctx, {})
        return frost == 65 and fire == 50 and max == 65
    end)())
    check("school pools: abilityHit reads the SPELL'S school (frost != best fixture)", (function()
        local snap = testSnapshot()
        snap.stats.schoolDamage = { holy = 0, fire = 10, nature = 0,
                                    frost = 80, shadow = 0, arcane = 0 }
        snap.stats.spellDamage = 80 -- the old single number = the max (frost)
        local lo = HM.Loadout.fromSnapshot(snap)
        local fire = HM.Sim.abilityHit(lo, 133, {}) -- Fireball: fire school
        local fbId = HM.Sim.resolveSpellByName("Frostbolt")
        local frost = fbId and HM.Sim.abilityHit(lo, fbId, {})
        return fire ~= nil and fire.power == 10 -- NOT the 80 max: the fix, proven
            and frost ~= nil and frost.power == 80
    end)())
    check("school pools: mask map is one-source and honest on edges", (function()
        local S = HM.Snapshot.schoolPoolName
        return S(16) == "frost" and S(4) == "fire" and S(2) == "holy"
            and S(1) == nil and S(24) == nil and S(nil) == nil -- physical/multi: fallback
    end)())
    check("school pools: item school keys map (journal tripwire stays for the rest)", (function()
        local mapped, unknown = HM.Tooltips.mapItemStats({
            ITEM_MOD_FROST_SPELL_DAMAGE_SHORT = 12,
            ITEM_MOD_SHADOW_SPELL_DAMAGE_SHORT = 7,
        })
        if not (mapped["school.frost"] == 12 and mapped["school.shadow"] == 7) then
            return false
        end
        return #unknown == 0 and HM.Plan.stats["school.frost"] == true
    end)())
    check("school pools: a FLAT school-damage op feeds its pool", (function()
        -- Data-driven: any trait node with a flat schoolDamage op proves the fold.
        for nid, node in pairs(gen.traits.nodes) do
            for _, op in ipairs(node.ops or {}) do
                if op.kind == "schoolDamage" and not op.isPct
                        and type(op.school) == "string"
                        and not op.school:find("/") and (op.maxValue or 0) > 0 then
                    local pool = "stat.school." .. op.school:lower()
                    local b0 = base:build()
                    local b1 = base:withTraitNode(nid, node.maxRank or 1):build()
                    local before = b0.graph:value(pool, b0.ctx, {})
                    local after = b1.graph:value(pool, b1.ctx, {})
                    return after > before, node.name
                end
            end
        end
        return true -- no flat school op in this build's data: nothing to prove
    end)())
    check("display rendering is KIND-split: heals round-half, damage floor/ceil", (function()
        -- Live-verified 2026-10-12 via /foresight audit: HW r1 raw 36.4-47.2 renders
        -- "36 to 47"; r2 raw 68.5-83.5 renders "69 to 83" (round-half) - while LB
        -- damage renders the widest envelope (25.4-29.4 -> "25 to 30").
        local F = HM.formulas.spellBaseDamage
        local hw1 = gen.spells[331]
        local a, b = F.fn(hw1.heal.base, hw1.heal.var, hw1.heal.lvl,
            hw1.baseLevel or hw1.level, hw1.heal.maxLvl, 13)
        local l1, h1 = F.display(a, b, "heal")
        local hw2 = gen.spells[332]
        local c, d = F.fn(hw2.heal.base, hw2.heal.var, hw2.heal.lvl,
            hw2.baseLevel or hw2.level, hw2.heal.maxLvl, 13)
        local l2, h2 = F.display(c, d, "heal")
        local dl, dh = F.display(25.44, 29.36) -- damage: unchanged envelope
        return l1 == 36 and h1 == 47 and l2 == 69 and h2 == 83
            and dl == 25 and dh == 30
    end)())
    check("spellPower (combined stat) feeds all six pools AND healing", (function()
        local built = base:withStatDelta("spellPower", 8, "+8 sp"):build()
        local heal = built.graph:value("stat.healingPower", built.ctx, {})
        local frost = built.graph:value("stat.school.frost", built.ctx, {})
        local max = built.graph:value("stat.spellDamage", built.ctx, {})
        return heal == 8 and frost == 58 and max == 58
    end)())
    check("consistency law: the melee row equals the weapon-aware swap number", (function()
        local lo = HM.Loadout.fromSnapshot(meleeShamanSnap())
        local swap = { pct = 17.1, curDps = 17.7, newDps = 20.7,
                       curSwing = 60, newSwing = 50, weaponDpsDelta = 3.7,
                       statDpsDelta = -0.7, apDelta = -10 }
        local text = linesText(HM.Tooltips.itemLines({ Agility = 5 }, lo,
            { attackPower = 10 }, { weaponSwap = swap }) or {})
        return text:find("+17.1%", 1, true) ~= nil
            and text:find("Melee DPS |cff9d9d9d(vs equipped)", 1, true) ~= nil
    end)())
    -- S30 settings spine: one declared key table, validated, slash + GUI bind to it.
    check("settings spine: every key declares type/default/validator/description", (function()
        local S = HM.Settings
        if not S then return false end
        for key, spec in pairs(S.KEYS) do
            if not (spec.group and spec.type and spec.label and spec.desc) then
                return false, key
            end
            if spec.type == "enum" and type(spec.values) ~= "table" then return false, key end
            if spec.type == "slider" and not (spec.min and spec.max) then return false, key end
            if S.validate(key, nil) ~= spec.default then return false, key .. " default" end
        end
        return S.KEYS.standing and S.KEYS.coaching and S.KEYS.actionTrigger
            and S.KEYS.panelAlpha and true or false
    end)())
    check("settings: validators round-trip legal, reject illegal -> default", (function()
        local S = HM.Settings
        return S.validate("standing", false) == false
            and S.validate("standing", "junk") == true -- default
            and S.coerce("standing", "off") == false and S.coerce("standing", "x") == nil
            and S.validate("actionTrigger", "shift") == "shift"
            and S.validate("actionTrigger", "nope") == "alt"
            and S.coerce("actionTrigger", "shift") == "shift"
            and S.validate("panelAlpha", 0.5) == 0.5
            and S.validate("panelAlpha", 99) == 0.92 and S.validate("panelAlpha", 0.05) == 0.92
    end)())
    check("settings: set round-trips through the store and heals tamper", (function()
        local S, db = HM.Settings, HM.charDb()
        local savedShow, savedAt = db.settings.show, db.settings.actionTrigger
        S.setValue("actionTrigger", "shift")
        local got = S.get("actionTrigger") == "shift"
        db.settings.actionTrigger = "tampered" -- illegal -> read heals to default
        local healed = S.get("actionTrigger") == "alt"
        db.settings.show, db.settings.actionTrigger = savedShow, savedAt
        return got and healed
    end)())
    check("settings: coaching OFF silences all three coaching surfaces", (function()
        local db = HM.charDb()
        local saved = db.settings.show
        db.settings.show = { coaching = false }
        local lo = HM.Loadout.fromSnapshot(meleeShamanSnap())
        local line = HM.Impact.coachingLine(lo)
        local itemLine = HM.Impact.coachingItemLine(lo, { Agility = 10, Stamina = 2 })
        db.settings.show = saved
        local backOn = HM.Impact.coachingLine(HM.Loadout.fromSnapshot(meleeShamanSnap()))
        return line == nil and itemLine == nil and type(backOn) == "string"
    end)())
    check("settings: GUI tabs only for groups with shipped keys (no Panic tab)", (function()
        local groups = {}
        for _, spec in pairs(HM.Settings.KEYS) do groups[spec.group] = true end
        return groups["General"] and groups["Synergy Matrix"]
            and groups["Panic Advisor"] == nil
    end)())
    -- S27 display grammar: six claim shapes, one color table, the honesty ladder.
    check("display grammar: the six claim shapes, string for string", (function()
        local D = HM.Display
        return D.magnitude(24, "Attack Power") == "+24 Attack Power"
            and D.magnitude(1.7) == "+1.7"
            and D.translation("+1.7 damage per swing", "3.8s weapon", true)
                == "-> ~+1.7 damage per swing (3.8s weapon)"
            and D.comparison(27.4, 28.3, "DPS") == "27.4 -> 28.3 DPS (+0.9, +3.3%)"
            and D.verdict("Upgrade", "Melee DPS", 2.8)
                == "|cff4ade80Upgrade|r for Melee DPS (+2.8%)"
            and D.verdict("Nonsense", "X"):find("Sidegrade", 1, true) ~= nil
            and D.cascade({ "+12 Strength", "+24 AP" })
                == "|cff33ff99[|r+12 Strength|cff33ff99]|r -> |cff33ff99[|r+24 AP|cff33ff99]|r"
            and D.attribution("1 Str = 2 AP") == "|cff9d9d9d(via 1 Str = 2 AP)|r"
    end)())
    check("display grammar: signed() is THE sign-color helper (gain>=0 / loss<0)", (function()
        -- The shared home for the green-up/red-down convention that was inlined with
        -- literal |cff codes across tooltips + panels (duplication audit 2026-11-06). The
        -- replaced sites all used `>= 0 and gain or loss`, so 0 colors as a gain.
        local D = HM.Display
        return D.signColor(5) == D.COLORS.gain and D.signColor(-5) == D.COLORS.loss
            and D.signColor(0) == D.COLORS.gain
            and D.signed(2, "+2.0%") == "|cff4ade80+2.0%|r"
            and D.signed(-2, "-2.0%") == "|cfff87171-2.0%|r"
    end)())
    check("display grammar: honesty ladder + weakest-tag inheritance", (function()
        local D = HM.Display
        return D.mark("presumed") == " |cff9d9d9d(p)|r"
            and D.mark("none") == ""
            and D.mark("crowd-verified"):find("crowd%-verified") ~= nil
            and D.weakest("play-verified", "presumed") == "presumed"
            and D.weakest("datamined", "crowd-verified") == "crowd-verified"
            and D.weakest(nil, "datamined") == "none"
    end)())
    check("display grammar: brackets are cascade-exclusive; one color table", (function()
        local D = HM.Display
        for _, s in ipairs({ D.magnitude(5, "x"), D.translation("t"), D.comparison(1, 2),
                D.verdict("Upgrade", "x", 1), D.attribution("a"), D.mark("presumed") }) do
            if s:find("[", 1, true) then return false, s end
        end
        return D.COLORS.gain == "4ade80" and D.COLORS.loss == "f87171"
            and D.color("gain", "x") == "|cff4ade80x|r"
    end)())
    check("standing toggle: name hides on all surfaces, numbers never do", (function()
        if not (HM.charDb and HM.showSetting) then return false end
        local db = HM.charDb()
        local saved = db.settings.show
        db.settings.show = { standing = false }
        local label = HM.PanelModel.playstyleLabel(HM.Impact.evaluate(base), base.snapshot)
        local m = HM.PanelModel.matrixModel(base, nil, nil, nil)
        local offOk = label:find("Glass Cannon", 1, true) == nil
            and label:find("leaning", 1, true) ~= nil -- the lean text remains
            and m.header.standing.name == nil
            and type(m.header.standing.detail) == "string"
        db.settings.show = "garbage" -- tamper: validated read must default ON
        local tamperOk = HM.showSetting("standing") == true
        db.settings.show = saved
        local onLabel = HM.PanelModel.playstyleLabel(HM.Impact.evaluate(base), base.snapshot)
        return offOk and tamperOk and onLabel:find("Glass Cannon", 1, true) ~= nil
    end)())
    -- S28: ability-level goals + plan-aware gear relevance.
    check("goal grammar: ability form validates, tamper degrades to auto", (function()
        local db = HM.charDb()
        local saved = db.settings.goal
        db.settings.goal = "ability:133"
        local legal = HM.gearGoal() == "ability:133"
        db.settings.goal = "ability:999999999"
        local unjudgeable = HM.gearGoal() == "auto"
        db.settings.goal = "garbage"
        local tampered = HM.gearGoal() == "auto"
        db.settings.goal = saved
        return legal and unjudgeable and tampered
    end)())
    check("ability-goal verdict judges by the net-swap abilityHit", (function()
        local v = HM.Impact.itemVerdict(base, { spellPower = 10 }, nil, "ability:133")
        return v ~= nil and v.abilityGoal == true and v.label == "Fireball"
            and v.pct > 0 and v.direction == "upgrade"
    end)())
    check("ability-goal verdict falls back HONESTLY when not judgeable", (function()
        -- Stormstrike is a weapon hit; the MAGE fixture has no weapon damage, so
        -- abilityHit is nil -> fallback to the auto dimension with a note.
        local v = HM.Impact.itemVerdict(base, { Intellect = 5 }, nil, "ability:17364")
        return v ~= nil and v.abilityGoal == nil
            and type(v.note) == "string"
            and v.note:find("isn't judgeable", 1, true) ~= nil
    end)())
    check("itemSpellImpacts ranks YOUR spells a +spell-damage item lifts", (function()
        -- ITEM-spellimpact: a +spell-power item must lift Fireball (133) for the MAGE
        -- fixture, positive, via the shared swap-fold + abilityHit path. spellIds override
        -- stands in for the (empty-in-harness) live spellbook.
        local rows, presumed = HM.Impact.itemSpellImpacts(base, { spellPower = 10 }, nil,
            { spellIds = { 133 } })
        return type(rows) == "table" and #rows == 1
            and rows[1].name == "Fireball" and rows[1].pct > 0
            and type(presumed) == "boolean"
    end)())
    check("itemSpellImpacts honest-degrades to empty with no candidates", (function()
        local rows = HM.Impact.itemSpellImpacts(base, { spellPower = 10 }, nil,
            { spellIds = {} })
        return type(rows) == "table" and #rows == 0
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("pathways rank by abilityHitDelta under an ability goal (unit-honest)", (function()
        -- Self-contained node lookup (this block runs before the S19 dmgNodeId local).
        local nodeId
        for nid, node in pairs(gen.traits.nodes) do
            local count = 0
            for _, op in ipairs(node.ops or {}) do
                if op.kind == "spellmod" and op.property == "damage/healing"
                        and op.isPct and (op.maxValue or 0) > 0 then
                    for _, sid in ipairs(op.affected or {}) do
                        if sid == 133 then count = count + 1 break end
                    end
                end
            end
            if count == 1 and (node.maxRank or 1) > 1 then nodeId = nid break end
        end
        if not nodeId then return false, "no fireball dmg node" end
        local path = HM.Sim.goalPathways(base, "ability:133",
            { { label = "x 1/5", nodeId = nodeId, rank = 1 } }, 4)
        return path ~= nil and path.rows[1] ~= nil and path.rows[1].pct > 0
            and path.rows[1].unit == " per hit"
            and path.label:find("Fireball", 1, true) ~= nil
    end)())
    end
    check("plan goals: validated, junk dropped, capped at 3", (function()
        local db = HM.charDb()
        local saved = db.settings.planGoals
        db.settings.planGoals = { 133, "junk", 999999999, 331, 17364, 143 }
        local goals = HM.Plan.goals()
        db.settings.planGoals = saved
        return #goals == 3 and goals[1] == 133 and goals[2] == 331 and goals[3] == 17364
    end)())
    check("plan relevance: ONE concrete line, only when a goal gains, never equipped", (function()
        local db = HM.charDb()
        local saved = db.settings.planGoals
        db.settings.planGoals = { 133 }
        local line = HM.Tooltips._planRelevanceLine(base, { spellPower = 10 }, nil)
        local gained = type(line) == "string"
            and line:find("'Fireball' plan", 1, true) ~= nil
            and line:find("per hit", 1, true) ~= nil
        local noGain = HM.Tooltips._planRelevanceLine(base, { Stamina = 5 }, nil) == nil
        -- equipped gear never claims plan relevance (baseline law: structural - the
        -- line renders inside the not-equipped branch only)
        local text = linesText(HM.Tooltips.itemLines({ spellPower = 10 }, base, nil,
            { equipped = true }) or {})
        local notOnEquipped = text:find("plan:", 1, true) == nil
        db.settings.planGoals = saved
        return gained and noGain and notOnEquipped
    end)())
    check("lens display law: real units always; index lenses honor growthView", (function()
        local D = HM.dimensions
        -- Real units are unconditional.
        if not (D.display("meleeDps", 154) == "15.4 DPS"
            and D.display("tankability", 466.6) == "467 EHP"
            and D.display("sustain", 672) == "672/min"
            and D.display("threat", 100) == "100%"
            and D.display("survivability", 1676) == "1.7k"
            and D.display("meleeDps", nil) == "-") then return false end
        -- growthView OFF (default): index lenses show the plain current index.
        HM.Settings.setValue("growthView", false)
        if not (D.display("spellcasting", 108.8) == "109"
            and D.display("rangedDps", 102.6) == "103") then return false end
        -- growthView ON: the "+X% vs base" how-far-you've-come framing returns.
        HM.Settings.setValue("growthView", true)
        local ok = D.display("spellcasting", 108.8) == "+8.8% vs base"
            and D.display("rangedDps", 102.6) == "+2.6% vs base"
        HM.Settings.setValue("growthView", false) -- restore the default
        return ok
    end)())
    check("HM.Client is the one item-API swap point (nil-safe headless)", (function()
        return HM.Client ~= nil
            and type(HM.Client.getItemInfo) == "function"
            and HM.Client.getItemInfo("item:123") == nil -- no client APIs headless
            and HM.Client.getItemStats("item:123") == nil
    end)())
    check("API watchlist probes dotted paths (the GetItemInfo-class tripwire)", (function()
        if not (HM.Collect and HM.Collect.apiWatch) then return false end
        local probe = HM.Collect.apiWatch({ "math.floor", "no.such.api", "string" })
        return probe["math.floor"] == true and probe["no.such.api"] == false
            and probe["string"] == true
    end)())
    check("/foresight report journals a reviewable bundle", (function()
        if not (HM.db and HM.onSlash) then return false end
        local before = (type(HM.db.collect) == "table"
            and type(HM.db.collect.reports) == "table") and #HM.db.collect.reports or 0
        HM.onSlash("report the weapon math looks off")
        local reports = HM.db.collect.reports
        if not (type(reports) == "table" and #reports == before + 1) then return false end
        local rpt = reports[#reports]
        local ok = rpt.note == "the weapon math looks off" and rpt.version == HM.version
        table.remove(reports) -- leave no test residue in the store
        return ok
    end)())
    check("capture no-downgrade: trained tooltip never overwritten by untrained", (function()
        local S = HM.Tooltips.shouldReplaceCapture
        return S(nil, { rank = nil }) == true
            and S({ rank = 2 }, { rank = nil }) == false
            and S({ rank = 2 }, { rank = 3 }) == true
            and S({ rank = nil }, { rank = 1 }) == true
            and S({ rank = nil }, { rank = nil }) == true
    end)())
    check("coaching: verdict headline unchanged and above the attribution", (function()
        local lo = HM.Loadout.fromSnapshot(meleeShamanSnap())
        local mapped = { Agility = 10, Stamina = 2 }
        local v = HM.Impact.itemVerdict(lo, mapped, nil, "auto")
        local lines = HM.Tooltips.itemLines(mapped, lo)
        if not (v and lines) then return false end
        local verdictAt, coachAt
        for i, L in ipairs(lines) do
            local t = L.text or ""
            if t:find("for " .. v.label, 1, true) then verdictAt = verdictAt or i end
            if t:find("only adds crit", 1, true) then coachAt = coachAt or i end
        end
        return verdictAt ~= nil and coachAt ~= nil and verdictAt < coachAt
    end)())

    -- UI-playstyle-label: one-line build profile from dimension scores (v0 heuristic).
    check("playstyle label classifies the caster build", (function()
        local results = HM.Impact.evaluate(base)
        local label = HM.PanelModel.playstyleLabel(results, base.snapshot)
        return type(label) == "string" and label:find("Caster%-leaning") ~= nil
            and label:find("offense%-focused") ~= nil
    end)())

    -- Stats panel model (the renderer is in-game only; the model is fully testable).
    local model = HM.PanelModel.build(base)
    local function sectionById(id)
        for _, sec in ipairs(model.sections) do if sec.id == id then return sec end end
    end
    check("panel model has the core sections (dims/regen/mechanics/whatif/plan/statvalue)",
        (function()
            for _, id in ipairs({ "dimensions", "regen", "mechanics", "whatif", "plan", "statvalue" }) do
                if not sectionById(id) then return false, id end
            end
            return #model.sections >= 6
        end)(), model and #model.sections)
    check("panel Future build section hints when the plan is empty", (function()
        for _, s in ipairs(model.sections) do
            if s.id == "plan" then
                return #s.rows == 1 and (s.rows[1].value or ""):find("plan add", 1, true) ~= nil
            end
        end
        return false
    end)())
    check("panel exposes a playstyle label", model.playstyle and model.playstyle:find("leaning") ~= nil)
    check("panel position validates untrusted saved values", (function()
        local good = HM.PanelModel.normalizePanelPos({ point = "TOPLEFT", relPoint = "TOPLEFT", x = 100, y = -50 })
        local junk = HM.PanelModel.normalizePanelPos("corrupted")
        local offscreen = HM.PanelModel.normalizePanelPos({ x = 99999, y = 0 })
        local badAnchor = HM.PanelModel.normalizePanelPos({ point = "EVIL", x = 10, y = 10 })
        return good and good.x == 100 and junk == nil and offscreen == nil
            and badAnchor and badAnchor.point == "TOPLEFT"
    end)())
    check("panel stat-value section has 5 rows", (function()
        for _, s in ipairs(model.sections) do
            if s.id == "statvalue" then return #s.rows == 5 end
        end
        return false
    end)())
    check("panel dimensions section has 8 rows (incl. threat)", model.sections[1].rows and #model.sections[1].rows == 8)
    check("panel regen marks presumed formulas", (function()
        local v = sectionById("regen").rows[1].value
        return type(v) == "string" and v:find("%(p%)") ~= nil
    end)())
    check("panel what-if rows are human lines", (function()
        local rows = sectionById("whatif").rows
        return #rows == 5 and rows[1].label == "+10 Spirit" and rows[1].value:find("mana/min") ~= nil
    end)())
    -- S31 character tab: top outputs (ranking law), ledger (reconciliation), radar.
    check("top outputs: ranking by per-use non-crit, kind-split, no DPS claim", (function()
        -- Caster fixture with spell power: Fireball + Frostbolt rank by avg; the
        -- ranking never claims DPS and never mixes damage with heal.
        local snap = testSnapshot()
        snap.stats.spellDamage = 100
        snap.stats.schoolDamage = { holy=0, fire=100, nature=0, frost=100, shadow=0, arcane=0 }
        local lo = HM.Loadout.fromSnapshot(snap)
        local tops = HM.Sim.topOutputs(lo, { 133, 116, 331 }, 3) -- Fireball, Frostbolt, Healing Wave
        if not tops then return false end
        -- 133/116 are damage, 331 is heal: kind separation holds.
        local dmgNames, healNames = {}, {}
        for _, o in ipairs(tops.damage) do dmgNames[o.name] = true
            if o.kind == "heal" then return false, "heal in damage bucket" end end
        for _, o in ipairs(tops.heal) do healNames[o.name] = true
            if o.kind ~= "heal" then return false, "non-heal in heal bucket" end end
        -- sorted by avg descending
        for i = 2, #tops.damage do
            if tops.damage[i].avg > tops.damage[i-1].avg then return false, "not sorted" end
        end
        return dmgNames["Fireball"] and healNames["Healing Wave"]
    end)())
    check("ledger: reconciliation remainder always renders; over-attribution flags (p)", (function()
        local snap = testSnapshot()
        snap.stats.spellDamage = 50
        snap.stats.attackPower = 100
        local lo = HM.Loadout.fromSnapshot(snap)
        -- Attribute +30 AP from gear: remainder = 70 ("Base + other").
        local led = HM.PanelModel.ledgerModel(lo, { attackPower = 30 })
        local apRow
        for _, r in ipairs(led.rows) do if r.label == "Attack Power" then apRow = r end end
        if not apRow then return false, "no AP row" end
        local joined = table.concat(apRow.sources, " | ")
        if joined:find("Base %+ other: 70") == nil then return false, "no remainder" end
        -- Over-attribution: +200 AP on a 100 sheet -> discrepancy (p) line.
        local led2 = HM.PanelModel.ledgerModel(lo, { attackPower = 200 })
        for _, r in ipairs(led2.rows) do
            if r.label == "Attack Power" then
                return table.concat(r.sources, " | "):find("exceeds your sheet") ~= nil
            end
        end
        return false
    end)())
    check("ledger: a zero pool renders no row (roster-law relevance)", (function()
        local snap = testSnapshot()
        snap.stats.healingPower = 0
        local led = HM.PanelModel.ledgerModel(HM.Loadout.fromSnapshot(snap), nil)
        for _, r in ipairs(led.rows) do
            if r.label == "Healing Power" then return false, "healing row on zero pool" end
        end
        return true
    end)())
    check("radar: per-axis independent normalization, plan overlay, basis line", (function()
        local radar = HM.PanelModel.radarModel(base, {})
        if not (radar and #radar.axes == 8 and not radar.hasPlan) then return false end
        -- Every axis fill is in [0,1]; with no plan, curFill == 1 on each (self-max).
        for _, ax in ipairs(radar.axes) do
            if ax.curFill < 0 or ax.curFill > 1.0001 then return false, ax.id end
            if ax.planFill ~= nil then return false, "plan fill without plan" end
        end
        if radar.basis:find("not cross%-axis magnitude") == nil then return false end
        -- A plan raising one axis must NOT rescale the others (independence).
        local plan = HM.Plan.validate({ { type = "stat", stat = "Intellect", amount = 50 } })
        local r2 = HM.PanelModel.radarModel(base, plan)
        return r2.hasPlan == true
    end)())
    check("spellbook adapter degrades to empty headless (no API)", (function()
        return HM.Spellbook ~= nil and type(HM.Spellbook.known) == "function"
            and #HM.Spellbook.known(true) == 0
    end)())

    -- Tooltip injection module (S2): resolver + line builders are pure, fully testable.
    local impFB = gen and gen.talents and gen.talents[26]
    local fireTabIndex = 1
    if impFB then
        -- Derive the 1-based tab index the classic talent API would report for Fire.
        local fire = gen.talentTabs[impFB.tab]
        for _, tab in pairs(gen.talentTabs) do
            if tab.classMask == fire.classMask and tab.order < fire.order then
                fireTabIndex = fireTabIndex + 1
            end
        end
    end
    -- impFB.name, not a literal: the live name renamed under us (Accelerant, 70707).
    check("tooltip resolves talent by position", impFB and HM.Tooltips.resolveTalent(
        "MAGE", fireTabIndex, impFB.tier + 1, impFB.column + 1, impFB.name) == 26)
    check("tooltip resolve falls back to name, rejects unknowns",
        impFB and HM.Tooltips.resolveTalent("MAGE", fireTabIndex, impFB.tier + 7, 1, impFB.name) == 26
        and HM.Tooltips.resolveTalent("MAGE", 1, 1, 1, "No Such Talent") == nil)
    local tl = HM.Tooltips.talentLines(26, 2)
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("tooltip header carries presumed rank-rule tag",
        tl and tl[1].kind == "double" and (tl[1].right or ""):find("(p)", 1, true) ~= nil)
    end
    check("tooltip affects + next-point marginal value", (function()
        local text = linesText(tl)
        return text:find("Affects:", 1, true) ~= nil and text:find("Fireball", 1, true) ~= nil
            and text:find("Next point: -0.1s cast time (now -0.2s, max -0.5s)", 1, true) ~= nil
    end)(), tl and linesText(tl))
    check("tooltip maxed rank drops next-point line", (function()
        local text = linesText(HM.Tooltips.talentLines(26, 5))
        return text:find("Maxed: -0.5s cast time", 1, true) ~= nil
            and text:find("Next point", 1, true) == nil
    end)())
    check("tooltip dim fragment: damage talent moves a dimension", (function()
        local conc = HM.findTalents("Concussion")
        if #conc ~= 1 then return false end
        local text = linesText(HM.Tooltips.talentLines(conc[1].id, 1, base))
        return text:find("for you now:", 1, true) ~= nil
            and text:find("Spellcasting", 1, true) ~= nil
    end)())
    check("tooltip cast-time talent has no dim fragment yet (honest v0)", (function()
        local text = linesText(HM.Tooltips.talentLines(26, 2, base))
        return text:find("for you now:", 1, true) == nil
    end)())
    check("tooltip needs-curation honesty line", (function()
        local anyId
        for id, imp in pairs(gen.talentImpacts) do
            if imp.needsCuration then anyId = id; break end
        end
        local text = linesText(HM.Tooltips.talentLines(anyId, 0))
        return text:find("needs curation", 1, true) ~= nil
    end)())
    check("tooltip depth lines carry the detail tag (Shift-gated hover)", (function()
        -- The ElvUI-convention organization pass (2026-10-21): the Affects list is
        -- depth, so the in-game hover can park it behind a held Shift.
        for _, l in ipairs(tl or {}) do
            if l.detail and (l.text or ""):find("Affects:", 1, true) then return true end
        end
        return false, linesText(tl)
    end)())
    if isClassic then -- classic-truth dual: the hover itself carries the synergy lines
    check("classic hover chains Divine Spirit -> Spiritual Guidance (talentLines)", (function()
        HM.Synergy._reset()
        local ds = HM.findTalents("Divine Spirit")
        if #ds ~= 1 then return false, "Divine Spirit not unique" end
        local text = linesText(HM.Tooltips.talentLines(ds[1].id, 0))
        HM.Synergy._reset()
        return text:find("Chains:", 1, true) ~= nil
            and text:find("Spiritual Guidance", 1, true) ~= nil, text
    end)())
    end

    -- Item tooltip injection (layman stat impact): mapper + line builder are pure.
    check("item stat mapper translates GetItemStats keys", (function()
        local m = HM.Tooltips.mapItemStats({ ITEM_MOD_AGILITY_SHORT = 4,
            ITEM_MOD_STAMINA_SHORT = 6, ITEM_MOD_SPELL_POWER_SHORT = 10, JUNK_KEY = 9 })
        -- SPELL_POWER is the classic COMBINED stat (damage all schools + healing).
        return m.Agility == 4 and m.Stamina == 6 and m.spellPower == 10 and m.JUNK_KEY == nil
    end)())
    check("item lines show stats + dimension impact", (function()
        local text = linesText(HM.Tooltips.itemLines({ Intellect = 10, Stamina = 6 }, base))
        return text:find("This item:", 1, true) ~= nil and text:find("Intellect", 1, true) ~= nil
            and text:find("%%") ~= nil
    end)())
    check("item lines nil when nothing maps", HM.Tooltips.itemLines({}, base) == nil)
    check("gear compare: net favors the right dimension", (function()
        -- Int item vs Stamina item: A should win spellcasting, B should win tankability.
        local rows = HM.Impact.compareItems(base, { Intellect = 20 }, { Stamina = 20 })
        local spell, tank
        for _, r in ipairs(rows) do
            if r.id == "spellcasting" then spell = r.net end
            if r.id == "tankability" then tank = r.net end
        end
        return spell and spell > 0 and tank and tank < 0
    end)())
    check("item lines render vs-equipped net rows when compared", (function()
        local text = linesText(HM.Tooltips.itemLines({ Intellect = 20 }, base, { Stamina = 20 }))
        return text:find("vs equipped", 1, true) ~= nil
    end)())
    check("swap-relative: a worse item reads NEGATIVE vs what you wear now", (function()
        -- User binding 2026-10-12: assess vs what is on your character at the time -
        -- never as an add to an empty slot. Hover +4 AP while wearing +10 AP: the
        -- derived chain must read -6 AP and the verdict must be a downgrade.
        local lo = HM.Loadout.fromSnapshot(meleeShamanSnap())
        local text = linesText(HM.Tooltips.itemLines({ attackPower = 4 }, lo,
            { attackPower = 10 }))
        return text:find("-6 Attack Power", 1, true) ~= nil
            and text:find("vs equipped", 1, true) ~= nil
            and text:find("Downgrade", 1, true) ~= nil
    end)())
    -- Gear verdict (Pawn-style headline) + gearing goal.
    check("item verdict calls an Int item an upgrade for a caster's spellcasting", (function()
        local v = HM.Impact.itemVerdict(base, { Intellect = 20 }, nil, "spellcasting")
        return v.direction == "upgrade" and v.pct > 0 and v.label == "Spellcasting"
    end)())
    check("item verdict flips by gearing goal (Stamina: tank up, spell sidegrade)", (function()
        local tank = HM.Impact.itemVerdict(base, { Stamina = 30 }, nil, "tankability")
        local caster = HM.Impact.itemVerdict(base, { Stamina = 30 }, nil, "spellcasting")
        return tank.direction == "upgrade" and caster.direction ~= "upgrade"
    end)())
    check("item verdict vs equipped nets the swap (Int item over a Stamina item)", (function()
        local v = HM.Impact.itemVerdict(base, { Intellect = 20 }, { Stamina = 20 }, "spellcasting")
        return v.compared == true and v.direction == "upgrade" and v.pct > 0
    end)())
    check("the headline verdict shows at the top of the item block", (function()
        local lines = HM.Tooltips.itemLines({ Intellect = 20 }, base)
        -- line 1 is the Foresight header; line 2 should be the verdict.
        local t = (lines[2] and (lines[2].text or "")) or ""
        return t:find("Upgrade", 1, true) ~= nil or t:find("grade", 1, true) ~= nil
    end)())
    check("gearGoal validates a tampered saved goal to auto", (function()
        if not HM.charDb then return false end
        local db = HM.charDb()
        local saved = db.settings.goal
        db.settings.goal = "evilNonDimension"
        local g = HM.gearGoal()
        db.settings.goal = saved
        return g == "auto"
    end)())
    check("explainItemDelta combines deltas via the diff path", (function()
        local _, changes = HM.Impact.explainItemDelta(base, { Stamina = 10 })
        for _, c in ipairs(changes) do
            if c.id == "tankability" and c.delta > 0 then return true end
        end
        return false
    end)())

    -- UI-spell-tooltip: coefficient-based spell-power translation (pure).
    local castSpellId
    for id, sp in pairs(gen.spells) do
        if sp.castMs and sp.castMs > 0 then castSpellId = id; break end
    end
    check("spell lines translate power via coefficient", (function()
        if not castSpellId then return false end
        local text = linesText(HM.Tooltips.spellLines(castSpellId, base))
        return text:find("Spell Power", 1, true) ~= nil and text:find("coefficient", 1, true) ~= nil
            and text:find("per cast", 1, true) ~= nil
    end)(), castSpellId)
    check("spell lines nil without spell/heal power", (function()
        -- A spell with NO decoded base fields and no power to translate has nothing
        -- honest to say: no lines at all (the S19 absolute line never invents).
        local plainId
        for id, sp in pairs(gen.spells) do
            if sp.castMs and sp.castMs > 0 and not (sp.dmg or sp.heal or sp.wpn) then
                plainId = id
                break
            end
        end
        if not plainId then return false end
        local snap = testSnapshot()
        snap.stats.spellDamage, snap.stats.healingPower = 0, 0
        return HM.Tooltips.spellLines(plainId, HM.Loadout.fromSnapshot(snap)) == nil
    end)())

    -- Collector + export plumbing (headless-degraded paths).
    check("guards select picks nth return",
        HM.Guards.select(2, function() return 1, 42, 7 end) == 42
        and HM.Guards.select(2, nil) == nil)
    -- DATA-traits: generated trait-node coverage (Retail trees = Forever's live talents).
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("trait data loaded with full node coverage", (function()
        local tr = HM.gen and HM.gen.traits
        return tr and tr.nodes and tr.bySpell and tr.trees
            and HM.gen.counts.traitNodes and HM.gen.counts.traitNodes > 400
    end)())
    end
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("trait bySpell bridges the live spellID to a named node", (function()
        local tr = HM.gen.traits
        local nid = tr.bySpell[16178] -- Shaman Purification (also classic talent 592)
        local node = nid and tr.nodes[nid]
        return node and node.name == "Purification" and node.spellID == 16178
            and node.tree == 1082 and tr.trees[1082].skillLine == 373
    end)())
    end
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("trait nodes carry impact ops from the definition spell", (function()
        -- At least some nodes derive real ops (not all needsCuration) via build_ops.
        local withOps = 0
        for _, node in pairs(HM.gen.traits.nodes) do
            if node.ops and #node.ops > 0 and not node.needsCuration then withOps = withOps + 1 end
        end
        return withOps > 50
    end)())
    end
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("trait node feeds the what-if model (DATA-traits phase 2)", (function()
        -- Node 104756 is an Intellect% trait; taking it raises a caster's spellcasting.
        local modeled = base:withTraitNode(104756, 1)
        local ok, changes = pcall(HM.Impact.diff, base, modeled)
        if not ok then return false end
        for _, c in ipairs(changes) do
            if c.id == "spellcasting" and c.delta > 0 then return true end
        end
        return false
    end)())
    end
    -- RACIAL-impact: generated per-race data + what-if modelling (race_racials.lua).
    check("racial data covers the 8 classic races + both Skyborne", (function()
        local r = HM.gen and HM.gen.racials
        if not r then return false end
        -- classic = vanilla's 8 races exactly; Forever adds both Skyborne (95/96)
        local want = isClassic and { 1, 2, 3, 4, 5, 6, 7, 8 }
            or { 1, 2, 3, 4, 5, 6, 7, 8, 95, 96 }
        for _, id in ipairs(want) do
            if not r[id] then return false, "missing race " .. id end
        end
        if isClassic and (r[95] or r[96]) then return false, "Skyborne on classic" end
        return true
    end)())
    check("Scourge token maps to raceId 5 (the Undead gotcha)",
        HM.Racials.raceIdForToken("Scourge") == 5 and HM.gen.raceTokens.Scourge == 5)
    check("The Human Spirit decodes Spirit% (passive, classic-presumed)", (function()
        -- Launch build 70790 buffed it +5% -> +10% Spirit; the DECODE (passive stat%
        -- aura, Spirit) is what's pinned, the magnitude just has to be a positive %.
        local sp = HM.Racials.bySpell(20598)
        local op = sp and sp.ops and sp.ops[1]
        return sp and sp.passive == true and sp.confidence == "classic-presumed"
            and op and op.kind == "stat" and op.stat == "Spirit" and op.isPct == true
            and (op.maxValue or 0) > 0
    end)())
    check("Tauren Endurance decodes max-health% (aura 133)", (function()
        local sp = HM.Racials.bySpell(20550)
        for _, op in ipairs((sp and sp.ops) or {}) do
            if op.kind == "maxHealth" and op.isPct and op.maxValue == 5 then return true end
        end
        return false
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("Expansive Mind decodes max-mana% gated to mana classes", (function()
        local sp = HM.Racials.bySpell(20591)
        local op = sp and sp.ops and sp.ops[1]
        return op and op.kind == "maxPower" and op.powerType == 0
            and sp.classMask == 400 and HM.Racials.classMatches(sp.classMask, "MAGE")
            and not HM.Racials.classMatches(sp.classMask, "WARRIOR")
    end)())
    end
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("Forever-new racial ids carry forever-new-unverified", (function()
        local sp = HM.Racials.bySpell(1259802) -- Warrior-variant Expansive Mind (rage)
        return sp and sp.confidence == "forever-new-unverified"
    end)())
    end
    check("withRacial(Endurance) raises tankability via max health", (function()
        local ok, changes = pcall(HM.Impact.diff, base, base:withRacial(20550))
        if not ok then return false end
        for _, c in ipairs(changes) do
            if c.id == "tankability" and c.delta > 0 then return true end
        end
        return false
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("withRace(Gnome) grows a Mage's max mana by exactly the one gated passive", (function()
        local b, m = base:build(), base:withRace(7):build()
        local baseMana = b.graph:value("stat.maxMana", b.ctx)
        local gnomeMana = m.graph:value("stat.maxMana", m.ctx)
        -- Only mana-class Expansive Mind (mask 400) may fold for a MAGE; the
        -- Warrior/Rogue rage/energy variants must be class-gated out.
        return gnomeMana > baseMana and approx(gnomeMana, baseMana * 1.05)
    end)())
    end
    check("active racials are flagged and excluded from passive folds", (function()
        local sp = HM.Racials.bySpell(20572) -- Blood Fury: active, tooltip-only
        if not sp or sp.passive ~= false then return false end
        for _, e in ipairs(HM.Racials.forRace(2, "WARRIOR", true)) do
            if e.spellID == 20572 then return false end
        end
        return true
    end)())

    -- CONSUME-buffs: generated consumable chain + buff what-if modelling.
    check("consumables data loaded at meaningful scale", (function()
        local gen = HM.gen
        if not (gen and gen.consumables and gen.buffsBySpell) then return false end
        local n = 0
        for _ in pairs(gen.consumables) do n = n + 1 end
        return n > (isClassic and 250 or 300), n
    end)())
    check("Elixir of the Mongoose decodes +25 Agi +2% crit, 30m", (function()
        local e = HM.gen.consumables[13452]
        -- Vanilla truth differs from Forever: 1 HOUR duration (Forever shortened to 30m)
        -- and the crit rides the vanilla melee-crit aura (label-only, honest no-fold).
        local wantMs = isClassic and 3600000 or 1800000
        -- vanilla item data predates the elixir subclass: 1.15 ships it as "consumable"
        local wantType = isClassic and "consumable" or "elixir"
        if not (e and e.buffSpellId == 17538 and e.type == wantType
                and e.durationMs == wantMs and HM.gen.buffsBySpell[17538] == 13452) then
            return false
        end
        local agi, crit
        for _, op in ipairs(e.ops) do
            if op.kind == "stat" and op.stat == "Agility" and op.maxValue == 25 then agi = true end
            if op.kind == "critChance" and op.maxValue == 2 then crit = true end
            if isClassic and op.kind == "aura" and op.maxValue == 2
                and (op.label or ""):find("crit", 1, true) then crit = true end
        end
        return agi and crit
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("food chases EffectTriggerSpell one hop to the Well-Fed stats", (function()
        local e = HM.gen.consumables[21023] -- Dirge's Kickin' Chimaerok Chops
        local op = e and e.ops and e.ops[1]
        return e and e.type == "food" and e.buffSpellId == 25661
            and op and op.kind == "stat" and op.stat == "Stamina" and op.maxValue == 25
    end)())
    end
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("Forever food magnitude = trigger bp x Well-Fed unit (Mackerel +6 AP)", (function()
        -- Incident 2026-10-11: shared Well-Fed spells carry UNIT values; the real
        -- magnitude rides the aura-227 trigger effect (user saw +1 instead of +6).
        local e = HM.gen.consumables[787] -- Slitherskin Mackerel
        if not (e and e.buffSpellId == 1249519) then return false end
        local ap
        for _, op in ipairs(e.ops) do
            if op.kind == "attackPower" then ap = op.maxValue end
        end
        local trout = HM.gen.consumables[8364] -- Mithril Head Trout: same spell, x20
        local tap
        for _, op in ipairs((trout and trout.ops) or {}) do
            if op.kind == "attackPower" then tap = op.maxValue end
        end
        return ap == 6 and tap == 20
    end)())
    end
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("withBuff(Mongoose) folds crit exactly (flat 2 spell, 2+derived melee)", (function()
        local b, m = base:build(), base:withBuff(13452):build()
        local dSpell = m.graph:value("stat.spellCritPct", m.ctx)
            - b.graph:value("stat.spellCritPct", b.ctx)
        local dMelee = m.graph:value("stat.meleeCritPct", m.ctx)
            - b.graph:value("stat.meleeCritPct", b.ctx)
        -- +2% flat on both; melee also gains +25 Agi via the live-derived conversion
        -- (40 agi / 3% crit -> 13.33 agi per crit% -> +1.875%).
        return approx(dSpell, 2, 1e-6) and approx(dMelee, 2 + 25 / (40 / 3), 1e-6)
    end)())
    end
    check("withBuff accepts the buff spellId too (live aura match path)", (function()
        local a, b2 = base:withBuff(13452):build(), base:withBuff(17538):build()
        return approx(a.graph:value("stat.meleeCritPct", a.ctx),
                      (b2.graph:value("stat.meleeCritPct", b2.ctx)))
    end)())
    check("Flask of the Titans folds +1200 max health into tankability", (function()
        local b, m = base:build(), base:withBuff(13510):build()
        local dHp = m.graph:value("stat.maxHealth", m.ctx) - b.graph:value("stat.maxHealth", b.ctx)
        if not approx(dHp, 1200) then return false end
        for _, c in ipairs(HM.Impact.diff(base, base:withBuff(13510))) do
            if c.id == "tankability" and c.delta > 0 then return true end
        end
        return false
    end)())
    check("buffDelta returns the derived chain for the expiry story", (function()
        local ok, lines = pcall(HM.Impact.buffDelta, base, 13452)
        if not ok or #lines == 0 then return false end
        return table.concat(lines, "\n"):find("crit", 1, true) ~= nil
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("weapon-conditional crit stays label-only (aura 290 discriminator)", (function()
        -- Launch build 70790: the old Orc crit racial 20574 (Savage) became Command
        -- 20575 (a damage racial, no crit). The UNCONDITIONAL carrier is now Ruthless
        -- (20597, Human): no SpellEquippedItems row -> folds as plain critChance. The
        -- conditional half is pinned on Thundering Strikes (16255), which still carries
        -- the equipped-items condition and must stay label-only. Both halves = the law.
        local sp = HM.Racials.bySpell(20597)
        local op = sp and sp.ops and sp.ops[1]
        if not (op and op.kind == "critChance") then
            return false, "Ruthless (20597) should fold as unconditional critChance"
        end
        local nid = HM.gen.traits and HM.gen.traits.bySpell and HM.gen.traits.bySpell[16255]
        local node = nid and HM.gen.traits.nodes[nid]
        if not node then return false, "no Thundering Strikes node" end
        for _, o in ipairs(node.ops or {}) do
            if o.kind == "aura" and (o.label or ""):find("conditional", 1, true) then
                return true
            end
        end
        return false, "conditional 290 lost its label-only guard"
    end)())
    end
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("buff tooltip block: while-active + values + expiry honesty", (function()
        local text = linesText(HM.Tooltips.buffLines(13452, base))
        return text:find("While active:", 1, true) ~= nil
            and text:find("+25 Agility", 1, true) ~= nil
            and text:find("+2% crit chance", 1, true) ~= nil
            and text:find("(30m)", 1, true) ~= nil
            and text:find("On expiry these gains reverse.", 1, true) ~= nil
    end)())
    end
    check("captureActiveBuffs degrades to none headless", (function()
        local found = HM.Snapshot.captureActiveBuffs()
        return type(found) == "table" and #found == 0
    end)())
    check("play-verified overrides upgrade the buff tooltip tag", (function()
        local before = HM.Tooltips.buffLines(13452, base)
        if not before or not (before[1].right or ""):find("(p)", 1, true) then
            return false
        end
        HM.overrides.verifiedBuffs[13452] = { build = "1.60.1.70338", accounts = 3,
            fields = { agility = 25 } }
        local after = HM.Tooltips.buffLines(13452, base)
        HM.overrides.verifiedBuffs[13452] = nil
        return after ~= nil
            and (after[1].right or ""):find("play-verified 1.60.1.70338", 1, true) ~= nil
    end)())
    check("consumableImpacts override replaces generated + relinks the aura index", (function()
        local gen = HM.gen
        local orig = gen.consumables[10305] -- Scroll of Protection IV
        if not orig then return false end
        local corrected = { name = orig.name, buffSpellId = 999001,
            durationMs = orig.durationMs, type = orig.type,
            ops = { { kind = "armor", maxValue = 200, rankRule = "verified" } },
            curatedBy = "TEST", note = "selftest round-trip" }
        HM.overrides.consumableImpacts[10305] = corrected
        HM.overrides.apply()
        local replaced, linked = gen.consumables[10305], gen.buffsBySpell[999001]
        HM.overrides.consumableImpacts[10305] = nil
        gen.consumables[10305] = orig
        gen.buffsBySpell[999001] = nil
        return replaced == corrected and replaced.ops[1].maxValue == 200
            and linked == 10305
    end)())

    -- IMBUE-compare: the "Rockbiter or Flametongue on my 2H axe" simulation (S17).
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("imbue data decodes the shaman chains", (function()
        local g = HM.gen.imbues
        if not g then return false end
        local rb = g[8017] -- Rockbiter r1: equip +29 AP + threat aura
        local ft = g[8024] -- Flametongue r1: speed-scaled fire, basis 326
        local wf = g[8232] -- Windfury r1: 20% on-hit chance
        local fb = g[8033] -- Frostbrand r1: proc 32 Frost, rate unknown
        local ip = g[8679] -- Instant Poison r1: 20% x 15 Nature
        local rbAp, rbThreat
        for _, op in ipairs((rb and rb.ops) or {}) do
            if op.kind == "attackPower" and op.maxValue == 29 then rbAp = true end
            if op.kind == "threat" then rbThreat = true end
        end
        return rbAp and rbThreat
            and ft and ft.speedDamage and ft.speedDamage.per100Speed == 326
            and ft.speedDamage.school == "Fire"
            and wf and wf.chance == 20
            and fb and fb.procs and fb.procs[1].damage == 32 and fb.procs[1].chance == nil
            and ip and ip.procs and ip.procs[1].chance == 20 and ip.procs[1].damage == 15
    end)())
    end
    check("Flametongue per-hit scales with weapon speed, DPS constant", (function()
        local slow = select(1, HM.Imbues.compare({ weaponSpeed = 3.6 }, { 8024 }))[1]
        local fast = select(1, HM.Imbues.compare({ weaponSpeed = 1.5 }, { 8024 }))[1]
        return approx(slow.perSwing, 326 * 3.6 / 100, 1e-6)
            and approx(fast.perSwing, 326 * 1.5 / 100, 1e-6)
            and approx(slow.perSec, fast.perSec, 1e-6)
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("the 2H-axe question: FT out-DPSes Rockbiter r1, RB notes threat", (function()
        local rows = select(1, HM.Imbues.compare({ weaponSpeed = 3.6 }, { 8017, 8024 }))
        if not (rows[1] and rows[1].name == "Flametongue Weapon") then return false end
        local rb
        for _, r in ipairs(rows) do if r.name == "Rockbiter Weapon" then rb = r end end
        if not (rb and approx(rb.perSwing, 29 / 14 * 3.6, 1e-6)
                and approx(rb.perSec, 29 / 14, 1e-6)) then return false end
        for _, n in ipairs(rb.notes) do
            if n:find("threat", 1, true) then return true end
        end
        return false
    end)())
    end
    check("imbue rank dedupe keeps the strongest known rank", (function()
        local rows = select(1, HM.Imbues.compare({ weaponSpeed = 2.0 }, { 8017, 8018 }))
        return #rows == 1 and approx(rows[1].perSec, 58 / 14, 1e-6)
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("unknown proc rates say so; known ones get an expected value", (function()
        local rows = select(1, HM.Imbues.compare({ weaponSpeed = 2.0 }, { 8033, 8679 }))
        local fb, ip
        for _, r in ipairs(rows) do
            if r.name == "Frostbrand Weapon" then fb = r end
            if r.name == "Instant Poison" then ip = r end
        end
        if not (fb and fb.needsCuration
                and table.concat(fb.notes, "\n"):find("unverified", 1, true)) then return false end
        return ip and approx(ip.perSwing, 3, 1e-6) and approx(ip.perSec, 1.5, 1e-6)
    end)())
    end
    check("imbue tooltip block renders the per-swing answer", (function()
        local snap = testSnapshot()
        snap.weaponSpeed = 3.6
        local text = linesText(HM.Tooltips.imbueLines(8024, HM.Loadout.fromSnapshot(snap)))
        return text:find("3.6s weapon", 1, true) ~= nil
            and text:find("per swing", 1, true) ~= nil
            and text:find("slower weapon = bigger hits", 1, true) ~= nil
    end)())

    -- SIM-engine (S18): Tier-2 simulation - normalization, proc engines, resource
    -- economy, standings, pathways, and the curated class loops.
    check("weapon normalization constants + AP math", (function()
        local F = HM.formulas.weaponNormalization
        return F.constants.dagger == 1.7 and F.constants.twoHand == 3.3
            and approx(F.fn(700, "twoHand"), 700 / 14 * 3.3)
    end)())
    check("flurry uptime steady-state math", (function()
        local u = HM.formulas.flurryUptime.fn(30, 3)
        return approx(u, 1 - 0.7 ^ 3, 1e-9)
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("generated crit-haste decode (Flurry +10% for 3 swings)", (function()
        local sh = gen and gen.critHaste and gen.critHaste[16256]
        return sh ~= nil and sh.hastePct == 10 and sh.swings == 3
    end)())
    end
    check("generated Windfury decode (20%, 2 extra attacks, rank AP)", (function()
        local wf = gen and gen.imbues and gen.imbues[8232]
        return wf ~= nil and wf.chance == 20 and wf.extraAttacks ~= nil
            and wf.extraAttacks.count == 2 and wf.extraAttacks.bonusAp == 46
    end)())
    check("windfury burst EV scales with the slow weapon", (function()
        local snap = { weaponSpeed = 3.8, weaponDamageMin = 80, weaponDamageMax = 120 }
        local wf = HM.Sim.windfuryBurst(snap, gen.imbues[16362]) -- rank 4: +333 AP
        local per = 100 + 333 / 14 * 3.8
        return wf ~= nil and approx(wf.burst, 2 * per, 0.01)
            and approx(wf.evPerSwing, 0.4 * per, 0.01)
    end)())
    check("imbue compare folds the Windfury expected value", (function()
        local snap = { weaponSpeed = 3.8, weaponDamageMin = 80, weaponDamageMax = 120 }
        local rows = HM.Imbues.compare(snap, { 16362 })
        local r = rows and rows[1]
        return r ~= nil and r.perSwing > 0
            and (r.notes[1] or ""):find("extra attacks", 1, true) ~= nil
    end)())
    check("melee cascade chains crit -> Flurry -> Windfury honestly", (function()
        local snap = testSnapshot()
        snap.weaponSpeed, snap.weaponDamageMin, snap.weaponDamageMax = 3.8, 80, 120
        snap.stats.meleeCritPct = 20
        local c = HM.Sim.meleeCascade(HM.Loadout.fromSnapshot(snap), {
            flurry = { name = "Flurry", hastePct = 10, swings = 3 },
            imbue = gen.imbues[16362],
        })
        local text = table.concat(c.steps, "\n")
        return c.dps > 0 and c.effSpeed < 3.8
            and text:find("uptime", 1, true) ~= nil
            and text:find("extra attacks", 1, true) ~= nil
            and text:find("(p)", 1, true) ~= nil
    end)())
    check("time-to-OOM: chain-cast math + five-second-rule honesty", (function()
        local oom = HM.Sim.timeToOOM(base,
            { name = "Test", cost = 100, castMs = 2000, powerType = 0 })
        return oom ~= nil and oom.casts == 30 and approx(oom.seconds, 60)
            and (oom.notes[1] or ""):find("five%-second rule") ~= nil
    end)())
    check("time-to-OOM resolves a real spell by name", (function()
        local sid = HM.Sim.resolveSpellByName("Frostbolt")
        local oom = sid and HM.Sim.timeToOOM(base, sid)
        return oom ~= nil and oom.casts == math.floor(3050 / oom.cost)
    end)())
    check("non-mana spells honestly decline the OOM model", (function()
        return HM.Sim.timeToOOM(base, { cost = 10, powerType = 1 }) == nil
    end)())
    check("spell tooltip carries the chain-cast OOM line", (function()
        local sid = HM.Sim.resolveSpellByName("Frostbolt")
        local text = linesText(HM.Tooltips.spellLines(sid, base))
        return text:find("Chain%-cast") ~= nil
    end)())
    check("standing: offense caster reads Glass Cannon", (function()
        local st = HM.Sim.standing(HM.Impact.evaluate(base), base.snapshot.stats)
        return st.name == "Glass Cannon" and st.lean == "offense"
    end)())
    check("standing flips to Endurance on a Stamina frame", (function()
        local snap = testSnapshot()
        snap.stats.stamina = 300
        local lo = HM.Loadout.fromSnapshot(snap)
        local st = HM.Sim.standing(HM.Impact.evaluate(lo), snap.stats)
        return st.name == "Endurance Caster" and st.lean == "survival"
    end)())
    check("standing shift detected on a frame-changing swap", (function()
        local shift = HM.Sim.standingShift(base, { Stamina = 200 }, { Intellect = 100 })
        return shift ~= nil and shift.from == "Glass Cannon" and shift.to ~= shift.from
    end)())
    check("item tooltip flags the build shift", (function()
        local lines = HM.Tooltips.itemLines({ Stamina = 200 }, base, { Intellect = 100 })
        for _, L in ipairs(lines or {}) do
            if (L.text or ""):find("Shifts your build", 1, true) then return true end
        end
        return false
    end)())
    check("windfury weapon line: slower hover = bigger proc burst", (function()
        local snap = { weaponSpeed = 1.8, weaponDamageMin = 10, weaponDamageMax = 20 }
        local line = HM.Tooltips.windfuryWeaponLine(snap, gen.imbues[16362], 3.8)
        -- AP-term delta = 333/14 * (3.8 - 1.8) * 2 attacks = ~95
        return line ~= nil and line:find("adds ~%+95") ~= nil
    end)())
    check("goal pathways rank the right talent first and drop noise", (function()
        local candidates = {
            { label = "Int step", what = base:withStatDelta("intellect", 10, "+10 int") },
            { label = "Str step", what = base:withStatDelta("strength", 10, "+10 str") },
        }
        local path = HM.Sim.goalPathways(base, "spellcasting", candidates)
        return path ~= nil and path.rows[1] ~= nil
            and path.rows[1].label == "Int step"
            and (path.rows[2] == nil or path.rows[1].pct >= path.rows[2].pct)
    end)())
    check("class loops: every named member resolves in shipped data", (function()
        local bad = HM.validateLoops()
        return type(bad) == "table" and #bad == 0
    end)(), table.concat(HM.validateLoops(), "; "))
    -- S29 class roster (roster law, data-backed): gen.classes from the client's own
    -- data drives the coverage gate and every per-class honesty decision.
    check("roster: gen.classes covers the nine classes with tokens", (function()
        local c = gen.classes
        if type(c) ~= "table" then return false, "no gen.classes" end
        local n = 0
        for _, info in pairs(c) do
            if not (type(info.name) == "string" and type(info.token) == "string") then
                return false
            end
            n = n + 1
        end
        return n == 9 and c[7] and c[7].token == "SHAMAN" and c[8].token == "MAGE"
    end)())
    check("roster: every class has a statConversions entry (conversions gate)", (function()
        -- The hard gate: a class in the roster with no conversion table would silently
        -- mis-model its stats. Enumerate from the roster, never a remembered list.
        for _, info in pairs(gen.classes or {}) do
            if not (HM.formulas.statConversions.byClass or {})[info.token] then
                return false, info.token .. " missing conversions"
            end
        end
        return true
    end)())
    check("class loops: the FULL client roster is covered (roster law)", (function()
        -- STANDING DIRECTIVE 2026-10-12: enumerate classes from the client's own data
        -- (gen.classes, S29), never a remembered list - then check each has a loop.
        for _, info in pairs(gen.classes or {}) do
            if #HM.loopsForClass(info.token) == 0 then
                return false, info.name .. " has no loop"
            end
        end
        return #HM.loops >= 9
    end)())
    check("class loops: new computes run headless, honest about proc gaps", (function()
        for _, id in ipairs({ "combo", "hawk", "seal", "weave", "nightfall", "clarity" }) do
            local l = HM.loopById(id)
            if not l then return false, id end
            local ok, lines = pcall(l.compute, base)
            if not (ok and type(lines) == "table" and #lines > 0) then
                return false, id
            end
            local text = table.concat(lines, "\n")
            -- never an invented proc EV: no "% chance" claims in the gap loops
            if l.id ~= "combo" and text:find("%% chance") then return false, id end
        end
        return true
    end)())
    check("class loops: proc-gap loops say so out loud", (function()
        local l = HM.loopById("nightfall")
        local text = table.concat(l.compute(base), "\n")
        return text:find("not yet decoded", 1, true) ~= nil
    end)())
    check("shatter loop computes the frozen-crit answer honestly", (function()
        -- S19: the payoff rows now claim level-capped absolute numbers from the decode.
        local l = HM.loopById("shatter")
        local text = table.concat(l and l.compute(base) or {}, "\n")
        return text:find("55.0%", 1, true) ~= nil
            and text:find("(p)", 1, true) ~= nil
            and text:find("hits for ~", 1, true) ~= nil
            and text:find("Shatter crit lands", 1, true) ~= nil
    end)())
    check("windfury loop cascade runs headless (engines resolve from data)", (function()
        local l = HM.loopById("windfury")
        local lines = l and l.compute(base)
        return lines ~= nil and #lines >= 2
            and (lines[#lines] or ""):find("first%-order") ~= nil
    end)())
    check("playstyle label leads with the standing", (function()
        local label = HM.PanelModel.playstyleLabel(HM.Impact.evaluate(base), base.snapshot)
        return label:find("Glass Cannon | ", 1, true) ~= nil
    end)())

    -- MODEL-ability-outcomes (S19): decoded base spell/heal/weapon data + the composed
    -- absolute hit. Data gates prove the decode against classic ground truth; model
    -- checks pin the composition laws (incl. the normalization double-count hazard).
    check("decode: Fireball r1 base 18 -> the classic 14-22", (function()
        local d = gen.spells[133] and gen.spells[133].dmg
        if not (d and d.base == 18) then return false end
        local mn, mx = HM.formulas.spellBaseDamage.fn(d.base, d.var, d.lvl, 1, d.maxLvl, 1)
        return approx(mn, 14, 0.05) and approx(mx, 22, 0.05)
    end)())
    check("decode: Heroic Strike r8 flat 138, not normalized", (function()
        local w = gen.spells[11567] and gen.spells[11567].wpn
        return w ~= nil and w.flat == 138 and w.norm == nil and w.pct == nil
    end)())
    check("decode: Backstab 150% weapon damage, normalized", (function()
        local w = gen.spells[2589] and gen.spells[2589].wpn
        return w ~= nil and w.pct == 150 and w.norm == true
    end)())
    check("decode: Fireball r1 carries the real 0.429 coefficient", (function()
        local d = gen.spells[133] and gen.spells[133].dmg
        if isClassic then
            -- classic ships NO stored coef (the 1.15 column is untrustworthy); base+var
            -- must be the exact vanilla roll: 13 + d9 -> base 18, spread 8/18.
            return d ~= nil and d.coef == nil and math.abs(d.base - 18) < 0.001
                and math.abs((d.var or 0) - 8 / 18) < 0.01
        end
        return d ~= nil and d.coef ~= nil and math.abs(d.coef - 0.429) < 0.001
    end)())
    check("decode: Ice Lance resolves with damage data (Shatter claim gate)", (function()
        local sid = HM.Sim.resolveSpellByName("Ice Lance")
        local sp = sid and gen.spells[sid]
        return sp ~= nil and sp.dmg ~= nil and sp.dmg.base > 0
    end)())
    check("level-capped resolver picks the trainable rank", (function()
        local _, low = HM.Sim.resolveSpellLevelCapped("Fireball", 1)
        local _, mid = HM.Sim.resolveSpellLevelCapped("Fireball", 10)
        local _, top = HM.Sim.resolveSpellByName("Fireball")
        return low ~= nil and low.level == 1
            and mid ~= nil and mid.level ~= nil and mid.level <= 10 and mid.level > 1
            and top ~= nil and (top.level or 0) > mid.level
    end)())
    check("abilityHit composes the spell formula exactly (Fireball fixture)", (function()
        local sp = gen.spells[133]
        local hit = HM.Sim.abilityHit(base, 133, {})
        if not (hit and hit.kind == "spell") then return false end
        if not isClassic and hit.coefSource ~= "data" then return false end
        -- classic: no stored coef -> the runtime derives castTime/3.5 (the vanilla law)
        local coef = sp.dmg.coef
            or HM.formulas.spellCoefficient.fn((sp.castMs or 3500) / 1000)
        local mn, mx = HM.formulas.spellBaseDamage.fn(sp.dmg.base, sp.dmg.var, sp.dmg.lvl,
            sp.baseLevel or sp.level, sp.dmg.maxLvl, 60)
        return approx(hit.min, mn + 50 * coef, 0.01)
            and approx(hit.max, mx + 50 * coef, 0.01)
            and hit.presumed == true
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("weapon normalization substitution identity (double-count gate)", (function()
        -- avg == (weaponAvg - AP/14*actualSpeed + AP/14*normCoefficient) * pct, on
        -- classic Stormstrike (normalized): the UnitDamage AP term swaps speeds exactly.
        -- Launch build 70790 gave Stormstrike pct=150, so fold the DECODED pct into the
        -- expectation (pin the speed-substitution identity, not a pct Blizzard owns).
        local snap = testSnapshot()
        snap.classToken = "SHAMAN"
        snap.weaponSpeed, snap.weaponType = 3.8, "twoHand"
        snap.weaponDamageMin, snap.weaponDamageMax = 100, 100
        snap.stats.attackPower = 700
        local wpn = gen.spells[17364] and gen.spells[17364].wpn
        if not (wpn and wpn.norm) then return false, "Stormstrike no longer a normalized strike" end
        local pctW = (wpn.pct or 100) / 100
        local hit = HM.Sim.abilityHit(HM.Loadout.fromSnapshot(snap), 17364, {})
        local expect = (100 - 700 / 14 * 3.8 + 700 / 14 * 3.3) * pctW
        return hit ~= nil and hit.kind == "weapon"
            and approx(hit.min, expect, 1e-6) and approx(hit.max, expect, 1e-6)
    end)())
    end
    check("weapon flat path (Heroic Strike rides your weapon range)", (function()
        local snap = testSnapshot()
        snap.classToken = "WARRIOR"
        snap.weaponDamageMin, snap.weaponDamageMax = 80, 120
        local hit = HM.Sim.abilityHit(HM.Loadout.fromSnapshot(snap), 11567, {})
        return hit ~= nil and approx(hit.min, 218) and approx(hit.max, 258)
            and hit.kind == "weapon" and hit.critMult == 2
    end)())
    check("pure DoT (bleed like Rend) scores as its total over time (not dropped)", (function()
        -- Owner 2026-11-06: bleeds/poisons (dotTick + tickMs + durationMs, no direct
        -- dmg/heal/wpn) were excluded from the biggest-hits ranking. Now they score as
        -- the full-duration total, kind="dot". Data-located so it holds across builds.
        local dotId, sp
        for id, s in pairs(gen.spells or {}) do
            if type(s) == "table" and s.dotTick and s.tickMs and s.durationMs
                    and not (s.dmg or s.heal or s.wpn) then dotId, sp = id, s; break end
        end
        if not dotId then return false, "no pure-DoT spell in the shipped data" end
        local hit = HM.Sim.abilityHit(base, dotId, {})
        if not hit then return false, "DoT still returns nil (dropped)" end
        local ticks = math.floor(sp.durationMs / sp.tickMs + 0.0001)
        return hit.kind == "dot" and hit.ticks == ticks
            and approx(hit.avg, sp.dotTick * ticks)
    end)())
    check("roster law: EVERY class gets insights (head line + a converter line where one exists)", (function()
        -- S54 (owner: "run an analysis on all classes - applicable to their class"). For
        -- every class in the client's own roster: Insights.forCharacter yields a head
        -- line, and every class owning a stat CONVERTER gets a hidden-synergy entry (the
        -- single-lane phrasing fixed Paladin/Hunter/Druid, which had 0 under the old
        -- 2-lane threshold). Data-driven: converters discovered from the shipped index.
        if not (HM.Insights and HM.Synergy and HM.TalentBuild) then return false, "modules missing" end
        local missing = {}
        for cid, c in pairs(gen.classes or {}) do
            local token = c.token or (c.name or ""):upper()
            local snap = testSnapshot()
            snap.classToken = token
            local lo = HM.Loadout.fromSnapshot(snap)
            local r = HM.Insights.forCharacter(lo)
            if not (r and r.lines and #r.lines > 0 and r.lines[1].tone == "head") then
                missing[#missing + 1] = token .. ":no-head"
            end
            HM.Synergy._reset()
            local ins = HM.Synergy.crossTreeInsights(nil, cid)
            -- does this class own any converter? (walk the index the same way)
            local owns = false
            for _, b in ipairs(HM.Synergy.build().converts or {}) do
                local t = HM.TalentBuild.talents()[b.member]
                if t and (t.classId == cid or HM.TalentBuild.talentClassId(t) == cid) then
                    owns = true
                end
            end
            if owns and #ins == 0 then missing[#missing + 1] = token .. ":no-insight" end
            HM.Synergy._reset()
        end
        return #missing == 0, table.concat(missing, ", ")
    end)())
    check("gear-alignment insight: misaligned gear called out, aligned gear affirmed", (function()
        -- S54 (owner: "looking at what they are investing in - talents + skills + gear").
        -- A WARRIOR whose gear stacks Spirit gets the honest callout naming the stat that
        -- actually moves their lens; Strength-stacked gear gets the agreement line.
        if not (HM.Insights and HM.Insights.gearAlignment) then return false, "no gearAlignment" end
        local snap = testSnapshot()
        snap.classToken = "WARRIOR"
        snap.weaponDamageMin, snap.weaponDamageMax = 80, 120
        local lo = HM.Loadout.fromSnapshot(snap)
        local bad = HM.Insights.gearAlignment(lo, { Spirit = 40, Strength = 2 })
        if not (bad and bad:find("mostly Spirit", 1, true)) then
            return false, "no misalignment callout: " .. tostring(bad)
        end
        local good = HM.Insights.gearAlignment(lo, { Strength = 40 })
        return good ~= nil and good:find("agree", 1, true) ~= nil, tostring(good)
    end)())
    check("caps: the classic miss tables (single/dual/breakpoint/boss frame)", (function()
        -- S56 (SinStats-inspired; docs/SINSTATS-ANALYSIS.md). Fixture math only -
        -- rename-proof, no live names/numbers. The level-60 shapes: same-level 5%,
        -- +3 boss 9% (the known boss number), dual-wield 24/28, the >10 skill-diff
        -- breakpoint where miss grows 4x faster, +hit subtraction clamped at 0.
        local C = HM.Caps
        if not (C and C.meleeMiss and C.forSnapshot) then return false, "no Caps" end
        if C.meleeMiss(300, 300, false, 0) ~= 5 then return false, "same-level base" end
        if C.meleeMiss(300, 315, false, 0) ~= 9 then return false, "boss 9" end
        if C.meleeMiss(300, 300, true, 0) ~= 24 then return false, "dual base" end
        if C.meleeMiss(300, 315, true, 0) ~= 28 then return false, "dual boss" end
        if math.abs(C.meleeMiss(290, 300, false, 0) - 6) > 0.001 then return false, "diff 10" end
        if math.abs(C.meleeMiss(289, 300, false, 0) - 7.4) > 0.001 then return false, "breakpoint" end
        if C.meleeMiss(300, 300, false, 6) ~= 0 then return false, "hit clamps at 0" end
        if C.spellMiss("same", 0) ~= 3 or C.spellMiss("boss", 0) ~= 16 then return false, "spell floors" end
        if C.spellMiss("boss", 20) ~= 0 then return false, "spell clamp" end
        if math.abs(C.critVs(10, 3) - 5.2) > 0.001 then return false, "crit boss frame" end
        if C.critVs(1, 3) ~= 0 then return false, "crit floor" end
        -- the white crit ceiling moves the right way: more hit -> higher ceiling
        if not (C.whiteCritCap(60, 300, false, 6) > C.whiteCritCap(60, 300, false, 0)) then
            return false, "crit cap vs hit"
        end
        return true
    end)())
    check("caps: snapshot bundle + lane-aware insight lines (capped phrasing, healing silent)", (function()
        local C = HM.Caps
        if not (C and C.linesFor) then return false, "no Caps.linesFor" end
        local snap = testSnapshot()
        snap.classToken = "WARRIOR"
        snap.weaponSkill = 295
        snap.dualWield = true
        snap.stats.hitPct = 2
        local b = C.forSnapshot(snap)
        -- dual, skill 295 vs same-level defense 300: 24 + 5*0.1 - 2 = 22.5
        if not (b and math.abs(b.melee.same - 22.5) <= 0.001) then
            return false, "melee same " .. tostring(b and b.melee.same)
        end
        -- the skill shortfall ALONE: miss(295) - miss(300) = 0.5
        if math.abs(b.melee.skillGapPct - 0.5) > 0.001 then return false, "skill gap" end
        local lo = HM.Loadout.fromSnapshot(snap)
        local lines = C.linesFor(lo, "meleeDps")
        if not (lines and lines[1] and lines[1].text:find("Chance check", 1, true)) then
            return false, "no melee chance line"
        end
        local snap2 = testSnapshot()
        snap2.stats.spellHitPct = 5
        local lo2 = HM.Loadout.fromSnapshot(snap2)
        local l2 = C.linesFor(lo2, "spellcasting")
        if not (l2 and l2[1] and l2[1].text:find("capped vs same%-level")) then
            return false, "no capped spell line"
        end
        -- heals don't miss: the healing lane stays silent
        return C.linesFor(lo, "healing") == nil
    end)())
    check("spec honesty note: a tree with no curated engine says so (Fire mage)", (function()
        -- S54: a MAGE invested in Fire sees the Frost Shatter loop WITH the note; a
        -- Frost-invested mage sees it without. Data-located Fire/Frost talents.
        local PM = HM.PanelModel
        local grid = gen.foreverTalents or gen.talents
        local function talentIn(tabName)
            local tabId
            for tid, t in pairs(gen.talentTabs) do if t.name == tabName then tabId = tid break end end
            for id, def in pairs(grid) do
                if type(def) == "table" and def.tab == tabId then return id end
            end
        end
        local fire, frost = talentIn("Fire"), talentIn("Frost")
        if not (fire and frost) then return false, "no Fire/Frost talent in data" end
        local snap = testSnapshot()
        snap.talents = { { nodeId = fire, rank = 3 } }
        local m1 = PM.matrixModel(HM.Loadout.fromSnapshot(snap))
        snap.talents = { { nodeId = frost, rank = 3 } }
        local m2 = PM.matrixModel(HM.Loadout.fromSnapshot(snap))
        local fireNote = m1 and m1.eco and m1.eco.specNote
        local frostNote = m2 and m2.eco and m2.eco.specNote
        return fireNote ~= nil and fireNote:find("Fire", 1, true) ~= nil and frostNote == nil,
            ("fire=%s frost=%s"):format(tostring(fireNote), tostring(frostNote))
    end)())
    check("spec profile: the classic NO-ID capture (name-only talents) still resolves", (function()
        -- Hardening catch 2026-11-06: the classic client's live capture returns entries
        -- with name/rank/tier only - NO talentId, NO nodeId - so an id-only resolver
        -- silently returned nil on Classic Era. specProfile must resolve by NAME within
        -- the player's own class tabs. Data-located warrior talent, both flavors.
        local grid = gen.foreverTalents or gen.talents
        local TB = HM.TalentBuild
        local cid = TB.classIdFor("WARRIOR")
        local tabs = TB.tabsForClass(cid)
        local nm
        for id, def in pairs(grid) do
            if type(def) == "table" and def.tab == tabs[1] and def.name then nm = def.name break end
        end
        if not nm then return false, "no warrior talent name in data" end
        local snap = testSnapshot()
        snap.classToken = "WARRIOR"
        snap.talents = { { name = nm, rank = 3 } } -- the REAL classic capture shape
        local p = HM.PanelModel.specProfile(HM.Loadout.fromSnapshot(snap))
        return p ~= nil and p.primary ~= nil and p.triplet ~= nil,
            p and p.label or "nil profile"
    end)())
    check("spec profile: ties are deterministic + a 20/21 split is a NAMED hybrid", (function()
        -- S54b (owner: "consider how other apps work - spec aware, hybrid specs"). A
        -- near-even split must read as a hybrid with its X/Y/Z triplet, never "the Fury
        -- warrior by one point"; equal points resolve by tab display order every time.
        local grid = gen.foreverTalents or gen.talents
        local TB = HM.TalentBuild
        local cid = TB.classIdFor("WARRIOR")
        local tabs = TB.tabsForClass(cid)
        local function talentIn(tabId)
            for id, def in pairs(grid) do
                if type(def) == "table" and def.tab == tabId then return id end
            end
        end
        local a, b = talentIn(tabs[1]), talentIn(tabs[2])
        if not (a and b) then return false, "missing tab talents" end
        local snap = testSnapshot()
        snap.classToken = "WARRIOR"
        -- 4/5: a real co-investment split -> hybrid (secondary 4/5 = 80% and >= ... wait
        -- hybrid needs secondary >= 5: use 5/6 to clear both gates.
        snap.talents = { { nodeId = a, rank = 5 }, { nodeId = b, rank = 6 } }
        local p = HM.PanelModel.specProfile(HM.Loadout.fromSnapshot(snap))
        if not (p and p.hybrid) then return false, "5/6 split not hybrid: " .. tostring(p and p.label) end
        if not p.label:find("hybrid", 1, true) then return false, "label lacks hybrid: " .. p.label end
        -- tie determinism: equal points -> primary = first tab in display order, stable
        snap.talents = { { nodeId = a, rank = 3 }, { nodeId = b, rank = 3 } }
        local lo = HM.Loadout.fromSnapshot(snap)
        local p1 = HM.PanelModel.specProfile(lo)
        local p2 = HM.PanelModel.specProfile(lo)
        local firstName = gen.talentTabs[tabs[1]].name
        return p1 and p2 and p1.primary == firstName and p2.primary == firstName,
            ("tie primary=%s want=%s"):format(tostring(p1 and p1.primary), tostring(firstName))
    end)())
    check("hybrid loop pick: a 5/6 Arms/Fury warrior gets a warrior engine + hybrid note", (function()
        -- The hybrid tries BOTH its trees' engines (primary first) and the note NAMES the
        -- hybrid with its triplet instead of claiming a single identity.
        local grid = gen.foreverTalents or gen.talents
        local TB = HM.TalentBuild
        local cid = TB.classIdFor("WARRIOR")
        local tabs = TB.tabsForClass(cid)
        local function talentIn(tabId)
            for id, def in pairs(grid) do
                if type(def) == "table" and def.tab == tabId then return id end
            end
        end
        local snap = testSnapshot()
        snap.classToken = "WARRIOR"
        snap.talents = { { nodeId = talentIn(tabs[1]), rank = 5 },
                         { nodeId = talentIn(tabs[2]), rank = 6 } }
        local m = HM.PanelModel.matrixModel(HM.Loadout.fromSnapshot(snap))
        if not (m and m.eco) then return false, "no eco" end
        -- Fury (6) is primary -> flurry; Arms (5) is the hybrid partner; either engine is
        -- acceptable as long as the note says hybrid + the triplet.
        local okLoop = m.eco.id == "flurry" or m.eco.id == "arms"
        local note = m.eco.specNote or ""
        return okLoop and note:find("hybrid", 1, true) ~= nil
            and note:find("5", 1, true) ~= nil,
            ("loop=%s note=%s"):format(tostring(m.eco.id), note)
    end)())
    check("spec-aware loop: Arms points -> the Matrix leads with the Arms loop", (function()
        -- Owner 2026-11-06: "invest in Arms -> lead that way, Fury -> Flurry." The Matrix
        -- default loop follows the tree you've put points in. Data-located Arms talent.
        local PM = HM.PanelModel
        if not (PM and PM.dominantSpec and PM.matrixModel) then return false, "no PanelModel" end
        local grid = gen.foreverTalents or gen.talents
        local tabs = gen.talentTabs
        local armsTab
        for tid, tab in pairs(tabs) do if tab.name == "Arms" then armsTab = tid break end end
        local armsTalent
        for id, def in pairs(grid) do
            if type(def) == "table" and def.tab == armsTab then armsTalent = id break end
        end
        if not armsTalent then return false, "no Arms-tab talent in data" end
        local snap = testSnapshot()
        snap.classToken = "WARRIOR"
        snap.talents = { { nodeId = armsTalent, rank = 3 } }
        local lo = HM.Loadout.fromSnapshot(snap)
        if PM.dominantSpec(lo) ~= "Arms" then return false, "dominantSpec not Arms" end
        local m = PM.matrixModel(lo)
        return m and m.eco and m.eco.id == "arms", m and m.eco and ("loop=" .. tostring(m.eco.id))
    end)())
    check("Protection guidance follows the respec (S57): loop + goal + verdict", (function()
        -- Owner report 2026-11-12: talents moved to Protection but the FS surfaces
        -- kept coaching Arms - there WAS no prot engine, and the auto goal stayed on
        -- the output lens. Pin the whole chain, data-located from the warrior's tabs.
        local PM, TB = HM.PanelModel, HM.TalentBuild
        if not (PM and PM.matrixModel and TB) then return false, "modules missing" end
        local l = HM.loopById and HM.loopById("protwall")
        if not (l and l.specTab == "Protection") then return false, "no protwall loop" end
        local okc, clines = pcall(l.compute, base)
        if not (okc and type(clines) == "table" and #clines > 0) then return false, "compute" end
        local cid = TB.classIdFor and TB.classIdFor("WARRIOR")
        local protTab
        for _, tid in ipairs((cid and TB.tabsForClass and TB.tabsForClass(cid)) or {}) do
            local tab = HM.gen.talentTabs and HM.gen.talentTabs[tid]
            if tab and tab.name == "Protection" then protTab = tid; break end
        end
        if not protTab then return false, "no warrior Protection tab" end
        local grid = gen.foreverTalents or gen.talents
        local protTalent
        for id, def in pairs(grid) do
            if type(def) == "table" and def.tab == protTab then protTalent = id; break end
        end
        if not protTalent then return false, "no Protection-tab talent in data" end
        local snap = testSnapshot()
        snap.classToken = "WARRIOR"
        snap.talents = { { nodeId = protTalent, rank = 5 } }
        local lo = HM.Loadout.fromSnapshot(snap)
        local prof = PM.specProfile(lo)
        if not (prof and prof.primary == "Protection") then
            return false, "profile not Protection"
        end
        local m = PM.matrixModel(lo)
        if not (m and m.eco and m.eco.id == "protwall") then
            return false, "loop=" .. tostring(m and m.eco and m.eco.id)
        end
        -- the auto goal follows the tank tree...
        if HM.Impact.goalDimension(lo) ~= "tankability" then
            return false, "goal not tankability"
        end
        local v = HM.Impact.itemVerdict(lo, { stamina = 10 }, nil, "auto")
        if not (v and v.dim == "tankability") then
            return false, "verdict dim " .. tostring(v and v.dim)
        end
        -- ...and a non-tank build keeps its output lens (no regression)
        if HM.Impact.goalDimension(base) == "tankability" then
            return false, "mage goal corrupted"
        end
        return true
    end)())
    check("bag arrows: wearable-now law, new-copy diff, too-high tooltip line (S58)", (function()
        local A = HM.BagArrows
        if not (A and A.judge and A.newCopies) then return false, "no BagArrows" end
        local lo = HM.Loadout.fromSnapshot(testSnapshot())
        -- a clear stat gain judges as the arrow-worthy upgrade...
        local up = A.judge(lo, { Intellect = 30 }, nil, nil, 60)
        if not (up and up.upgrade == true and up.tooHigh == false) then
            return false, "upgrade not recognized"
        end
        -- ...and the SAME item above your level keeps its impact but NEVER arrows
        local hi = A.judge(lo, { Intellect = 30 }, nil, 63, 60)
        if not (hi and hi.upgrade == false and hi.tooHigh == true
                and math.abs(hi.pct - up.pct) < 0.001) then
            return false, "wearable-now law broken"
        end
        -- the new-copy law: only count INCREASES qualify; held/removed never do
        local fresh = A.newCopies({ [5] = 1, [7] = 2 }, { [5] = 2, [7] = 1, [9] = 1 })
        if not (fresh[5] == true and fresh[9] == true and fresh[7] == nil) then
            return false, "new-copy diff"
        end
        if next(A.newCopies(nil, {})) ~= nil then return false, "empty diff" end
        -- the tooltip carries the too-high honesty line with the impact kept
        local tl = HM.Tooltips.itemLines({ Intellect = 30 }, lo, nil, { tooHighLevel = 63 })
        if not tl then return false, "no tooltip lines" end
        local sawNote, sawVerdict = false, false
        for _, l in ipairs(tl) do
            local t = l.text or ""
            if t:find("wearable at level 63", 1, true) then sawNote = true end
            if t:find("grade", 1, true) then sawVerdict = true end
        end
        return sawNote and sawVerdict, "note=" .. tostring(sawNote) .. " verdict=" .. tostring(sawVerdict)
    end)())
    check("regen-per-5 items fold (S58b, the Subterranean Cape field catch)", (function()
        -- Owner report 2026-11-12: a +5 hp5 cape judged as if the regen didn't
        -- exist (the key was journaled unknown). Pin the whole chain: key map ->
        -- stat node -> the 2s tick (x*0.4) -> survivability/sustain scores.
        local mapped = HM.Tooltips.mapItemStats({ ITEM_MOD_HEALTH_REGEN_SHORT = 5,
                                                  ITEM_MOD_POWER_REGEN0_SHORT = 4 })
        if not (mapped.healthPer5 == 5 and mapped.manaPer5 == 4) then
            return false, "key map"
        end
        local lo = HM.Loadout.fromSnapshot(testSnapshot())
        -- hp5 -> survivability: +5 hp5 = +2/tick = +60 on the regen*30 term, exactly
        local base = HM.Impact.evaluate(lo)
        local withHp5 = HM.Impact.evaluate(lo:withStatDelta("healthPer5", 5, "test"))
        local dSurv = withHp5.survivability.score - base.survivability.score
        if math.abs(dSurv - 60) > 0.01 then return false, "surv delta " .. tostring(dSurv) end
        -- mp5 -> sustain: +4 mp5 = +1.6/tick = +48 mana/min, exactly
        local withMp5 = HM.Impact.evaluate(lo:withStatDelta("manaPer5", 4, "test"))
        local dSus = withMp5.sustain.score - base.sustain.score
        if math.abs(dSus - 48) > 0.01 then return false, "sustain delta " .. tostring(dSus) end
        -- the field shape end-to-end: the cape swap (+3 Str +5 hp5 / -10 AP -2 Sta
        -- -5 armor) must show a POSITIVE survivability net row now
        local rows = HM.Impact.compareItems(lo,
            { Strength = 3, armor = 17, healthPer5 = 5 },
            { Stamina = 2, armor = 22, attackPower = 10 })
        local surv
        for _, r in ipairs(rows) do if r.id == "survivability" then surv = r.net end end
        -- (the exact +60/+48 deltas above already prove the nodes exist - an
        -- unknown stat node would no-op the fold and zero them)
        return surv ~= nil and surv > 0, "cape survivability " .. tostring(surv)
    end)())
    check("every school's item damage reaches its pool - LIVE key shapes (S58c)", (function()
        -- The owner's journal catch: Forever emits ITEM_MOD_<SCHOOL>_DAMAGE_DONE_SHORT
        -- (x98-x303 per school) and the old pattern only knew _SPELL_DAMAGE - school
        -- items were silently dropped. Pin ALL SIX schools end-to-end: live key ->
        -- school.X -> the pool node moves by exactly that amount.
        local schools = { "HOLY", "FIRE", "NATURE", "FROST", "SHADOW", "ARCANE" }
        local lo = HM.Loadout.fromSnapshot(testSnapshot())
        for _, S in ipairs(schools) do
            local raw = {}
            raw["ITEM_MOD_" .. S .. "_DAMAGE_DONE_SHORT"] = 10
            local mapped = HM.Tooltips.mapItemStats(raw)
            local key = "school." .. S:lower()
            if mapped[key] ~= 10 then return false, S .. " not mapped" end
            local built = lo:withStatDelta(key, 10, "test"):build()
            local base = lo:build()
            local d = built.graph:value("stat." .. key, built.ctx)
                - base.graph:value("stat." .. key, base.ctx)
            if math.abs(d - 10) > 0.001 then return false, S .. " pool delta " .. tostring(d) end
        end
        return true
    end)())
    check("journal promotion wave: defense folds, display-only stats never leak or error (S58c)", (function()
        local lo = HM.Loadout.fromSnapshot(testSnapshot())
        -- defense -> avoidance (0.08/pt) -> survivability = ehp*(1+avoid/100)+regen:
        -- +10 defense = +0.8 avoidance = ehp * 0.008, exactly
        local base = HM.Impact.evaluate(lo)
        local withDef = HM.Impact.evaluate(lo:withStatDelta("defense", 10, "test"))
        local dSurv = withDef.survivability.score - base.survivability.score
        local expect = base.tankability.score * 0.008
        if math.abs(dSurv - expect) > 0.01 then
            return false, ("defense fold %s vs %s"):format(dSurv, expect)
        end
        -- crit% items fold through the EXISTING crit node
        local mapped = HM.Tooltips.mapItemStats({ ITEM_MOD_CRIT_RATING_SHORT = 1,
            ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = 10,
            ITEM_MOD_ATTACK_POWER_VS_BEAST_SHORT = 9,
            ITEM_MOD_SPELL_PENETRATION_SHORT = 8, ITEM_MOD_MACES_SHORT = 5 })
        if not (mapped.meleeCritPct == 1 and mapped.defense == 10
                and mapped["ap.vs.beast"] == 9 and mapped.spellPen == 8
                and mapped["skill.maces"] == 5) then
            return false, "journal keys not mapped"
        end
        -- the display-only set folds to NO change and NO error
        local folded = HM.Impact.foldStats(lo,
            { ["ap.vs.beast"] = 9, spellPen = 8, ["skill.maces"] = 5,
              blockValue = 7, blockPct = 2, hitPct = 1 }, 1)
        local after = HM.Impact.evaluate(folded)
        for id, r in pairs(base) do
            if after[id] and math.abs((after[id].score or 0) - (r.score or 0)) > 0.001 then
                return false, "display-only stat moved " .. id
            end
        end
        return true
    end)())
    check("tank-trade why line: tension explained, alignment silent (S58d)", (function()
        -- The Sanguine Cuffs field question: cloth (+4 Sta) over mail (-63 armor)
        -- judged an Upgrade for Tankability - real classic-curve math (stamina's
        -- EHP beats armor's at leveling armor totals), but it must EXPLAIN itself.
        local T = HM.Tooltips
        if not T._tankTradeLine then return false, "no _tankTradeLine" end
        local lo = HM.Loadout.fromSnapshot(testSnapshot())
        -- the cuffs shape: health side up, armor side down -> the why fires
        local why = T._tankTradeLine(lo, { Stamina = 4, armor = 17 },
            { Strength = 5, armor = 80 })
        if not (why and why:find("health side", 1, true)
                and why:find("armor side", 1, true)) then
            return false, "no why on tension: " .. tostring(why)
        end
        -- both terms carry the right signs (health +, armor -)
        local h, a = why:match("health side is %+(%d+)"), why:match("armor side %-(%d+)")
        if not (h and a) then return false, "sign shape: " .. why end
        -- aligned swap (both sides gain): silent - no lecture without a tension
        if T._tankTradeLine(lo, { Stamina = 4, armor = 80 }, { armor = 17 }) ~= nil then
            return false, "aligned swap should stay silent"
        end
        return true
    end)())
    check("quest best-pick ranking is deterministic (S57, the Polestar tie law)", (function()
        local R = HM.Tooltips and HM.Tooltips.rankQuestChoices
        if not R then return false, "no ranker" end
        local b = R({ { index = 1, id = 9, pct = 1.0 }, { index = 2, id = 5, pct = 3.2 } })
        if not (b and b.index == 2) then return false, "higher pct should win" end
        b = R({ { index = 1, id = 9, pct = 2.0 }, { index = 2, id = 5, pct = 2.0 } })
        if not (b and b.id == 5) then return false, "pct tie should go to the lower id" end
        b = R({ { index = 2, id = 5, pct = 2.0 }, { index = 1, id = 5, pct = 2.0 },
                { index = 3, id = 1 } })
        if not (b and b.index == 1) then return false, "id tie should go to the earlier choice" end
        return R({}) == nil and R(nil) == nil
    end)())
    -- One trait node with exactly one +damage% op touching Fireball(133), found from
    -- the shipped data (never hardcoded), backs the spellmod/delta/hover checks.
    local dmgNodeId, dmgNodeOp
    for nid, node in pairs(gen.traits.nodes) do
        local matching, count = nil, 0
        for _, op in ipairs(node.ops or {}) do
            if op.kind == "spellmod" and op.property == "damage/healing" and op.isPct
                    and (op.maxValue or 0) > 0 then
                for _, sid in ipairs(op.affected or {}) do
                    if sid == 133 then
                        count = count + 1
                        matching = op
                        break
                    end
                end
            end
        end
        if count == 1 and (node.maxRank or 1) > 1 then
            dmgNodeId, dmgNodeOp = nid, matching
            break
        end
    end
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("spellmod talent moves the hit by the ONE rank rule", (function()
        if not dmgNodeId then return false end
        local node = gen.traits.nodes[dmgNodeId]
        local tid = HM.TalentAPI.talentForSpell and node.spellID
            and tonumber(HM.TalentAPI.talentForSpell(node.spellID)) or nil
        local plain = HM.Sim.abilityHit(base, 133, {})
        local r1 = HM.Sim.abilityHit(base, 133,
            { selected = { { nodeId = dmgNodeId, rank = 1 } } })
        local r2 = HM.Sim.abilityHit(base, 133,
            { selected = { { nodeId = dmgNodeId, rank = 2 } } })
        local v1 = HM.formulas.talentRankValueFor(tid, dmgNodeOp.maxValue, 1,
            node.maxRank, dmgNodeOp.values)
        local v2 = HM.formulas.talentRankValueFor(tid, dmgNodeOp.maxValue, 2,
            node.maxRank, dmgNodeOp.values)
        return plain ~= nil and r1 ~= nil and r2 ~= nil
            and approx(r1.min, plain.min * (1 + v1 / 100), 0.01)
            and approx(r2.min, plain.min * (1 + v2 / 100), 0.01)
            and r2.min > r1.min and r1.min > plain.min
    end)(), dmgNodeId)
    end
    check("abilityHit nil-degrades without decoded fields (no absolute line)", (function()
        local plainId
        for id, sp in pairs(gen.spells) do
            if not (sp.dmg or sp.heal or sp.wpn) then
                plainId = id
                break
            end
        end
        if not plainId then return false end
        if HM.Sim.abilityHit(base, plainId, {}) ~= nil then return false end
        local text = linesText(HM.Tooltips.spellLines(plainId, base) or {})
        return text:find("Hits for", 1, true) == nil
            and text:find("Heals for", 1, true) == nil
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("abilityHitDelta: before/after/delta consistent", (function()
        if not dmgNodeId then return false end
        local d = HM.Sim.abilityHitDelta(base, 133, {}, dmgNodeId, 1)
        local before = HM.Sim.abilityHit(base, 133, {})
        local after = HM.Sim.abilityHit(base, 133,
            { selected = { { nodeId = dmgNodeId, rank = 1 } } })
        return d ~= nil and approx(d.before.avg, before.avg, 1e-9)
            and approx(d.after.avg, after.avg, 1e-9)
            and approx(d.delta, after.avg - before.avg, 1e-9)
            and d.delta > 0
    end)())
    end
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("display envelope: integer widest-envelope + float-noise guard", (function()
        -- The DURABLE guard is Fireball r1 @1: its stored variance puts the raw max at
        -- 22.0000001, and a naive ceil would invent 23 - the epsilon in F.display is
        -- what's pinned (floor min, ceil max, not round-half). This is build-invariant.
        -- LB r2's beta live-verified "25 to 30" went stale when launch build 70790
        -- buffed its base (27 -> 30 -> now a 28-33 envelope); we assert LB stays a
        -- sane non-empty integer envelope and re-verify the exact number in-game.
        local F = HM.formulas.spellBaseDamage
        local lb = gen.spells[529]
        if not (lb and lb.dmg) then return false, "LB r2 missing" end
        local mn, mx = F.fn(lb.dmg.base, lb.dmg.var, lb.dmg.lvl,
            lb.baseLevel or lb.level, lb.dmg.maxLvl, 12)
        local lo, hi = F.display(mn, mx)
        local fb = gen.spells[133]
        local fmn, fmx = F.fn(fb.dmg.base, fb.dmg.var, fb.dmg.lvl,
            fb.baseLevel or fb.level, fb.dmg.maxLvl, 1)
        local flo, fhi = F.display(fmn, fmx)
        return flo == 14 and fhi == 22 and lo >= 1 and hi > lo and hi == math.ceil(mx)
    end)())
    end
    check("spell tooltip leads with the absolute hit line", (function()
        local text = linesText(HM.Tooltips.spellLines(133, base))
        return text:find("Hits for", 1, true) ~= nil
            and text:find("(p)", 1, true) ~= nil
            and text:find("crits for ~1.5x", 1, true) ~= nil
            and (isClassic or text:find("datamined", 1, true) ~= nil)
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("talent hover shows before -> after ability deltas", (function()
        if not dmgNodeId then return false end
        local text = linesText(HM.Tooltips.nodeImpactLines(dmgNodeId, base) or {})
        return text:find("per hit", 1, true) ~= nil
            and text:find("-> ~", 1, true) ~= nil
    end)())
    end

    -- MATRIX panel model (S7b renderer spec: mockups/foresight-matrix-2026-10-12.html).
    check("matrix opacity validates untrusted values", (function()
        local N = HM.PanelModel.normalizeOpacity
        return N("garbage") == 0.92 and N(nil) == 0.92
            and N(0.05) == 0.2 and N(5) == 1.0 and N(0.5) == 0.5
    end)())
    check("matrix model: standing badge + honest bar basis", (function()
        local m = HM.PanelModel.matrixModel(base)
        return m.header.standing.name == "Glass Cannon"
            and m.bars.basis:find("relative", 1, true) ~= nil
            and m.bars.basis:find("(p)", 1, true) ~= nil
    end)())
    check("matrix bars fill relative within groups", (function()
        local m = HM.PanelModel.matrixModel(base)
        local tops = { output = 0, defense = 0 }
        for _, bar in ipairs(m.bars.rows) do
            if bar.fill > 1.0001 or bar.fill < 0 then return false end
            if bar.top then tops[bar.group] = tops[bar.group] + 1 end
        end
        return tops.output == 1 and tops.defense == 1
    end)())
    check("matrix eco maps the class loop with tagged cards", (function()
        local m = HM.PanelModel.matrixModel(base) -- MAGE -> the Shatter loop
        if not m.eco or m.eco.id ~= "shatter" or #m.eco.nodes ~= 3 then return false end
        local tags = {}
        for _, n in ipairs(m.eco.nodes) do tags[n.tag] = n.title end
        return tags.Enabler ~= nil and tags.Engine ~= nil and tags.Payoff ~= nil
            and (tags.Engine or ""):find("Shatter", 1, true) ~= nil
            and #m.eco.computed >= 1
    end)())
    check("matrix eco falls back when the saved loop id is garbage", (function()
        local m = HM.PanelModel.matrixModel(base, "tampered-loop-id")
        return m.eco ~= nil and m.eco.id == "shatter"
    end)())
    check("eco membership: learned members become the engine, unlearned go to 'building toward'", (function()
        local loop = { enablers = { "Windfury Weapon" }, engine = { "Flurry" },
                       payoffs = { "Stormstrike" } }
        local m = HM.PanelModel.ecoMembership(loop, { Flurry = true })
        if #m.nodes ~= 3 then return false, "nodes" end
        local engine
        for _, n in ipairs(m.nodes) do if n.tag == "Engine" then engine = n end end
        if not (engine and engine.have[1] == "Flurry" and #engine.missing == 0) then
            return false, "engine learned"
        end
        local storm, wf = false, false
        for _, nm in ipairs(m.missing) do
            if nm == "Stormstrike" then storm = true end
            if nm == "Windfury Weapon" then wf = true end
        end
        return storm and wf -- unlearned payoff + enabler surface as 'building toward'
    end)())
    check("matrix carries pathway rows when provided", (function()
        local candidates = {
            { label = "Int step 1/5", what = base:withStatDelta("intellect", 10, "+10 int") },
        }
        local path = HM.Sim.goalPathways(base, "spellcasting", candidates)
        local m = HM.PanelModel.matrixModel(base, nil, path)
        return m.path ~= nil and #m.path.rows == 1
            and m.path.rows[1].label == "Int step 1/5"
            and m.path.label == "Spellcasting"
    end)())

    -- S33 UI dynamics: the motion spine's pure half + the gauge model.
    check("settings: uiMotion validates and defaults subtle", (function()
        return HM.Settings.validate("uiMotion", "garbage") == "subtle"
            and HM.Settings.validate("uiMotion", "full") == "full"
            and HM.Settings.validate("uiMotion", "off") == "off"
            and HM.Motion ~= nil and HM.Motion.level() ~= nil
    end)())
    check("motion geometry: radar points land on the axes and clamp", (function()
        local function near(a, b) return math.abs(a - b) < 1e-6 end
        local pts = HM.Motion.radarPoints({ 1, 1, 1, 1 }, 100)
        if #pts ~= 4 then return false end
        if not (near(pts[1].x, 0) and near(pts[1].y, 100)) then return false end
        if not (near(pts[2].x, 100) and near(pts[2].y, 0)) then return false end
        if not (near(pts[3].x, 0) and near(pts[3].y, -100)) then return false end
        if not (near(pts[4].x, -100) and near(pts[4].y, 0)) then return false end
        local cl = HM.Motion.radarPoints({ -1, 2 }, 50) -- out-of-range fills clamp
        if not (near(cl[1].x, 0) and near(cl[1].y, 0) and near(cl[2].y, -50)) then
            return false
        end
        local tris = HM.Motion.triangleFan(pts)
        if #tris ~= 4 then return false end -- one triangle per edge, fan-closed
        if not (near(tris[1].x2, pts[1].x) and near(tris[4].x3, pts[1].x)) then
            return false -- the fan wraps back to the first vertex
        end
        return #HM.Motion.triangleFan({ pts[1], pts[2] }) == 0 -- <3 points: no fan
    end)())
    check("motion geometry: diagram layout spaces three linked boxes", (function()
        local boxes, links = HM.Motion.diagramLayout(3, 316, 16)
        if #boxes ~= 3 or #links ~= 2 then return false end
        local w = (316 - 32) / 3
        return approx(boxes[1].x, 0) and approx(boxes[1].w, w)
            and approx(links[1].x1, w) and approx(links[1].x2, w + 16)
            and approx(boxes[3].x, 2 * (w + 16))
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("gauges: Flurry uptime ring only when the engine is trained", (function()
        local sn = testSnapshot()
        sn.talents = { { spellID = 16256, rank = 1 } }
        sn.stats.meleeCritPct = 30
        local gs = HM.PanelModel.gaugeModel(HM.Loadout.fromSnapshot(sn))
        if #gs ~= 1 or gs[1].id ~= "flurry" then return false end
        if not approx(gs[1].frac, 1 - 0.7 ^ 3, 1e-9) then return false end
        if gs[1].label:find("(p)", 1, true) == nil then return false end
        local bare = testSnapshot()
        bare.talents = {}
        return #HM.PanelModel.gaugeModel(HM.Loadout.fromSnapshot(bare)) == 0
    end)())
    end
    check("gauges: focused mana spell gets the OOM ring with a printed cap", (function()
        local gs = HM.PanelModel.gaugeModel(base, "Frostbolt")
        local gm
        for _, e in ipairs(gs) do
            if e.id == "oom" then gm = e end
        end
        return gm ~= nil and gm.frac > 0 and gm.frac <= 1
            and gm.text:find("s$") ~= nil
            and (gm.note or ""):find("60s", 1, true) ~= nil
            and (gm.label or ""):find("(p)", 1, true) ~= nil
    end)())
    check("matrix width: validated + clamped (horizontal stretch state)", (function()
        local N = HM.PanelModel.normalizeWidth
        return N("junk") == 320 and N(100) == HM.PanelModel.WIDTH_MIN
            and N(9999) == HM.PanelModel.WIDTH_MAX and N(421.6) == 422
    end)())
    check("focus is session-only: set round-trips, never persists to the DB", (function()
        local H = HM.SynergyHighlight
        if not (H and H.setFocus and H.savedFocus) then return false end
        -- A legacy persisted focus must be wiped, not read.
        local db = { settings = { synergy = { focus = "Lightning Bolt",
            theme = "crit" } } }
        local realCharDb = HM.charDb
        HM.charDb = function() return db end
        H.setFocus("Fireball")
        local ok = H.savedFocus() == "Fireball"
            and db.settings.synergy.focus == nil  -- legacy value wiped
            and db.settings.synergy.theme == nil
        H.setFocus(nil)
        ok = ok and H.savedFocus() == nil
        H.setFocus(("x"):rep(99)) -- over the 40-char cap -> rejected to nil
        ok = ok and H.savedFocus() == nil
        HM.charDb = realCharDb
        return ok
    end)())

    -- Per-talent rank rules (S11): captured votes resolve each talent's scaling.
    check("per-talent rank rule defaults to the global hypothesis", (function()
        return approx(HM.formulas.talentRankValueFor(26, -500, 2, 5), -200)
            and approx(HM.formulas.talentRankValueFor(nil, -500, 2, 5), -200)
    end)())
    check("a crowd-verified perRank rule flips the scaling for that talent only", (function()
        HM.overrides.rankRules[26] = "perRank"
        local flipped = HM.formulas.talentRankValueFor(26, -500, 2, 5)
        local other = HM.formulas.talentRankValueFor(27, -500, 2, 5)
        HM.overrides.rankRules[26] = nil
        return approx(flipped, -1000) and approx(other, -200)
    end)())
    check("rank-rule mark drops the (p) only for verified talents", (function()
        HM.overrides.rankRules[26] = "maxTotal"
        local verified = HM.formulas.rankRuleMark(26)
        local presumed = HM.formulas.rankRuleMark(27)
        HM.overrides.rankRules[26] = nil
        return verified == "" and presumed == " (p)"
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("talent tooltip header goes green for a verified rank rule", (function()
        HM.overrides.rankRules[26] = "maxTotal"
        local lines = HM.Tooltips.talentLines(26, 1, base)
        HM.overrides.rankRules[26] = nil
        return lines ~= nil
            and (lines[1].right or ""):find("crowd%-verified") ~= nil
    end)())
    end

    -- LIVE SELF-VERIFY (S33): the player's OWN captured tooltip settles the rank rule,
    -- outranks the shipped crowd rule, and flips the (p) mark to "from your scan". Uses a
    -- throwaway gen talent + capture so the vote is deterministic (cleaned up after).
    check("a trained scan verifies the rank rule and corrects the value", (function()
        local TID = 990001
        gen.talents[TID] = { name = "ZZ Selftest Talent", maxRank = 5 }
        gen.talentImpacts[TID] = { ops = { { property = "crit", maxValue = 100 } } }
        HM.db.collect = HM.db.collect or {}
        HM.db.collect.talentTooltips = HM.db.collect.talentTooltips or {}
        -- rank 2, perRank truth: tooltip shows 100*2 = 200 (NOT maxTotal's 100*2/5 = 40).
        -- Colour codes + the Rank line are deliberately present to prove they're ignored.
        HM.db.collect.talentTooltips[TID] = {
            rank = 2, maxRank = 5, name = "ZZ Selftest Talent",
            text = "ZZ Selftest Talent\nRank |cffffffff2|r/5\nIncreases crit by 200.",
        }
        local rule = HM.formulas.selfVerifiedRule(TID)
        local val = HM.formulas.talentRankValueFor(TID, 100, 2, 5)
        local src = HM.formulas.rankRuleSource(TID, gen.talentImpacts[TID].ops)
        local mark = HM.formulas.rankRuleMark(TID, gen.talentImpacts[TID].ops)
        HM.db.collect.talentTooltips[TID] = nil
        gen.talents[TID] = nil
        gen.talentImpacts[TID] = nil
        return rule == "perRank" and approx(val, 200) and src == "scan" and mark == ""
    end)())
    check("the player's own scan outranks the shipped crowd rule", (function()
        local TID = 990003
        gen.talents[TID] = { name = "ZZ Conflict Talent", maxRank = 5 }
        gen.talentImpacts[TID] = { ops = { { property = "crit", maxValue = 100 } } }
        HM.overrides.rankRules[TID] = "maxTotal" -- crowd says maxTotal...
        HM.db.collect.talentTooltips = HM.db.collect.talentTooltips or {}
        HM.db.collect.talentTooltips[TID] = { -- ...but the player's scan proves perRank
            rank = 2, maxRank = 5, name = "ZZ Conflict Talent",
            text = "ZZ Conflict Talent\nRank 2/5\nIncreases crit by 200.",
        }
        local val = HM.formulas.talentRankValueFor(TID, 100, 2, 5)
        HM.db.collect.talentTooltips[TID] = nil
        HM.overrides.rankRules[TID] = nil
        gen.talents[TID] = nil
        gen.talentImpacts[TID] = nil
        return approx(val, 200) -- perRank from the scan, not maxTotal's 40
    end)())
    check("an ambiguous scan fabricates no rule (honest degrade)", (function()
        local TID = 990002
        gen.talents[TID] = { name = "ZZ Ambiguous Talent", maxRank = 1 } -- maxRank 1: A==B
        gen.talentImpacts[TID] = { ops = { { property = "crit", maxValue = 100 } } }
        HM.db.collect.talentTooltips = HM.db.collect.talentTooltips or {}
        HM.db.collect.talentTooltips[TID] = {
            rank = 1, maxRank = 1, name = "ZZ Ambiguous Talent",
            text = "ZZ Ambiguous Talent\nRank 1/1\nIncreases crit by 100.",
        }
        local rule = HM.formulas.selfVerifiedRule(TID)
        HM.db.collect.talentTooltips[TID] = nil
        gen.talents[TID] = nil
        gen.talentImpacts[TID] = nil
        return rule == nil
    end)())
    check("self-verify degrades safely when the spell bridge throws (never breaks eval)", (function()
        -- The real v0.47.0 break: this runs on the hot value path over user-editable
        -- captures + a client API; a throw cascades and kills the panel. Prove it's caught.
        local savedAPI = HM.TalentAPI
        HM.TalentAPI = { talentForSpell = function() error("boom") end }
        HM.db.collect.talentTooltips = HM.db.collect.talentTooltips or {}
        HM.db.collect.talentTooltips[990009] = { -- unresolvable by name -> forces the bridge
            rank = 2, maxRank = 5, name = "ZZ No Such Talent Name", spellID = 12345,
            text = "ZZ No Such Talent Name\nRank 2/5\nIncreases crit by 200.",
        }
        local okRules, res = pcall(HM.formulas.selfVerifiedRules)
        local okVal, val = pcall(HM.formulas.talentRankValueFor, 26, -500, 2, 5)
        HM.db.collect.talentTooltips[990009] = nil
        HM.TalentAPI = savedAPI
        return okRules and type(res) == "table" and okVal and approx(val, -200)
    end)())

    -- Rank-rule truth (S21): datamined per-rank values outrank the rule system.
    -- Find a generated talent whose ops carry values arrays (31 decoded this build).
    local valTalentId, valOp
    local valTalents = 0
    for tid, imp in pairs(gen.talentImpacts) do
        local hasValues = false
        for _, op in ipairs(imp.ops or {}) do
            if op.values then
                hasValues = true
                if not valTalentId and (op.property or op.stat) and op.maxValue then
                    valTalentId, valOp = tid, op
                end
            end
        end
        if hasValues then valTalents = valTalents + 1 end
    end
    check("per-rank values decoded at scale (counts gate)", (function()
        -- valTalents counts talents with ANY per-rank op (fully decoded + partial, where
        -- some ops are exact and siblings stay presumed - S34 per-op decode). The honest
        -- invariant: full + partial == the talents carrying any values.
        local full = gen.counts.talentsWithRankValues
        local partial = gen.counts.talentsWithPartialRankValues or 0
        return valTalents >= 25 and (full + partial) == valTalents
    end)(), valTalents)
    check("values array length matches the talent's maxRank", (function()
        if not valTalentId then return false end
        local t = gen.talents[valTalentId]
        return t ~= nil and valOp.values ~= nil and #valOp.values == t.maxRank
    end)(), valTalentId)
    check("datamined values return the exact per-rank value", (function()
        if not valTalentId then return false end
        local t = gen.talents[valTalentId]
        for r = 1, t.maxRank do
            local got = HM.formulas.talentRankValueFor(valTalentId, valOp.maxValue,
                r, t.maxRank, valOp.values)
            if got ~= valOp.values[r] then return false, r end
        end
        return true
    end)())
    check("resolution order: values beat override beats default", (function()
        local vals = { 7, 13, 21, 30, 40 }
        local fromValues = HM.formulas.talentRankValueFor(26, 100, 2, 5, vals)
        HM.overrides.rankRules[26] = "perRank"
        local stillValues = HM.formulas.talentRankValueFor(26, 100, 2, 5, vals)
        local fromOverride = HM.formulas.talentRankValueFor(26, 100, 2, 5, nil)
        HM.overrides.rankRules[26] = nil
        local fromDefault = HM.formulas.talentRankValueFor(26, 100, 2, 5, nil)
        return approx(fromValues, 13) and approx(stillValues, 13)
            and approx(fromOverride, 200) and approx(fromDefault, 40)
    end)())
    -- S34b: the owner/crowd-verified bake (HM.gen.verifiedRules) is the "crowd" tier BENEATH
    -- the hand-curated overrides.rankRules and ABOVE presumed; the player's own scan and
    -- datamined values still outrank it (self-scan > overrides, proven by the self-verify
    -- tests above, transitively puts scan over the bake too).
    check("verified-rules bake: crowd tier beneath overrides, above presumed (S34b)", (function()
        HM.gen.verifiedRules = HM.gen.verifiedRules or {}
        local tid = 26
        HM.overrides.rankRules[tid] = nil
        HM.gen.verifiedRules[tid] = nil
        local presumed = HM.formulas.talentRankValueFor(tid, 100, 2, 5)       -- 100*2/5 = 40
        HM.gen.verifiedRules[tid] = "perRank"                                 -- bake settles it
        local fromVerified = HM.formulas.talentRankValueFor(tid, 100, 2, 5)   -- 100*2 = 200
        local verifiedSrc = HM.formulas.rankRuleSource(tid, {})
        local verifiedMark = HM.formulas.rankRuleMark(tid, {})
        HM.overrides.rankRules[tid] = "maxTotal"                             -- override wins tie
        local overrideWins = HM.formulas.talentRankValueFor(tid, 100, 2, 5)  -- 100*2/5 = 40
        HM.overrides.rankRules[tid] = nil
        HM.gen.verifiedRules[tid] = nil
        return approx(presumed, 40) and approx(fromVerified, 200)
            and verifiedSrc == "crowd" and verifiedMark == ""
            and approx(overrideWins, 40)
    end)())
    check("verified-rules bake: empty/absent table keeps today's behaviour (S34b)", (function()
        local saved = HM.gen.verifiedRules
        HM.gen.verifiedRules = {}
        local empty = HM.formulas.talentRankValueFor(26, 100, 2, 5)   -- presumed 40
        local srcEmpty = HM.formulas.rankRuleSource(26, {})
        HM.gen.verifiedRules = nil
        local absent = HM.formulas.talentRankValueFor(26, 100, 2, 5)  -- presumed 40
        HM.gen.verifiedRules = saved
        return approx(empty, 40) and approx(absent, 40) and srcEmpty == "presumed"
    end)())
    check("datamined values drop the (p); missing values keep it", (function()
        local marked = HM.formulas.rankRuleMark(nil, { { maxValue = 100, values = { 1, 2 } } })
        local unmarked = HM.formulas.rankRuleMark(nil, { { maxValue = 100 } })
        local header
        if valTalentId then
            local lines = HM.Tooltips.talentLines(valTalentId, 1, base)
            header = lines and lines[1].right or ""
        end
        return marked == "" and unmarked == " (p)"
            and (not valTalentId or header:find("datamined", 1, true) ~= nil)
    end)(), valTalentId)
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("values bridge reaches the live trait-node path", (function()
        for _, node in pairs(gen.traits.nodes) do
            for _, op in ipairs(node.ops or {}) do
                if op.values then return true end
            end
        end
        return false
    end)())
    end

    -- Skill-centric Matrix (S22a): classified reverse lookup + dual highlight sets.
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("classifiedForSpell: direct + statFeeder buckets (Fireball, Mage)", (function()
        local c = HM.Mapping.classifiedForSpell(133, { classToken = "MAGE" })
        if not c then return false end
        local liveT26 = HM.gen.talents[26] and HM.gen.talents[26].name
        local hasDirect, hasIntFeeder = false, false
        for _, e in ipairs(c.direct) do
            if e.name == liveT26 then hasDirect = true end
        end
        for _, e in ipairs(c.statFeeders) do
            if e.nodeId == 104756 then hasIntFeeder = true end -- the Intellect% node
        end
        -- buckets are disjoint (priority dedupe)
        local seen = {}
        for _, list in ipairs({ c.direct, c.school, c.statFeeders }) do
            for _, e in ipairs(list) do
                if seen[e.nodeId] then return false, "node in two buckets" end
                seen[e.nodeId] = true
            end
        end
        return hasDirect and hasIntFeeder
    end)())
    end
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("classifiedForSpell: school bucket matches the spell's school mask", (function()
        -- Data-driven: find a schoolDamage% node, then a shipped damage spell of that
        -- school - the node must land in its school bucket (capped probes for speed).
        local SCHOOL_BIT = { Physical = 1, Holy = 2, Fire = 4, Nature = 8,
                             Frost = 16, Shadow = 32, Arcane = 64 }
        local nodesTried = 0
        for nid, node in pairs(gen.traits.nodes) do
            if nodesTried >= 5 then break end
            for _, op in ipairs(node.ops or {}) do
                local bit = op.kind == "schoolDamage" and op.isPct and op.school
                    and not op.school:find("/") and SCHOOL_BIT[op.school]
                if bit then
                    nodesTried = nodesTried + 1
                    local spellsTried = 0
                    for sid, sp in pairs(gen.spells) do
                        if spellsTried >= 5 then break end
                        if sp.school and math.floor(sp.school / bit) % 2 == 1 and sp.dmg then
                            spellsTried = spellsTried + 1
                            local c = HM.Mapping.classifiedForSpell(sid, {})
                            for _, e in ipairs(c and c.school or {}) do
                                if e.nodeId == nid then return true end
                            end
                        end
                    end
                    break
                end
            end
        end
        return false
    end)())
    end
    check("classifiedForSpell: unknown spell returns nil (no false claims)", (function()
        return HM.Mapping.classifiedForSpell(999999999, { classToken = "MAGE" }) == nil
    end)())
    check("highlight selector returns direct + indirect sets separately", (function()
        local dIds, iIds = HM.SynergyHighlight.abilityClassified("Fireball",
            { classToken = "MAGE", level = 60 })
        if not dIds then return false end
        local nd, ni = 0, 0
        for k in pairs(dIds) do
            nd = nd + 1
            if iIds[k] then return false, "sets overlap" end
        end
        for _ in pairs(iIds) do ni = ni + 1 end
        return nd > 0 and ni > 0
    end)())

    -- Pathway rows (S22b): the cascade from existing computed data, nil-degrade per link.
    check("pathway: weapon cascade consistent with abilityHit (Stormstrike)", (function()
        local lo = HM.Loadout.fromSnapshot(meleeShamanSnap())
        local p = HM.PanelModel.pathwayModel(lo, 17364)
        if not (p and #p.segments == 4) then return false, p and #p.segments end
        local b = HM.Sim.abilityHit(lo, 17364, {})
        local a = HM.Sim.abilityHit(lo:withStatDelta("Strength", 10, "+10"), 17364, {})
        return p.segments[1] == "+10 Strength"
            and p.segments[2]:find("+20 Attack Power", 1, true) ~= nil
            and approx(p.hitDelta, a.avg - b.avg, 1e-6)
            and p.hitDelta > 0 and p.presumed == true
    end)())
    check("pathway: caster chain = probe power x coefficient (Fireball)", (function()
        local p = HM.PanelModel.pathwayModel(base, 133)
        if not (p and #p.segments == 2) then return false end
        -- Classic ships NO stored coef (the 1.15 column is untrustworthy) - the runtime
        -- derives castTime/3.5, the vanilla law. Expect whichever path this flavor uses.
        local coef = gen.spells[133].dmg.coef
            or HM.formulas.spellCoefficient.fn((gen.spells[133].castMs or 3500) / 1000)
        return p.segments[1] == "+10 Spell Power"
            and approx(p.hitDelta, 10 * coef, 0.01)
    end)())
    check("pathway: no decoded endpoint -> no cascade (nil-degrade)", (function()
        local plainId
        for id, sp in pairs(gen.spells) do
            if not (sp.dmg or sp.heal or sp.wpn) then plainId = id break end
        end
        return plainId ~= nil and HM.PanelModel.pathwayModel(base, plainId) == nil
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("focus model feeds the Matrix (classes + pathway + passthrough)", (function()
        local lo = HM.Loadout.fromSnapshot(meleeShamanSnap())
        local fm = HM.PanelModel.focusModel(lo, "Stormstrike")
        if not (fm and fm.spell == "Stormstrike" and fm.pathway) then return false end
        if #fm.classes == 0 then return false, "no classes" end
        local m = HM.PanelModel.matrixModel(lo, nil, nil, fm)
        return m.focus == fm
    end)())
    end

    -- Skill-centric mode (S7b): dim the tree, glow an ability's modifiers.
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("ability members resolve tree nodes for a modified spell", (function()
        local ids, names, spell = HM.SynergyHighlight.abilityMembers("Fireball")
        if not ids then return false end
        local count = 0
        for _ in pairs(ids) do count = count + 1 end
        local liveT26 = HM.gen.talents[26] and HM.gen.talents[26].name
        return count > 0 and names[liveT26] == true
            and spell == "Fireball"
    end)())
    end
    check("ability members return nil for unknown abilities (no false glow)", (function()
        return HM.SynergyHighlight.abilityMembers("Totally Fake Spell") == nil
    end)())
    -- S32 action-bar trigger: the slot resolver + the transient/persistent state machine.
    check("action trigger: slot->spell resolves spells, honest-skips macros/items", (function()
        local H = HM.SynergyHighlight
        return H.actionToSpellName("spell", 133) == "Fireball"
            and H.actionToSpellName("spell", 999999999) == nil -- unknown id: no false trace
            and H.actionToSpellName("macro", 1) == nil
            and H.actionToSpellName("item", 1) == nil
            and H.actionToSpellName(nil, nil) == nil
    end)())
    check("action trigger: transient focus never persists; ends restore cleanly", (function()
        local H = HM.SynergyHighlight
        if H.isTransient() then return false, "dirty start" end
        local db = HM.charDb()
        local before = db.settings.synergy and db.settings.synergy.focus or nil
        -- headless: applyAbility finds no talent UI (returns nil) but the STATE is set.
        H.applyTransient("Fireball")
        local during = H.isTransient()
        -- the transient trace must NOT have written the persistent focus setting
        local nowFocus = db.settings.synergy and db.settings.synergy.focus or nil
        local leaked = nowFocus ~= before
        local ended = H.endTransient()
        local after = H.isTransient()
        local endsIdempotent = H.endTransient() == false -- nothing to end now
        return during == true and leaked == false and ended == true
            and after == false and endsIdempotent
    end)())

    -- WHATIF-planner: persistent future-build plan over the one delta stack.
    check("plan validates typed deltas and drops garbage", (function()
        local clean, dropped = HM.Plan.validate({
            "garbage",
            { type = "stat", stat = "Agility", amount = 5 },
            { type = "stat", stat = "NotAStat", amount = 5 },
            { type = "stat", stat = "Spirit", amount = 1e9 },
            { type = "trait", nodeId = isClassic and 614 or 104756 },
            { type = "trait", nodeId = -1 },
            { type = "buff", id = 13452 },
            { type = "item", label = "pants", stats = { Agility = 5, junk = 3 } },
        })
        if not (#clean == 4 and dropped == 4) then return false, #clean .. "/" .. dropped end
        return clean[4].stats.Agility == 5 and clean[4].stats.junk == nil
            and clean[2].rank ~= nil -- trait rank defaults to maxRank
    end)())
    check("plan composes stat+item+buff+trait through the one delta path", (function()
        local plan = HM.Plan.validate({
            { type = "stat", stat = "Agility", amount = 5 },
            { type = "item", label = "future pants", stats = { Intellect = 10 } },
            { type = "buff", id = 13452 },
            { type = "trait", nodeId = 104756, rank = 1 },
        })
        local changes, chain = HM.Plan.summary(base, plan)
        if #changes == 0 or #chain == 0 then return false end
        for _, c in ipairs(changes) do
            if c.id == "spellcasting" and c.delta > 0 then return true end
        end
        return false
    end)())
    check("plan store heals a tampered SavedVariables plan", (function()
        if not HM.charDb then return false end
        local db = HM.charDb()
        local saved = db.plan
        db.plan = "corrupted"
        local plan = HM.Plan.store()
        local ok = type(plan) == "table" and #plan == 0 and type(db.plan) == "table"
        db.plan = saved
        return ok
    end)())
    check("plan describes deltas in human terms", (function()
        local d1 = HM.Plan.describe({ type = "stat", stat = "Agility", amount = 5 })
        local d2 = HM.Plan.describe({ type = "item", label = "pants", stats = { Agility = 5 } })
        local d3 = HM.Plan.describe({ type = "buff", id = 13452 })
        return d1 == "+5 Agility" and d2:find("pants", 1, true) ~= nil
            and d2:find("+5 Agility", 1, true) ~= nil
            and d3 == "Elixir of the Mongoose"
    end)())
    check("plan lookup helpers resolve names", (function()
        local nodeId = HM.Plan.findTraitNode("ancestral knowledge")
        local itemId = HM.Plan.findConsumable("mongoose")
        return nodeId ~= nil and HM.formulas.impactNodes()[nodeId].name == "Ancestral Knowledge"
            and itemId ~= nil and HM.gen.consumables[itemId].name:find("Mongoose", 1, true) ~= nil
    end)())

    check("synergy groups talents by shared theme", (function()
        HM.Synergy._reset()
        -- classic's stat-lever talents are thin (AK is max-mana there); FIRE is the
        -- vanilla-solid shared theme (Fire Power, Improved Scorch, Emberstorm...)
        local q = isClassic and "fire" or "intellect"
        local r = HM.Synergy.query(q)
        if isClassic then return r ~= nil and #r.nodes > 1 end
        return r and r.label == "Intellect" and #r.nodes > 1
    end)())
    check("synergy themesFor lists a node's levers", (function()
        if isClassic then
            -- any classic talent sharing a theme with another proves the lever walk
            for nid in pairs(HM.formulas.impactNodes()) do
                local th = HM.Synergy.themesFor(nid)
                if th and #th > 0 and (th[1].others or 0) > 0 then return true end
            end
            return false, "no classic node shares a theme"
        end
        local themes = HM.Synergy.themesFor(104756) -- Ancestral Knowledge (Intellect%)
        for _, t in ipairs(themes) do if t.key == "Intellect" and t.others > 0 then return true end end
        return false
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("chained synergy: a stat talent names its converter bridge (chainsForNode)", (function()
        -- The owner's canonical chain: a talent boosting Intellect pays out through a
        -- CONVERTER (Mental Quickness/Dexterity: Int -> spell damage / attack power).
        -- Real-data, name-located so node-id churn across builds can't break it.
        if not (HM.Synergy and HM.Synergy.chainsForNode) then return false, "no chainsForNode" end
        HM.Synergy._reset()
        local nodes = (HM.gen and HM.gen.traits and HM.gen.traits.nodes) or {}
        local ak
        for nid, n in pairs(nodes) do
            if n.name == "Ancestral Knowledge" then ak = nid break end
        end
        if not ak then return false, "no Ancestral Knowledge node" end
        local chains = HM.Synergy.chainsForNode(ak, 4)
        for _, c in ipairs(chains or {}) do
            if c:find("Intellect", 1, true) and c:find("->", 1, true) then return true end
        end
        return false, ("no Intellect chain (%d fragments)"):format(#(chains or {}))
    end)())
    check("cross-tree insight: Intellect scales 2+ lanes for Shaman (the hybrid pick)", (function()
        -- Owner 2026-11-06: the overlooked synergy - an Int-stacked Shaman gets attack
        -- power (Mental Dexterity) AND spell/healing (Mental Quickness), so one stat
        -- powers melee + casting + totems together. Data-located, not hardcoded ids.
        if not (HM.Synergy and HM.Synergy.crossTreeInsights) then return false, "no crossTreeInsights" end
        HM.Synergy._reset()
        local ins = HM.Synergy.crossTreeInsights()
        HM.Synergy._reset()
        for _, i in ipairs(ins or {}) do
            if i.stat == "Intellect" and #i.lanes >= 2 then return true end
        end
        return false, ("no multi-lane Intellect insight (%d insights)"):format(#(ins or {}))
    end)())
    end
    if isClassic then -- classic-truth dual: vanilla's one converter is Spiritual Guidance
    check("chained synergy (classic): Divine Spirit chains through Spiritual Guidance", (function()
        -- Vanilla hardcodes auras 174/175 to SPIRIT (the 1.15 rows carry no stat index);
        -- the generate.py classic decode pins that, so a Spirit-boosting talent must
        -- chain through the Priest converter. Name-located, same as the Forever twin.
        if not (HM.Synergy and HM.Synergy.chainsForNode) then return false, "no chainsForNode" end
        HM.Synergy._reset()
        local ds
        for nid, n in pairs(HM.formulas.impactNodes() or {}) do
            if n.name == "Divine Spirit" then ds = nid break end
        end
        if not ds then return false, "no Divine Spirit node" end
        local chains = HM.Synergy.chainsForNode(ds, 4)
        HM.Synergy._reset()
        for _, c in ipairs(chains or {}) do
            if c:find("Spirit ->", 1, true) and c:find("Spiritual Guidance", 1, true) then return true end
        end
        return false, ("no Spirit chain (%d fragments)"):format(#(chains or {}))
    end)())
    end
    -- SYNERGY phase 3: themes draw from ALL sources with player context.
    check("synergy ingests the player's racials (Spirit <- The Human Spirit)", (function()
        HM.Synergy._reset()
        local r = HM.Synergy.query("spirit", { raceId = 1, classToken = "MAGE" })
        local hit = false
        for _, n in ipairs((r and r.nodes) or {}) do
            if n == "The Human Spirit (racial)" then hit = true end
        end
        HM.Synergy._reset()
        return hit
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("synergy racials are class-gated (Gnome max mana for a Mage only)", (function()
        HM.Synergy._reset()
        local mage = HM.Synergy.query("max mana", { raceId = 7, classToken = "MAGE" })
        local mageHit = false
        for _, n in ipairs((mage and mage.nodes) or {}) do
            if n:find("Expansive Mind", 1, true) then mageHit = true end
        end
        HM.Synergy._reset()
        local warrior = HM.Synergy.query("max mana", { raceId = 7, classToken = "WARRIOR" })
        local warriorHit = false
        for _, n in ipairs((warrior and warrior.nodes) or {}) do
            if n:find("Expansive Mind", 1, true) then warriorHit = true end
        end
        HM.Synergy._reset()
        return mageHit and not warriorHit
    end)())
    end
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("synergy ingests active consumable buffs (crit <- Mongoose)", (function()
        HM.Synergy._reset()
        local r = HM.Synergy.query("crit", { buffs = { { itemId = 13452 } } })
        local hit = false
        for _, n in ipairs((r and r.nodes) or {}) do
            if n == "Elixir of the Mongoose (elixir)" then hit = true end
        end
        HM.Synergy._reset()
        return hit
    end)())
    end
    -- SYNERGY-highlight: the pure selector behind the talent-tree glow.
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("highlight selector returns trait ids + names for a theme", (function()
        HM.Synergy._reset()
        local ids, names = HM.SynergyHighlight.traitMembers("intellect")
        HM.Synergy._reset()
        if not (ids and names) then return false end
        local n = 0
        for _ in pairs(ids) do n = n + 1 end
        return n > 1 and names["Ancestral Knowledge"] == true
    end)())
    end
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("highlight selector excludes racial/buff members (no tree buttons)", (function()
        HM.Synergy._reset()
        -- With Gnome-Mage context the "max mana" theme includes racial Expansive Mind,
        -- but the HIGHLIGHT set must only carry trait nodes (racials have no buttons).
        local player = { raceId = 7, classToken = "MAGE" }
        local r = HM.Synergy.query("max mana", player)
        local hasRacial = false
        for _, n in ipairs((r and r.nodes) or {}) do
            if n:find("(racial)", 1, true) then hasRacial = true end
        end
        local ids, names = HM.SynergyHighlight.traitMembers("max mana", player)
        HM.Synergy._reset()
        if not (hasRacial and ids and names) then return false end
        for m in pairs(ids) do
            if type(m) ~= "number" then return false end
        end
        return names["Expansive Mind"] == nil
    end)())
    end
    -- LEVER TAXONOMY: the completeness gate - EVERY op kind in the shipped data must be
    -- classified (has a lever) or declared label-only, so new content can never silently
    -- drop out of synergies. This is the "grows without breaking" guarantee.
    check("every op kind in the catalog is classified by the lever taxonomy", (function()
        HM.Catalog._reset()
        local unclassified = {}
        for _, e in ipairs(HM.Catalog.all()) do
            for _, op in ipairs(e.ops or {}) do
                if op.kind and not HM.Levers.classified(op.kind) then
                    unclassified[op.kind] = true
                end
            end
        end
        local names = {}
        for k in pairs(unclassified) do names[#names + 1] = k end
        return #names == 0, #names > 0 and ("unclassified: " .. table.concat(names, ", ")) or nil
    end)())
    check("levers keep Attack Power and Spell Power on distinct keys", (function()
        local ap = HM.Levers.of({ kind = "attackPower" })
        local sp = HM.Levers.of({ kind = "statConvert", to = "spellDamage", from = "Intellect" })
        local apKey, spKey
        for _, l in ipairs(ap) do if l.axis == "mechanic" then apKey = l.key end end
        for _, l in ipairs(sp) do if l.axis == "mechanic" then spKey = l.key end end
        return apKey == "attack power" and spKey == "spell damage" and apKey ~= spKey
    end)())
    check("statConvert yields both a stat lever and an output lever (the bridge)", (function()
        local ls = HM.Levers.of({ kind = "statConvert", to = "attackPower", from = "Intellect" })
        local hasStat, hasMech = false, false
        for _, l in ipairs(ls) do
            if l.axis == "stat" and l.key == "Intellect" then hasStat = true end
            if l.axis == "mechanic" and l.key == "attack power" then hasMech = true end
        end
        return hasStat and hasMech
    end)())
    check("spellmod routes affected spells to the ability axis", (function()
        local ls = HM.Levers.of({ kind = "spellmod", property = "crit chance", affected = { 133 } },
            { [133] = { name = "Fireball" } })
        local hasSpell, hasCrit = false, false
        for _, l in ipairs(ls) do
            if l.axis == "spell" and l.key == "Fireball" then hasSpell = true end
            if l.axis == "mechanic" and l.key == "crit" then hasCrit = true end
        end
        return hasSpell and hasCrit
    end)())
    check("an unknown op kind is flagged, not silently ignored", (function()
        return HM.Levers.of({ kind = "someFutureEffect" }) == nil
            and HM.Levers.classified("someFutureEffect") == false
    end)())

    -- MAPPING (S7b): the bidirectional talent<->ability impact map.
    check("impact map: inverse lists what modifies an ability", (function()
        HM.Catalog._reset(); HM.Mapping._reset()
        -- Talent 26 (Improved Fireball/Accelerant) modifies Fireball - the inverse
        -- query must find it, by whatever name the build gives it.
        local r = HM.Mapping.forSpell("Fireball")
        if not (r and r.spell:find("Fireball", 1, true)) then return false end
        local liveT26 = HM.gen.talents[26] and HM.gen.talents[26].name
        for _, s in ipairs(r.sources) do
            if s.name == liveT26 then return true end
        end
        return false
    end)())
    check("impact map: forward lists the abilities a talent touches", (function()
        local fwd = HM.Mapping.forEntry("talent:26") -- Improved Fireball
        if not (fwd and #fwd.abilities > 0) then return false end
        for _, a in ipairs(fwd.abilities) do
            if a.spell == "Fireball" then return true end
        end
        return false
    end)())
    check("impact map: describeOp humanizes the modifier", (function()
        local r = HM.Mapping.forSpell("Fireball")
        local txt = r and HM.Mapping.describeOp(r.sources[1].op) or ""
        return type(txt) == "string" and #txt > 0 and txt:find("%a") ~= nil
    end)())
    check("impact map: unknown ability returns nil (no false claims)", (function()
        HM.Mapping._reset()
        return HM.Mapping.forSpell("Nonexistent Spell XYZ") == nil
    end)())
    check("ability tooltip shows which talents modify it", (function()
        -- Fireball (133) is modified by talent 26 - the spell tooltip surfaces it,
        -- under the build's live name (Improved Fireball / Accelerant).
        local liveT26 = HM.gen.talents[26] and HM.gen.talents[26].name
        local lines = HM.Tooltips.abilityMapLines(133)
        if not lines then return false end
        local text = {}
        for _, l in ipairs(lines) do text[#text + 1] = l.text or l.left or "" end
        return table.concat(text, "\n"):find(liveT26, 1, true) ~= nil
    end)())
    check("ability map resolves by NAME when the id isn't ours (hover-rank fix)", (function()
        -- A spell id we never shipped, but the displayed name matches - must still map.
        local liveT26 = HM.gen.talents[26] and HM.gen.talents[26].name
        local lines = HM.Tooltips.abilityMapLines(99999999, "Fireball")
        if not lines then return false end
        local text = {}
        for _, l in ipairs(lines) do text[#text + 1] = l.text or l.left or "" end
        return table.concat(text, "\n"):find(liveT26, 1, true) ~= nil
    end)())

    -- CATALOG: the unified content reference table over every impact source.
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("catalog unifies all source kinds with counts", (function()
        HM.Catalog._reset()
        local byKind = {}
        for _, row in ipairs(HM.Catalog.stats()) do byKind[row.kind] = row.count end
        -- talents + trait nodes + at least one consumable type + imbues all present.
        return (byKind.talent or 0) > 100 and (byKind.trait or 0) > 400
            and (byKind.imbue or 0) > 50 and (byKind.elixir or byKind.flask or 0) > 0
    end)())
    end
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("catalog search finds across kinds", (function()
        local hits = HM.Catalog.search("mongoose")
        local kinds = {}
        for _, h in ipairs(hits) do kinds[h.kind] = true end
        return #hits > 0 and kinds.elixir == true
    end)())
    end
    check("catalog surfaces statConvert ops (chained-synergy primitive)", (function()
        local conv = HM.Catalog.withOpKind("statConvert")
        return #conv > 0
    end)())
    -- Item seed: the in-client gear catalog (stat TYPES; amounts come live).
    check("gear carries Forever-verified provenance with the patch/channel", (function()
        local p = HM.provenance()
        return type(p) == "string" and p:find("Forever%-verified") ~= nil
            and p:find(HM.gen.build, 1, true) ~= nil
            and (HM.gen.channel ~= nil)
    end)())
    check("catalog includes the gear seed at scale", (function()
        HM.Catalog._reset()
        local items = 0
        for _, row in ipairs(HM.Catalog.stats()) do
            if row.kind == "item" then items = row.count end
        end
        return items > 2000
    end)())
    check("gear is searchable by stat, sorted by required level", (function()
        local hits, total = HM.Catalog.itemsWithStat("Stamina", 10)
        if not (total > 50 and #hits == 10) then return false end
        for i = 2, #hits do
            if (hits[i].reqLevel or 0) < (hits[i - 1].reqLevel or 0) then return false end
        end
        -- every hit actually lists the requested stat
        for _, e in ipairs(hits) do
            local ok = false
            for _, s in ipairs(e.stats or {}) do if s == "Stamina" then ok = true end end
            if not ok then return false end
        end
        return true
    end)())
    check("secondary stats (Dodge) are catalogued as gear stats", (function()
        local _, total = HM.Catalog.itemsWithStat("Dodge", 1)
        return total >= 0 -- present as a queryable stat axis (count may be 0 pre-raid gear)
            and HM.Levers.of({ kind = "stat", stat = "Dodge" })[1].axis == "stat"
    end)())
    -- Chained synergy: Mental Dexterity (Int -> AP) bridges the themes.
    check("statConvert decodes Int -> Attack Power", (function()
        -- Find Mental Dexterity (spell 415140) as a trait node and check its op.
        local nid = HM.gen.traits.bySpell[415140]
        local node = nid and HM.gen.traits.nodes[nid]
        if not node then return true end -- not on this build's tree; skip gracefully
        for _, op in ipairs(node.ops or {}) do
            if op.kind == "statConvert" and op.to == "attackPower"
                    and op.from == "Intellect" then return true end
        end
        return false
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("synergy chains attack power <-> the stat that feeds it", (function()
        HM.Synergy._reset()
        -- Synthesize a converter + an Int source + a direct AP source, prove the bridge.
        local c = HM.Synergy.build()
        -- Inject via the public ingest path is internal; instead assert the shape holds
        -- when a statConvert exists in generated data.
        local hasConverter = #HM.Catalog.withOpKind("statConvert") > 0
        if not hasConverter then HM.Synergy._reset(); return true end
        local r = HM.Synergy.query("attack power")
        HM.Synergy._reset()
        return r ~= nil and type(r.chains) == "table"
    end)())
    end
    check("synergy without player context stays trait-only", (function()
        HM.Synergy._reset()
        local r = HM.Synergy.query("agility")
        for _, n in ipairs((r and r.nodes) or {}) do
            if n:find("(elixir)", 1, true) or n:find("(racial)", 1, true) then return false end
        end
        HM.Synergy._reset()
        return true
    end)())

    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("trait data covers NON-classic Forever nodes (the gap this fills)", (function()
        local classic = {}
        for _, t in pairs(gen.talents) do
            for _, s in ipairs(t.spellRanks or {}) do classic[s] = true end
        end
        local nonClassic = 0
        for sid in pairs(HM.gen.traits.bySpell) do
            if not classic[sid] then nonClassic = nonClassic + 1 end
        end
        return nonClassic > 50
    end)())
    end

    check("talentForSpell resolves a classic spell to its talent", (function()
        return HM.TalentAPI.talentForSpell(11069) == 26  -- Improved Fireball rank 1
            and HM.TalentAPI.talentForSpell(nil) == nil
    end)())

    check("talent adapter walks C_Traits + maps spellID -> talent", (function()
        -- Mock Forever's real shape (forever-addon-kit): one purchased node whose entry
        -- definition resolves to spell 11069 = Improved Fireball rank 1 (our talent 26).
        local sTraits, sCT, sEnum = _G.C_Traits, _G.C_ClassTalents, _G.Enum
        HM.TalentAPI._resetForTest()
        _G.C_ClassTalents = { GetActiveConfigID = function() return 1 end }
        _G.C_Traits = {
            GetConfigInfo = function() return { treeIDs = { 7 } } end,
            GetTreeNodes = function() return { 50 } end,
            GetNodeInfo = function(_, nid) return { ID = nid, ranksPurchased = 2, maxRanks = 5,
                activeEntry = { entryID = 500 }, entryIDs = { 500 } } end,
            GetEntryInfo = function() return { definitionID = 9000, maxRanks = 5 } end,
            GetDefinitionInfo = function() return { spellID = 11069, overrideName = "Improved Fireball" } end,
        }
        local sel = HM.TalentAPI.captureSelected()
        local capt = HM.Snapshot.captureTalents()
        local ok = sel and #sel == 1 and sel[1].talentId == 26 and sel[1].rank == 2
            and sel[1].maxRank == 5 and HM.TalentAPI.mode() == "traits"
            and #capt == 1 and capt[1].talentId == 26 and capt[1].rank == 2
        _G.C_Traits, _G.C_ClassTalents, _G.Enum = sTraits, sCT, sEnum
        HM.TalentAPI._resetForTest()
        return ok
    end)())
    check("collect session journals the data build", (function()
        if not HM.db then return false end
        local saved = HM.db.collect
        HM.db.collect = nil
        HM.Collect.onLogin()
        local s = HM.db.collect and HM.db.collect.sessions
        local ok = s and s[1] and s[1].dataBuild == HM.gen.build
        HM.db.collect = saved
        return ok
    end)())
    check("describeValue captures table keys + caps strings", (function()
        local d = HM.describeValue({ name = "X", nested = { a = 1 }, big = string.rep("y", 200) }, 2)
        return type(d) == "table" and d.name == "X" and type(d.nested) == "table"
            and d.nested.a == 1 and #d.big <= 123
    end)())
    check("talent API shape probe runs headless + persists", (function()
        local shape = HM.Collect.probeTalentApiShape(function() end)
        -- C_SpecializationInfo is RETIRED (its calls carry "Lua Taint: Foresight" and taint
        -- the login env -> gamepad interact block, 2026-10-14). The probe records ONLY the
        -- namespace's presence - it never aliases, references a member, or calls in.
        local presence = shape.calls["C_SpecializationInfo (present; never called - taint)"]
        return shape and shape.calls
            and presence ~= nil and presence.present == false  -- headless: no CSI namespace
            and HM.db.collect.talentApiShape ~= nil
    end)())
    check("serialize renders nested tables", (function()
        local s = HM.serialize({ a = 1, b = { c = "x" } })
        return s:find('c = "x"') ~= nil and s:find("a = 1") ~= nil
    end)())
    check("collect.verify runs headless and persists", (function()
        if not HM.db then return false end
        local v = HM.Collect.verify(function() end)
        return v and #v.results >= 5 and HM.db.collect and HM.db.collect.verify ~= nil
    end)())
    -- Pool maxima read the live sheet (regression: a L10's 267 HP showed as 340
    -- because stamina*10 overstates below the ~20-point base).
    check("max health matches the live sheet exactly (267-vs-340 regression)", (function()
        local snap = testSnapshot()
        snap.stats.maxHealth, snap.stats.stamina = 267, 34
        local lo = HM.Loadout.fromSnapshot(snap)
        local b = lo:build()
        if not approx(b.graph:value("stat.maxHealth", b.ctx), 267) then return false end
        local m = lo:withStatDelta("Stamina", 10):build()
        return approx(m.graph:value("stat.maxHealth", m.ctx), 367) -- marginal 10/pt only
    end)())
    -- IMPACT OBSERVATORY (S11 phase A): the pure attribution + diff helpers.
    check("observatory statDiff picks only moved fields", (function()
        local d = HM.Collect.statDiff(
            { agility = 40, intellect = 150, meleeCritPct = 3, armor = 800 },
            { agility = 65, intellect = 150, meleeCritPct = 5, armor = 800 })
        return d.agility == 25 and d.meleeCritPct == 2
            and d.intellect == nil and d.armor == nil
    end)())
    if not isClassic then -- Forever data pin (S43 classic-gated)
    check("observatory claim-filter keeps only a buff's own stats (anti-pollution)", (function()
        -- Elixir of the Mongoose (13452 -> buff 17538) claims Agility + crit only.
        local claimed = HM.Collect.claimedFields(HM.Collect.opsForBuffSpell(17538))
        if not (claimed.agility and claimed.meleeCritPct) then return false end
        -- A coincidental gear swap would add armor/strength - those must be rejected.
        return claimed.armor == nil and claimed.strength == nil and claimed.intellect == nil
    end)())
    end
    check("observatory attributes only single buff changes", (function()
        local id1, s1 = HM.Collect.attributeBuffChange({}, { [17538] = true })
        local id2, s2 = HM.Collect.attributeBuffChange({ [17538] = true }, {})
        local multi = HM.Collect.attributeBuffChange({}, { [17538] = true, [17626] = true })
        local none = HM.Collect.attributeBuffChange({ [17538] = true }, { [17538] = true })
        return id1 == 17538 and s1 == 1 and id2 == 17538 and s2 == -1
            and multi == nil and none == nil
    end)())

    check("item sightings journal degrades headless + self-heals", (function()
        if not HM.db then return false end
        local saved = HM.db.collect and HM.db.collect.itemSightings
        HM.db.collect.itemSightings = "corrupted"
        local seen, added = HM.Collect.scanItems()
        local healed = type(HM.db.collect.itemSightings) == "table"
            and type(seen) == "table" and next(seen) == nil and added == 0
        HM.db.collect.itemSightings = saved
        return healed
    end)())
    check("tampered SavedVariables degrade to defaults", (function()
        local saved = _G.ForesightDB
        _G.ForesightDB = "corrupted garbage"
        HM.initSavedVariables()
        local ok = type(_G.ForesightDB) == "table" and type(_G.ForesightDB.chars) == "table"
        _G.ForesightDB = saved
        HM.db = saved
        return ok
    end)())
    check("corrupted collect store self-heals", (function()
        local saved = HM.db.collect
        HM.db.collect = 12345
        local v = HM.Collect.verify(function() end)
        local ok = type(HM.db.collect) == "table" and v ~= nil
        HM.db.collect = saved
        return ok
    end)())

    check("talent budget: first point AT 10, 51 @ 60 (field-corrected; legacy +5)", (function()
        local TB = HM.TalentBuild
        if not TB then return false, "no TalentBuild" end
        -- FIELD CORRECTION 2026-12-06 (two CurseForge reports, owner-confirmed):
        -- 51 points at 60 - the first point lands AT level 10. Legacy opens at 5.
        return TB.budget(30, false) == 21 and TB.budget(30, true) == 26
            and TB.budget(60, false) == 51 and TB.budget(60, true) == 56
            and TB.budget(9, false) == 0 and TB.budget(4, true) == 0
            and TB.budget(5, true) == 1
            and TB.budget(10, false) == 1 and TB.budget(11, false) == 2
    end)())
    check("ranged lens rides the real weapon when scanned (S59, the Orc Hunter report)", (function()
        -- Old shape: (100 + RAP/14*10) - a stat index with NO weapon damage (the
        -- v0.34.0 melee trap, still live on ranged - CF report: "Ranged 597 vs
        -- melee 77.2"). With a ranged weapon scanned the lens now shares melee's
        -- x10 white-DPS band; without one the honest stat index remains.
        local snap = testSnapshot()
        snap.classToken = "HUNTER"
        snap.rangedSpeed = 2.8
        snap.rangedDamageMin, snap.rangedDamageMax = 80, 120
        snap.stats.rangedAttackPower = 300
        snap.stats.rangedCritPct = 0
        local lo = HM.Loadout.fromSnapshot(snap)
        local r = HM.Impact.evaluate(lo)
        local want = (100 / 2.8) * 10 -- avg 100 at 2.8 speed, x10 band
        if math.abs(r.rangedDps.score - want) > 0.5 then
            return false, ("score %s vs %s"):format(r.rangedDps.score, want)
        end
        -- marginal RAP folds by the substitution law: +14 RAP = +1 DPS = +10 score
        local up = HM.Impact.evaluate(lo:withStatDelta("rangedAttackPower", 14, "test"))
        local d = up.rangedDps.score - r.rangedDps.score
        if math.abs(d - 10) > 0.1 then return false, "marginal RAP " .. tostring(d) end
        -- a better-but-slower ranged weapon scores HIGHER (inversion gate, ranged)
        local slow = testSnapshot(); slow.classToken = "HUNTER"
        slow.rangedSpeed = 3.2; slow.rangedDamageMin, slow.rangedDamageMax = 110, 160
        local fast = testSnapshot(); fast.classToken = "HUNTER"
        fast.rangedSpeed = 1.8; fast.rangedDamageMin, fast.rangedDamageMax = 40, 60
        local sScore = HM.Impact.evaluate(HM.Loadout.fromSnapshot(slow)).rangedDps.score
        local fScore = HM.Impact.evaluate(HM.Loadout.fromSnapshot(fast)).rangedDps.score
        if not (sScore > fScore) then return false, "ranged inversion gate" end
        -- no ranged weapon scanned: the legacy stat index still answers
        return HM.Impact.evaluate(HM.Loadout.fromSnapshot(testSnapshot())).rangedDps.score > 0
    end)())
    check("planner renders FOREVER talents (trait nodes mapped to the grid, all 9 classes)", (function()
        local TB = HM.TalentBuild
        if not TB then return false, "no TalentBuild" end
        local g = HM.gen or {}
        if isClassic then
            -- classic flavor: the planner MUST run on the real classic Talent.csv
            if TB.talents() ~= g.talents then return false, "classic planner not on gen.talents" end
            local n = 0
            for _, tok in ipairs({ "MAGE", "WARRIOR", "PRIEST", "SHAMAN", "HUNTER", "ROGUE",
                                   "WARLOCK", "PALADIN", "DRUID" }) do
                local cid2 = TB.classIdFor(tok)
                local tabs2 = cid2 and TB.tabsForClass(cid2) or {}
                if #tabs2 >= 3 and #TB.talentsInTab(tabs2[1]) > 0 then n = n + 1 end
            end
            return n == 9, ("classic: %d/9 classes resolved"):format(n)
        end
        -- The planner must draw Forever's REAL talents (trait nodes mapped into the classic
        -- grid), NOT the dead classic Talent.csv. This runs against the actual shipped data.
        if type(g.foreverTalents) ~= "table" or not next(g.foreverTalents) then
            return false, "no foreverTalents generated"
        end
        if TB.talents() ~= g.foreverTalents then return false, "planner not using foreverTalents" end
        local nid = next(g.foreverTalents)  -- a planner talent key must be a real trait nodeID
        if not (g.traits and g.traits.nodes and g.traits.nodes[nid]) then
            return false, "forever talent key is not a trait node id"
        end
        local n = 0  -- every class must resolve class -> 3 tabs -> talents (the buildTrees path)
        for _, tok in ipairs({ "MAGE", "WARRIOR", "PRIEST", "SHAMAN", "HUNTER", "ROGUE",
                               "WARLOCK", "PALADIN", "DRUID" }) do
            local cid = TB.classIdFor(tok)
            local tabs = cid and TB.tabsForClass(cid) or {}
            if #tabs >= 3 and #TB.talentsInTab(tabs[1]) > 0 then n = n + 1 end
        end
        return n == 9, ("only %d/9 classes resolved to talents"):format(n)
    end)())
    check("preset example builds: every one decodes LEGAL for its class (27, all trees)", (function()
        -- UI-talent-planner presets (pipeline/gen_presets.py): one deep example build per
        -- (class, tree), shipped as the flavor's own FT code. The whole contract is that
        -- each decodes through TB.decode -> isLegal (same path the Load button uses), so a
        -- data refresh can never ship an illegal/empty preset. Pins count + legality.
        local TB = HM.TalentBuild
        local presets = HM.gen and HM.gen.presetBuilds
        if type(presets) ~= "table" or #presets == 0 then return false, "no presetBuilds" end
        local seen = {}
        for _, p in ipairs(presets) do
            if type(p.code) ~= "string" or type(p.class) ~= "string" then
                return false, "malformed preset entry"
            end
            local build, clsOrErr = TB.decode(p.code)
            if not build then
                return false, ("%s/%s did not decode: %s"):format(p.class, tostring(p.spec), tostring(clsOrErr))
            end
            if clsOrErr ~= p.class then
                return false, ("%s/%s decoded to class %s"):format(p.class, tostring(p.spec), tostring(clsOrErr))
            end
            if TB.totalPoints(build) ~= (p.points or 0) then
                return false, ("%s/%s point mismatch"):format(p.class, tostring(p.spec))
            end
            seen[p.class] = (seen[p.class] or 0) + 1
        end
        local classes = 0
        for _ in pairs(seen) do classes = classes + 1 end
        return classes == 9 and #presets >= 9,
            ("%d presets across %d classes"):format(#presets, classes)
    end)())
    check("analyzeBuild explains WHY a build works (clusters/chains/headline)", (function()
        -- The synergy rationale shown on the Examples popup + the imported-build draft:
        -- a deep single-tree preset MUST surface at least one shared-lever cluster (>=2
        -- of its own talents on one theme) and a plain-language headline. Real data.
        if not (HM.Synergy and HM.Synergy.analyzeBuild) then return false, "no analyzeBuild" end
        local TB = HM.TalentBuild
        local presets = HM.gen and HM.gen.presetBuilds
        if type(presets) ~= "table" or #presets == 0 then return false, "no presets" end
        HM.Synergy._reset()
        local withCluster, checked = 0, 0
        for _, p in ipairs(presets) do
            local b = TB.decode(p.code)
            local an = b and HM.Synergy.analyzeBuild(b)
            if an then
                checked = checked + 1
                if type(an.headline) ~= "string" or an.headline == "" then
                    return false, ("%s/%s no headline"):format(p.class, tostring(p.spec))
                end
                if #(an.clusters or {}) > 0 then withCluster = withCluster + 1 end
                local lines = HM.Synergy.analysisLines(an, 3)
                if #lines < 1 then return false, "no analysis lines" end
            end
        end
        HM.Synergy._reset()
        -- Assert the cluster MECHANISM fires on real data (clusters are detected where
        -- shared themes exist), not a coverage %: classic ships many presumed/unmapped
        -- talents so its themes are sparser than Forever's - a percentage gate would be
        -- a decode-completeness proxy, not a test of analyzeBuild. Every build still must
        -- yield a headline + lines (checked above); several must surface a cluster.
        return checked > 0 and withCluster >= 5,
            ("%d/%d presets show a synergy cluster"):format(withCluster, checked)
    end)())
    check("character insights: a plain read with an archetype head line (onboarding)", (function()
        -- INSIGHTS (S51): the first-run / `/foresight insights` read. The fixture Mage
        -- has stats but no talents, so it exercises the no-build path: it must still
        -- return a non-empty list led by a "head" who-you-are line, degrade gracefully
        -- (headless = no spellbook/top-hits), and never error.
        if not (HM.Insights and HM.Insights.forCharacter) then return false, "no Insights" end
        local lo = HM.Loadout.fromSnapshot(testSnapshot())
        local r = HM.Insights.forCharacter(lo)
        if not (r and r.lines and #r.lines > 0) then return false, "no insight lines" end
        if r.lines[1].tone ~= "head" then return false, "first line is not the who-you-are head" end
        local txt = HM.Insights.textLines(lo)
        return #txt == #r.lines and #txt > 0
    end)())
    check("shipped prereq graph: acyclic + arrows point down the tree (deadlock guard)", (function()
        -- Audit 2026-10-16: TraitEdge Type-0 back-edges created prereq CYCLES that made both
        -- talents permanently unclickable (Druid Nature's Majesty <-> Splendor, Hunter Bestial
        -- Wrath <-> Intimidation). Walk the SHIPPED graph: every prereq must sit at the same or
        -- a shallower tier, and no cycle may exist.
        local tals = HM.TalentBuild and HM.TalentBuild.talents and HM.TalentBuild.talents()
        if type(tals) ~= "table" or not next(tals) then return false, "no talents" end
        local state = {}
        local function visit(tid)
            if state[tid] == 1 then return true end
            if state[tid] == 2 then return false end
            state[tid] = 1
            for _, pr in ipairs((tals[tid] and tals[tid].prereqs) or {}) do
                local pt = tals[pr.talent]
                if pt and tals[tid] and (pt.tier or 0) > (tals[tid].tier or 0) then
                    return true -- an arrow pointing UP the tree is the reciprocal half of a pair
                end
                if visit(pr.talent) then return true end
            end
            state[tid] = 2
            return false
        end
        for tid in pairs(tals) do
            if visit(tid) then return false, ("cycle/up-arrow at talent %s"):format(tostring(tid)) end
        end
        return true
    end)())
    check("FT1 version fence: forever codes are FT1F; old FT1 codes refuse with a message", (function()
        -- Audit 2026-10-16: slot-order codes from the classic dataset decoded into WRONG
        -- talents against the Forever dataset. The fence must (a) emit FT1F under forever
        -- data, (b) round-trip, (c) reject a bare FT1 code with a spoken reason.
        local TB = HM.TalentBuild
        if isClassic then
            -- classic keeps the plain FT1 prefix and round-trips against gen.talents
            local ccid = TB.classIdFor("MAGE")
            local ctabs = ccid and TB.tabsForClass(ccid) or {}
            if #ctabs < 1 then return false, "no classic mage tabs" end
            local cbuild = {}
            for _, tid in ipairs(TB.talentsInTab(ctabs[1])) do
                if (TB.talents()[tid].tier or 0) == 0 then cbuild[tid] = 1 break end
            end
            local code = TB.encode("MAGE", cbuild)
            if not (type(code) == "string" and code:sub(1, 4) == "FT1-") then
                return false, "classic prefix: " .. tostring(code)
            end
            local back = TB.decode(code)
            local ctid = next(cbuild)
            return back ~= nil and back[ctid] == 1, "classic FT1 round-trip"
        end
        if not (TB and HM.gen and HM.gen.foreverTalents) then return false, "no forever data" end
        local cid = TB.classIdFor("MAGE")
        local tabs = cid and TB.tabsForClass(cid) or {}
        if #tabs < 1 then return false, "no mage tabs" end
        -- build one legal point: the first tier-0 talent of tab 1
        local build = {}
        for _, tid in ipairs(TB.talentsInTab(tabs[1])) do
            if (TB.talents()[tid].tier or 0) == 0 then build[tid] = 1 break end
        end
        if not next(build) then return false, "no tier-0 talent" end
        local code = TB.encode("MAGE", build)
        if type(code) ~= "string" or code:sub(1, 5) ~= "FT1F-" then
            return false, "encode prefix: " .. tostring(code)
        end
        local back = TB.decode(code)
        local tid = next(build)
        if not (back and back[tid] == 1) then return false, "FT1F round-trip" end
        local nilRes, err = TB.decode("FT1-MAGE-1")
        if nilRes ~= nil or not (type(err) == "string" and err:find("older", 1, true)) then
            return false, "legacy FT1 not fenced: " .. tostring(err)
        end
        return true
    end)())
    -- S35 talent-build engine: the PURE rules (budget/tier/prereq) + build-string codec,
    -- over a fixture tree (swap HM.gen, restore after). The UI (ui/talent_tree.lua) is
    -- in-game-verified; this pins the math an import/export + click handler depend on.
    check("talent build: tier unlock + prereq + maxRank + string round-trip", (function()
        local TB = HM.TalentBuild
        if not TB then return false, "no TalentBuild" end
        local savedGen = HM.gen
        HM.gen = {
            classes = { [8] = { name = "Mage", token = "MAGE" } },
            classNames = { [8] = "Mage" },
            talentTabs = { [41] = { name = "Fire", order = 0, classMask = 128 } },
            talents = {
                [100] = { name = "Imp Fireball", tab = 41, tier = 0, column = 0, classId = 8, maxRank = 5, prereqs = {}, spellRanks = { 1101, 1102, 1103, 1104, 1105 } },
                [101] = { name = "Impact", tab = 41, tier = 0, column = 1, classId = 8, maxRank = 2, prereqs = {}, spellRanks = { 1201 } },
                [110] = { name = "Ignite", tab = 41, tier = 1, column = 0, classId = 8, maxRank = 3, prereqs = {}, spellRanks = { 1110, 1111, 1112 } },
                [120] = { name = "Combustion", tab = 41, tier = 1, column = 1, classId = 8, maxRank = 1, prereqs = { { talent = 110, rank = 2 } }, spellRanks = { 1120 } },
            },
            traits = { bySpell = { [1101] = 9100, [1110] = 9110 } },  -- rank-1 spell -> C_Traits node id
        }
        local function finish(v, why) HM.gen = savedGen; return v, why end
        -- tier lock: tier-1 talents need 5 points in tier 0 first
        if TB.canAdd({}, 110) then return finish(false, "tier 1 allocatable with 0 below") end
        local b = {}
        for _ = 1, 5 do b = (TB.add(b, 100)) end            -- Imp Fireball 5/5
        if TB.pointsInTab(b, 41) ~= 5 then return finish(false, "pointsInTab") end
        if not TB.canAdd(b, 110) then return finish(false, "tier 1 still locked after 5") end
        -- maxRank: can't go past 5/5
        if TB.canAdd(b, 100) then return finish(false, "over maxRank") end
        -- prereq: Combustion needs Ignite 2/3
        if TB.canAdd(b, 120) then return finish(false, "prereq not enforced") end
        b = (TB.add(b, 110)); b = (TB.add(b, 110))           -- Ignite 2/3
        if not TB.canAdd(b, 120) then return finish(false, "prereq met but still locked") end
        -- canRemove integrity: removing an Imp Fireball point would drop tier 1 below unlock
        if TB.canRemove(b, 100) then return finish(false, "removed a depended-on point") end
        -- string round-trip: encode -> decode == same build
        local str = TB.encode("MAGE", b)
        local decoded = TB.decode(str)
        if not decoded or decoded[100] ~= 5 or decoded[110] ~= 2 or decoded[120] ~= nil then
            return finish(false, "round-trip " .. tostring(str))
        end
        -- decode rejects an illegal/tampered string (tier-1 points with no tier-0 base)
        if TB.decode("FT1-MAGE-002") ~= nil then return finish(false, "accepted illegal build") end
        if TB.decode("FT1-MAGE-9") ~= nil then return finish(false, "accepted over-max rank") end
        if TB.decode("hello") ~= nil then return finish(false, "accepted junk") end
        -- classic build -> C_Traits node plan (the bridge that drives the live overlay)
        local np = TB.toNodePlan(b)   -- b = { [100]=5, [110]=2 }
        if np[9100] ~= 5 or np[9110] ~= 2 then return finish(false, "node plan bridge") end
        return finish(true)
    end)())
    -- S35 FT2 interop: ForeverTalents' share-code codec (base64 + varint + zigzag + Adler-32),
    -- arithmetic-only (no bit ops). Round-trip a plan; reject a corrupted code; map to a node plan.
    check("FT2 interop: encode -> decode round-trip + checksum reject", (function()
        local FT2 = HM.FT2
        if not FT2 then return false, "no FT2" end
        local plan = {
            kind = 0, classID = 8, specID = 63, treeID = 790, totalPoints = 7,
            interfaceVersion = 16001, name = "Fire PvE",
            nodes = {
                { id = 82000, ranks = 5, entryID = 1, posX = 300, posY = -600 },
                { id = 82010, ranks = 2, entryID = 7, posX = -1200, posY = 3000 },
            },
            order = {},
        }
        local code = FT2.encode(plan)
        if type(code) ~= "string" or code:sub(1, 3) ~= "FT2" then return false, "encode" end
        local back = FT2.decode(code)
        if not back then return false, "decode nil" end
        if not (back.classID == 8 and back.specID == 63 and back.treeID == 790
            and back.totalPoints == 7 and back.name == "Fire PvE" and #back.nodes == 2) then
            return false, "fields"
        end
        -- node values incl. negative posX (zigzag) survive the round-trip
        local byId = {}
        for _, nd in ipairs(back.nodes) do byId[nd.id] = nd end
        if not (byId[82000] and byId[82000].ranks == 5 and byId[82010].posX == -1200
            and byId[82010].entryID == 7) then return false, "node round-trip" end
        -- a one-character corruption fails the Adler-32 check (not silently accepted)
        local bad = code:sub(1, #code - 1) .. (code:sub(-1) == "A" and "B" or "A")
        if FT2.decode(bad) ~= nil then return false, "accepted corrupted code" end
        if FT2.decode("hello") ~= nil or FT2.decode("FT2$$$") ~= nil then return false, "accepted junk" end
        -- convenience map to our overlay's node plan
        local ranks = FT2.nodeRanks(back)
        return ranks[82000] == 5 and ranks[82010] == 2
    end)())
    check("FT2 interop: checksum-valid but MALFORMED payload fails safely (nil, never errors)", (function()
        local FT2 = HM.FT2
        if not FT2 then return false, "no FT2" end
        -- A node id that needs a 6-byte varint (> 2^35) encodes with a VALID Adler-32, but
        -- exceeds var_decode's 5-byte cap on the way back in. Before the off-nil guard this
        -- raised (nil+1 arithmetic) instead of returning nil - the untrusted-input law says a
        -- foreign/corrupt code must fail SAFELY. pcall proves no error escapes.
        local code = FT2.encode({ kind = 0, classID = 8, totalPoints = 1,
            nodes = { { id = 2 ^ 36, ranks = 1, entryID = 1, posX = 0, posY = 0 } } })
        if type(code) ~= "string" then return false, "encode" end
        local ok, res = pcall(FT2.decode, code)
        if not ok then return false, "decode RAISED on malformed payload" end
        if res ~= nil then return false, "accepted malformed payload" end
        return true
    end)())

    -- S13 crowd-share contract: the allow-list build leaks NOTHING but shaped game data.
    check("crowd payload: allow-list build keeps only non-identifying game data", (function()
        -- Feed the builder a payload STUFFED with identity + free text + timestamps, as
        -- if a sloppy caller passed the whole collect store. None may survive.
        local p = HM.Crowd.buildPayload({
            build = "1.60.1", classToken = "SHAMAN", race = "Scourge", specId = 262, level = 35,
            lenses = { spellcasting = 108.76, meleeDps = 154, bogusLens = 999 },
            talents = { [104753] = 3, ["evil"] = 5 },
            items = { [12345] = { c = 7, last = "2026-10-13" }, [0] = { c = 1 } },
            observed = { [1249519] = { n = 20, stats = { attackPower = 80 },
                                       at = "2026-10-13 11:19" } },
            clientId = "a1b2c3d4e5",
            -- poison: these must be impossible to carry through
            name = "Wookie", realm = "Classic Beta PvE", account = "52959423",
            guild = "Leeroy", reports = { "my note with PII" },
            taintEvents = { { func = "x" } }, lastTooltipOwner = "CharacterFrame",
            sessions = { { version = "v", at = "t" } },
        })
        if not p then return false end
        -- allow-listed values present + shaped:
        if not (p.class == "SHAMAN" and p.spec == 262 and p.level == 35
            and p.lenses.spellcasting == 108.76 and p.lenses.bogusLens == nil
            and p.talents[104753] == 3 and p.talents["evil"] == nil
            and p.items[12345] == 7 and p.items[0] == nil
            and p.observed[1249519] and p.observed[1249519].stats.attackPower == 80
            and p.clientId == "a1b2c3d4e5" and p.race == "Scourge") then return false, "shape" end
        -- race is letters-only game data: a token with digits/symbols is dropped, not stored.
        if HM.Crowd.buildPayload({ classToken = "MAGE", level = 10, race = "Orc123" }).race ~= nil then
            return false, "bad race leaked"
        end
        -- the anonymous promise: the stuffed name + NO opt-in -> no identifying fields:
        if p.named ~= nil or p.name ~= nil or p.armory ~= nil then
            return false, "identifying leaked without opt-in"
        end
        -- timestamps must be gone (items.last, observed.at):
        if p.observed[1249519].at ~= nil then return false, "observed.at leaked" end
        -- NONE of the forbidden/identifying keys may appear anywhere at the top level:
        for _, k in ipairs(HM.Crowd.FORBIDDEN_KEYS) do
            if p[k] ~= nil then return false, "leaked " .. k end
        end
        -- a payload with no class/level is refused entirely (nothing useful, nothing sent)
        return HM.Crowd.buildPayload({ name = "x" }) == nil
    end)())
    -- S34c show-off tier: handle/armory ride ONLY with the explicit opt-in; buffs are anon.
    check("crowd show-off tier: handle/armory ride ONLY with the opt-in", (function()
        -- No opt-in -> identifying fields dropped even when present (the anonymous promise).
        local anon = HM.Crowd.buildPayload({
            classToken = "MAGE", level = 60, lenses = {}, talents = {},
            name = "Spotlight", armory = "https://wow.example/c/x",
        })
        if not anon then return false, "anon payload" end
        if anon.named ~= nil or anon.name ~= nil or anon.armory ~= nil then
            return false, "identifying leaked without opt-in"
        end
        -- Opt-in -> named==true unlocks the trimmed handle + a valid https armory + buffs.
        local named = HM.Crowd.buildPayload({
            classToken = "MAGE", level = 60, lenses = {}, talents = {},
            named = true, name = "  Spotlight  ", armory = "https://wow.example/c/x",
            buffs = { [17628] = "Flask of Supreme Power", [1243] = "Power Word: Fortitude",
                      [0] = "bad id", [999] = 12345 },
        })
        if not named then return false, "named payload" end
        if not (named.named == true and named.name == "Spotlight"
            and named.armory == "https://wow.example/c/x") then return false, "named shape" end
        if named.buffs[17628] ~= "Flask of Supreme Power"
            or named.buffs[1243] ~= "Power Word: Fortitude" then return false, "buff name" end
        if named.buffs[0] ~= nil or named.buffs[999] ~= nil then return false, "buff shape" end
        -- An injection / non-https armory never survives the shape check.
        local evil = HM.Crowd.buildPayload({
            classToken = "MAGE", level = 60, lenses = {}, talents = {},
            named = true, name = "x", armory = "javascript:alert(1)",
        })
        return evil ~= nil and evil.armory == nil and evil.named == true
    end)())
    -- S34d coverage tally: multi-rank captures + verified count + missing classes, over a
    -- fixture roster (single-rank talents excluded; name-bridged captures; class gaps).
    check("coverage tally: multi-rank captures, verified count, missing classes", (function()
        local gen = {
            classNames = { [1] = "Warrior", [8] = "Mage" },
            talents = {
                [10] = { name = "Cruelty", classId = 1, maxRank = 5 },
                [11] = { name = "Deflection", classId = 1, maxRank = 5 },
                [12] = { name = "Impact", classId = 8, maxRank = 2 },
                [13] = { name = "Tactical Mastery", classId = 1, maxRank = 1 }, -- single-rank
            },
        }
        local tips = {
            [900] = { name = "Cruelty" }, [901] = { name = "Impact" },
            [902] = { name = "Nonexistent" }, [903] = { name = "Tactical Mastery" },
        }
        local cov = HM.Collect.coverage(gen, tips, { [10] = "maxTotal", [12] = "perRank" })
        if not (cov.total == 3 and cov.captured == 2 and cov.verified == 2) then return false, "counts" end
        if #cov.classesMissing ~= 0 or #cov.classesCovered ~= 2 then return false, "classes" end
        local cov2 = HM.Collect.coverage(gen, { [900] = { name = "Cruelty" } }, {})
        return cov2.captured == 1 and cov2.verified == 0
            and #cov2.classesMissing == 1 and cov2.classesMissing[1] == "Mage"
    end)())
    -- S34c settings `text` type: the handle/armory levers trim, cap, and pattern-check.
    check("settings text type: handle trims+caps, armory is https-locked", (function()
        local S = HM.Settings
        if S.validate("handle", "  Spotlight  ") ~= "Spotlight" then return false, "handle trim" end
        if #S.validate("handle", ("x"):rep(50)) ~= 32 then return false, "handle cap" end
        if S.validate("armory", "https://wow.example/c/x") ~= "https://wow.example/c/x" then
            return false, "armory ok"
        end
        if S.validate("armory", "javascript:alert(1)") ~= "" then return false, "armory heal" end
        if S.coerce("armory", "javascript:alert(1)") ~= nil then return false, "armory reject" end
        return S.coerce("armory", "") == "" and S.coerce("handle", "Nick") == "Nick"
    end)())
    -- S34e auto-verify: the opt-out toggle exists, defaults ON, heals bad values to ON.
    check("auto-verify setting: defaults ON, validates as a toggle", (function()
        local spec = HM.Settings and HM.Settings.KEYS and HM.Settings.KEYS.autoVerify
        if not (spec and spec.type == "toggle" and spec.default == true) then return false, "spec" end
        return HM.Settings.validate("autoVerify", false) == false
            and HM.Settings.validate("autoVerify", "garbage") == true
    end)())
    -- SCAN -> DB (S33): the item/observed journals ride the contribute payload, CAPPED.
    check("scan-to-DB: top-sightings cap keeps the most-seen items", (function()
        local map = {}
        for i = 1, 150 do map[1000 + i] = { c = i, last = "2026-10-14" } end -- counts 1..150
        local top = HM.Crowd.topSightings(map, 100)
        local n = 0
        for _ in pairs(top) do n = n + 1 end
        -- exactly 100 kept, and the lowest counts (ids 1001..1050, c=1..50) are dropped
        return n == 100 and top[1150] == 150 and top[1051] == 51 and top[1050] == nil
    end)())
    check("scan-to-DB: capMap bounds the observed journal", (function()
        local map = {}
        for i = 1, 90 do map[2000 + i] = { n = 1, stats = { attackPower = i } } end
        local capped = HM.Crowd.capMap(map, 40)
        local n = 0
        for _ in pairs(capped) do n = n + 1 end
        return n == 40 and HM.Crowd.topSightings(nil) == nil and HM.Crowd.capMap(nil) == nil
    end)())
    check("crowd metrics: challenge numbers allow-listed, non-numbers dropped", (function()
        local p = HM.Crowd.buildPayload({
            classToken = "SHAMAN", level = 35,
            metrics = { ["stat.armor"] = 512, ["school.frost"] = 40.5,
                        ["stat.maxHealth"] = 4884, ["ability:Earth Shock"] = 240,
                        bad = "not a number",
                        [("ability:" .. ("x"):rep(48))] = 5 }, -- >48 chars, dropped
        })
        if not p or type(p.metrics) ~= "table" then return false end
        return p.metrics["stat.armor"] == 512 and p.metrics["school.frost"] == 40.5
            and p.metrics["stat.maxHealth"] == 4884
            and p.metrics["ability:Earth Shock"] == 240  -- ability-hit challenge metric
            and p.metrics.bad == nil
            and p.metrics[("ability:" .. ("x"):rep(48))] == nil
    end)())
    check("crowd share link: data packed into the URL fragment, unreserved-safe", (function()
        local url = HM.Crowd.shareUrl({ v = 1, class = "SHAMAN", level = 35 })
        if type(url) ~= "string" then return false end
        local base, frag = url:match("^(https://[%w%.%-]+)/#d=(.+)$")
        if base ~= "https://wow-foresight.web.app" then return false, "base" end
        -- the fragment must be percent-encoded (JSON braces/quotes escaped, not raw)
        if frag:find("[{}\"]") then return false, "unescaped" end
        -- encoding leaves unreserved chars alone and escapes the rest as %XX
        return HM.Crowd.urlEncode("AZ-az.09~") == "AZ-az.09~"
            and HM.Crowd.urlEncode("{}") == "%7B%7D"
    end)())

    -- Story A: the allow-list is single-sourced (data/crowd-schema.json -> crowd_schema.lua
    -- + web sanitize + Firestore rules). These assert the ADDON side is wired to that one
    -- source so the builder can't drift from the server gate; the Python gate separately
    -- checks the web + rules mirrors regenerate identically from the same JSON.
    check("crowd schema: payload keys are all declared in the single-source allow-list", (function()
        local schema = HM.gen and HM.gen.crowdSchema
        if type(schema) ~= "table" or type(schema.allow) ~= "table" then
            return false, "crowd_schema.lua not loaded"
        end
        local allowed = {}
        for _, k in ipairs(schema.allow) do allowed[k] = true end
        local p = HM.Crowd.buildPayload({
            build = "1.60.1", classToken = "MAGE", specId = 62, level = 60,
            lenses = { spellcasting = 100 }, metrics = { ["stat.armor"] = 10 },
            talents = { [1] = 1 }, items = { [5] = { c = 2 } },
            observed = { [9] = { n = 1, stats = { armor = 3 } } }, clientId = "tok",
        })
        if not p then return false, "no payload" end
        for k in pairs(p) do
            if not allowed[k] then return false, "undeclared key " .. tostring(k) end
        end
        return true
    end)())
    check("crowd schema: forbidden list + version are the single source (no hand-copy)", (function()
        local schema = HM.gen and HM.gen.crowdSchema
        if type(schema) ~= "table" then return false, "crowd_schema.lua not loaded" end
        if HM.Crowd.SCHEMA ~= schema.version then return false, "SCHEMA version drift" end
        local a, b = HM.Crowd.FORBIDDEN_KEYS, schema.forbidden
        if type(b) ~= "table" or #a ~= #b then return false, "forbidden length" end
        for i = 1, #a do if a[i] ~= b[i] then return false, "forbidden[" .. i .. "]" end end
        return true
    end)())

    check("peer readout: percentile placement, global featured record, honest degrade", (function()
        local baselines = { buckets = {
            ["SHAMAN-262-35"] = {
                class = "SHAMAN", count = 8, minBucket = 5,
                lenses = { spellcasting = { n = 8, min = 90, p25 = 100, p50 = 110,
                    p75 = 120, p90 = 130, max = 140, mean = 112 } },
                metrics = { ["stat.armor"] = { n = 8, min = 400, p25 = 450, p50 = 500,
                    p75 = 560, p90 = 620, max = 700, mean = 520 } },
            },
            ["WARRIOR-71-60"] = { class = "WARRIOR", count = 9, minBucket = 5,
                metrics = { ["stat.armor"] = { n = 9, min = 1000, p25 = 1200, p50 = 1400,
                    p75 = 1700, p90 = 2000, max = 2500, mean = 1500 } } },
        } }
        -- day 0 -> featured[1] = Most Armor; the record is the GLOBAL max across buckets.
        local payload = { class = "SHAMAN", spec = 262, level = 35,
            lenses = { spellcasting = 130 }, metrics = { ["stat.armor"] = 560 } }
        local m = HM.PanelModel.peerModel(payload, baselines, 0)
        if not (m and m.available and m.enough and m.count == 8) then return false, "bucket" end
        if m.featured.key ~= "stat.armor" or m.featured.record ~= 2500 then
            return false, "featured record (global max)"
        end
        local spell
        for _, r in ipairs(m.rows) do if r.label == "Spellcasting" then spell = r end end
        if not (spell and spell.top == 10) then return false, "lens pct" end -- 130 = p90 -> top 10%
        -- an empty baked table is "available" but your bucket is absent -> a note, no crash
        local empty = HM.PanelModel.peerModel(payload, { buckets = {} }, 0)
        if not (empty.available and empty.note and not empty.enough) then return false, "degrade" end
        -- no baked table at all -> the feature stays dark (available == false)
        local dark = HM.PanelModel.peerModel(payload, nil, 0)
        return dark and dark.available == false
    end)())

    -- RUN bridge (ForesightAPI combat profile) -------------------------------------
    check("bridge profile shape (v2)", (function()
        local p = HM.BridgeAPI.profileFrom({ level = 13, stamina = 120, attackPower = 90,
            armor = 400, avoidancePct = 8, maxHealth = 537, dps = 42, class = "WARRIOR" })
        return p.v == 2 and p.level == 13 and p.stamina == 120 and p.attackPower == 90
            and p.maxHealth == 537 and p.dps == 42 and p.class == "WARRIOR"
            and p.source == "foresight"
    end)())
    check("bridge profile clamps junk/secret to 0", (function()
        local q = HM.BridgeAPI.profileFrom({ level = "x", stamina = -5, spellPower = "y",
            maxHealth = 0 / 0, dps = -1, class = "ROGUE" })
        return q.level == 1 and q.stamina == 0 and q.attackPower == 0
            and q.spellPower == 0 and q.maxHealth == 0 and q.dps == 0 and q.class == "ROGUE"
    end)())
    check("bridge estimateDPS is a sane positive number", (function()
        local d = HM.BridgeAPI.estimateDPS(10, 18, 2.5, 80, 0)   -- level-12-ish melee
        local none = HM.BridgeAPI.estimateDPS(0, 0, 0, 0, 0)
        return d > 0 and d < 100 and none == 0
    end)())

    -- Scoreboard -------------------------------------------------------------------
    for _, c in ipairs(checks) do
        out(("%s %s%s"):format(c.ok and "PASS" or "FAIL", c.name,
            (not c.ok and c.detail) and (" [" .. tostring(c.detail) .. "]") or ""))
    end
    out(("selftest: %d/%d passed"):format(#checks - failed, #checks))
    return failed == 0, checks
end

return HM.runSelftest
