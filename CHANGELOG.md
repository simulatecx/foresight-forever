# Changelog

## 0.69.0 - 2026-12-06 (the missing 51st point + an honest ranged lens)

Both fixes come straight from CurseForge reports - thank you, Kamikatze3D and
chefryno (S59):

- **The planner's missing talent point.** Two independent reports were right:
  the first point lands AT level 10 and one follows per level - 51 points at
  60, not 50. The budget rule was off by one (`level-9` now; the legacy-talent
  variant keeps its +5 at `level-4`). Future-level plans, the planner header,
  and preset legality all follow.
- **Ranged DPS is no longer a different animal from melee.** The Orc Hunter
  report ("Ranged 597 vs melee 77.2") exposed that the ranged lens was still a
  RAP-only stat index with no weapon damage - the exact shape the v0.34.0 melee
  fix removed. With a ranged weapon equipped, Ranged DPS now rides your REAL
  scanned weapon (score/10 ~ your actual ranged white DPS, the same band as
  melee), marginal RAP folds by the 14-AP substitution law, and a
  better-but-slower bow finally scores higher (the inversion gate, ranged
  edition). Without a ranged weapon the honest stat index remains.
- Coming next (also from the comments): full in-UI configurability so nothing
  needs a slash command.
- Ship gate: Forever 332/332, Classic 286/286.

*Features:* UI-talent-planner, GRAPH-dimensions

## 0.68.0 - 2026-11-12 (bag arrows + the worth-wearing nudge)

The at-a-glance layer (S58; the arrow recipe from the Polestar deep read -
`docs/POLESTAR-ANALYSIS.md`):

- **Bag upgrade arrows.** Items in your bags that upgrade your current goal get a
  small arrow on the slot - judged by the SAME net-swap verdict as the tooltip, so
  the two can never disagree, and spec-aware for free: a Protection build marks
  tank upgrades. Items above your level never arrow (the wearable-now law); a bag
  search dims the arrow with the item. Toggle: `bagArrows`.
- **The worth-wearing nudge (advice only).** When a NEW item that beats your
  equipped gear reaches your bags, one chat line says so - once per item, never
  for things you already held at login. Foresight never equips anything for you.
  Toggle: `wearNudge`.
- **Too-high items stay honest.** The tooltip keeps the full impact verdict -
  judged for your build as it is now - plus "Too high for you yet - wearable at
  level N", so a +4% never reads as equip-now advice.
- Weight bands, on record: no authored per-level weight tables - the live model
  re-weighs continuously with your level; these three surfaces are the band
  outcome (level-aware verdicts) without the static data.
- **"Restores X per 5 sec" now counts (the Subterranean Cape field catch).**
  Health-per-5 and mana-per-5 equip effects were journaled as unknown keys and
  silently missing from verdicts - a +5 hp5 cape judged as if the regen didn't
  exist (while Polestar's leveling weight band called it +77%). They now map,
  display in the stat list, and fold into the model at the 2-second regen tick
  (x2/5, classic-presumed): hp5 feeds Survivability (+60 index per 5 hp5), mp5
  feeds Mana sustain (+48/min per 4 mp5). The cape's honest answer: still a
  small Tankability loss (armor + stamina), now a clear Survivability GAIN -
  both rows shown, you pick the lens.
- **Every school now counts on LIVE items (the journal promotion wave).** The
  owner's unknown-keys journal revealed Forever emits per-school item damage as
  `_DAMAGE_DONE_` keys (frost/shadow/fire/arcane/holy, 98-303 sightings each) -
  a shape our school pattern missed, so school items were silently dropped on
  the live client. All six schools now map and reach their spells
  (selftest-pinned per school). Promoted from the same journal: **+Defense**
  (1,388 sightings - folds into dodge+parry avoidance and Survivability,
  classic-presumed), **+Crit%** (folds through the existing crit node), and
  honest display for +Hit%, Spell Penetration, Block Value/Chance, conditional
  AP ("vs Beasts" - shown with its condition, never folded unconditionally),
  and weapon/profession skills. Display-only stats are selftest-proven to
  never move a verdict.
- **Tank verdicts explain themselves (the mail-vs-cloth question).** When a
  Tankability verdict is decided by an armor-vs-health tension, the tooltip now
  says why, both sides in effective HP from the same model: "health side +58,
  armor side -25 - the bigger side decides, and armor's per-point value shrinks
  as it stacks". The underlying math was already the real classic curve
  (armor/(armor+400+85xL), at-level attacker - the dimension label wrongly said
  lv60 and is now honest); at leveling armor totals stamina genuinely out-values
  armor per point, which is why a +4 Stamina cloth piece can honestly beat a
  mail piece for raw effective HP.
- Ship gate: Forever 331/331, Classic 285/285.

*Features:* DATA-items, CORE-options

## 0.67.0 - 2026-11-12 (guidance follows your talents + the quest best pick)

The Prot-warrior report, fixed at the root (S57; presentation grammar learned from
the Polestar leveling suite - design record `docs/POLESTAR-ANALYSIS.md`; our model,
their framing):

- **Respec to Protection and Foresight now coaches Protection.** A new warrior
  engine - "The Shield Wall Engine" (Shield Block/Sunder enablers, Revenge +
  Defiance, Shield Slam/Last Stand payoffs, the avoidance->Revenge relationship
  stated honestly) - leads the Matrix for Protection-dominant builds instead of
  falling back to Arms with a footnote.
- **The auto gearing goal is spec-aware.** A build whose dominant tree is a tank
  tree (warrior/paladin Protection) judges gear, next points, and stat rankings by
  Tankability instead of whichever output number is loudest; the Matrix radar marks
  the lens the verdicts actually use. Feral stays unmapped on purpose (dual-role).
- **Tooltips say WHOSE verdict it is.** The Foresight header now reads
  "(p) for your Protection (0/5/41)" from your live spec profile - a respec
  re-brands every tooltip on the next hover.
- **Quest-reward Best pick.** Hover a quest reward choice and Foresight judges ALL
  the offered choices with the same net-swap verdict: "Best pick of this quest's
  rewards" - or names the better one. Deterministic ties (higher %, lower item id,
  earlier choice); silent when no quest is open.
- Ship gate: Forever 326/326, Classic 280/280.

*Features:* SIM-engine, MODEL-impact-diff, DATA-items

## 0.66.0 - 2026-11-10 (chance caps & the boss frame)

What the stock UI hides about your chances, interpreted (S56; the tables learned
from the SinStats stats addon - design record `docs/SINSTATS-ANALYSIS.md`; our own
implementation, their addon is ARR). Foresight stays the interpreter: these are
insight lines on existing surfaces, not a stats HUD.

- **Chance check in your insights.** `/foresight insights` (and first-run) now tells
  melee builds how often their swings miss vs same-level targets AND vs +3 bosses
  (dual-wield white-swing penalty named), how much +hit caps the frame, when the
  weapon-skill shortfall alone costs extra miss ("it trains by attacking - the
  cheapest hit you own"), and the white-swing crit ceiling once your crit nears it.
  Casters get the spell version (3%/16% miss floors). The healing lens stays
  silent - heals don't miss. Every line carries (p) until verified in-game.
- **The boss frame on crit tooltips.** The Shift-depth "Your crit now" baseline on
  crit talents additionally shows how that crit lands on a +3 boss (level penalty +
  the 1.8 suppression).
- **One home for the chance tables**: new `model/caps.lua` (white miss with the >10
  skill-diff breakpoint, dual-wield bases, spell floors, crit-vs-boss, white crit
  ceiling), pure + fixture-pinned on both flavors. The snapshot now captures +hit,
  spell +hit, equipped weapon skill (presence-detected; druid forms normalize) and
  dual-wield - all through Guards, secret-safe.
- Ship gate: Forever 324/324, Classic 278/278.

*Features:* MODEL-caps, UI-insights

## 0.65.1 - 2026-11-08 (Wago Addons publishing goes live)

- **Foresight now publishes to Wago Addons automatically** alongside CurseForge and
  GitHub Releases: `## X-Wago-ID: nKWwP4KE` in both flavor TOCs (one Wago project,
  multi-flavor - the same shape as the CurseForge project) + the `WAGO_API_TOKEN`
  repo secret. Every `git tag vX.Y.Z` now ships to all three. No addon changes.
- This closes the long-standing S12 "Wago publish" owner item (RUN's setup was the
  proven template).

*Features:* (publishing train only - no addon surface changed)

## 0.65.0 - 2026-11-06 (consolidation: one color helper, one net-swap fold)

Internal simplification - no visible change, less to keep in sync.

- **One home for the gain/loss colors.** Every green-up/red-down number now routes through
  the shared display grammar (`Display.signed` / the one color table). Zero hardcoded
  gain/loss hex codes remain outside `display.lua` - including two stragglers the original
  audit missed (the stale-file warning and the options [ON] badge).
- **One net-swap fold.** The "minus equipped bundle, plus hovered bundle" stat-folding
  loop existed in four places (gear compare, the ability-goal verdict, per-spell impacts,
  the plan-relevance line); it's now a single `Impact.foldStats` with the exclusion rules
  made explicit, pinned by a new selftest (sign round-trip + pseudo-stat exclusions).
- Ship gate: Forever 322/322, Classic 276/276.

*Features:* UI-display-grammar, MODEL-impact

## 0.64.0 - 2026-11-06 (spec hardening: hybrids are hybrids + a Classic Era fix)

A hardening pass on the spec-aware work, aligned with how the community (and other
addons) actually reason about specs.

- **Hybrid builds are named hybrids.** A 20/21 split no longer reads as "a Fury warrior
  by one point" - Foresight now builds the community-standard X/Y/Z triplet and calls a
  near-even split what it is: "Arms/Fury hybrid (20/21/0)". A 31/20 stays named by its
  deep tree, like players name it. Hybrids try BOTH their trees' engines (primary first),
  and the engine card's note names the hybrid honestly.
- **Classic Era fix: spec detection actually works there now.** The classic client's
  talent capture carries no internal ids - just names - so the spec-aware engine
  selection was silently doing nothing on Classic Era. Spec resolution now falls back to
  name matching within your own class's trees.
- **Deterministic ties.** Equal points in two trees now always resolve the same way (tab
  display order) instead of varying by table iteration.
- **The insights read leads with your spec identity** - "Your build - Arms (12/0/0): ..."-
  the way Pawn/DCS key everything off spec.
- Ship gate: Forever 321/321, Classic 275/275 (new: classic no-id capture resolution,
  tie determinism, hybrid naming + hybrid loop pick).

*Features:* UI-matrix-panel, UI-insights, SIM-engine

## 0.63.0 - 2026-11-06 (every class gets investment insights: talents + skills + gear)

A roster-law pass (every class checked against the client's own roster) plus an audit of
what the big advisor addons provide. Three gaps found and closed:

- **Gear check: does what you wear back what you built?** A new insight compares your
  equipped gear's dominant stat against what actually moves your build's primary lens
  (the same marginal numbers the advisor uses). Misaligned gear gets the honest callout -
  "your gear carries mostly Spirit (+40), but Strength is what moves your Melee DPS
  (+0.5%/pt vs +0.0%)" - and aligned gear gets the affirmation. Stamina is deliberately
  neutral (survivability is a valid investment, never judged). Shows in /foresight
  insights and the first-run read.
- **Every class with a stat converter now gets its hidden-synergy line.** Paladin, Hunter,
  and Druid each own exactly one converter (e.g. Champion of the Light: Intellect ->
  spell damage) and were getting nothing because the old threshold wanted 2+ lanes. A
  single-lane converter now reads "Intellect also converts into spell damage for you -
  Intellect gear counts twice."
- **The engine card is spec-aware for six more classes.** The Mage (Frost), Shaman
  (Enhancement), Rogue (Assassination), Paladin (Retribution), Priest (Shadow), and
  Warlock (Affliction) loops are now tagged to their tree (data-located, not guessed),
  so the Matrix leads with the loop matching where YOUR points are - and when you're
  building into a tree we have no curated engine for (a Fire mage), it says so honestly:
  "You're building into Fire - no curated Fire engine yet; showing the Frost loop."
- Ship gate: Forever 318/318, Classic 272/272 (new roster-law insight test: every class
  yields a head line + a converter line where one exists).

*Features:* UI-insights, SYNERGY-engine, SIM-engine, UI-matrix-panel

## 0.62.0 - 2026-11-06 (the engine follows your spec + bleed ticks + crit->bleed)

- **The engine card follows where you spec.** Put points in Arms and the Matrix leads with
  the Bleed & Strike engine; put them in Fury and it leads with Flurry - automatically,
  from where your talent points actually are. (Title-click still cycles to the other.)
- **Bleed ticks are spelled out.** A bleed now shows its per-tick impact and its total,
  e.g. "Rend ~7/3s tick -> ~28 over 12s", so you can see what each tick is doing - not
  just a lump sum.
- **Crit -> bleed is described.** The Arms engine now explains the crit-scaling that makes
  it tick: "Deep Wounds makes each crit add a bleed on top; more crit = more bleed uptime."
  Honest about the gap - Deep Wounds' bleed damage is a talent proc we haven't decoded yet,
  so no fabricated number, but the crit relationship is real and now stated.
- Ship gate: Forever 315/315, Classic 269/269.

*Features:* SIM-engine, MODEL-ability-outcomes, UI-matrix-panel

## 0.61.0 - 2026-11-06 (bleeds like Rend now count + an Arms warrior loop)

Answering an Arms warrior's two good questions: why "Flurry", and where's Rend.

- **Bleeds and poisons now count among your biggest hits.** Damage-over-time abilities -
  Rend, Deep Wounds, poisons - were being left out of the "top outputs / biggest hits"
  ranking because they aren't a single hit. Now they're scored as their total over the
  full duration and shown honestly as, e.g., "Rend ~28 over 12s (bleed)". That's a real
  chunk of a warrior's (or rogue's, or druid's) damage that was invisible before.
- **Warriors get an Arms loop, and it's the default.** The class engine card used to show
  only "The Flurry Engine" - a Fury talent - even for an Arms or still-leveling warrior.
  There's now a default "Bleed & Strike Engine" (keep Rend bleeding + Deep Wounds from
  crits, spend rage on Mortal Strike / Heroic Strike, punish dodges with Overpower). The
  Flurry (Fury) loop is still there - click the Matrix title to cycle to it.
- Ship gate: Forever 314/314, Classic 268/268.

*Features:* MODEL-ability-outcomes, SIM-engine

## 0.60.0 - 2026-11-06 (the FS character button, made reliable + a shared-color cleanup)

- **The Foresight button on the character sheet is reliable now.** On the launch client,
  the FS / Share / Options buttons could fail to appear if the character frame's show
  signal was missed. Foresight now hooks the character-sheet open directly and re-checks
  for a few seconds after login, so the buttons show whenever your character sheet is
  open - with the slash commands and the talent-frame button as independent ways in. A
  diagnostic is journaled so any remaining edge case is easy to pin.
- **Internal cleanup (no visible change).** Started a shared-element pass from a duplication
  audit: the green-up/red-down coloring now goes through one helper (`Display.signed`)
  instead of being hand-written in each spot, so the look stays consistent and there's
  less to keep in sync. The rest of the audit is tracked for in-game-verified follow-ups.
- Ship gate: Forever 313/313, Classic 267/267.

*Features:* UI-stats-panel, UI-display-grammar

## 0.59.0 - 2026-11-06 (understand your character + the armory source + listener dedup)

- **"Understand your character" for new players.** The first time you log in with
  Foresight, it gives you a plain read of your character - your archetype and strongest
  lens, your biggest hits, what your talent build actually stacks (and the capstone it
  pays off into), the hidden cross-tree synergy your class can exploit, and one coaching
  nudge. Anytime after: `/foresight insights`. It reuses the existing engines, stays
  display-only, and shows once (never nags).
- **Top players' builds from the Forever Armory.** The daily top-builds listener gains an
  `armory` source so community top-rated builds can feed the examples (ranked by rating,
  with the synergy analysis attached). It ingests the BUILD, not the player's identity
  (no names republished - the no-PII contract), credits the armory, and still runs through
  the same human-review gate before anything ships. Wired and ready; it activates once the
  armory endpoint + terms are confirmed (`pipeline/data/armory_source.json`).
- **Listener dedup (hardening).** The daily job now carries a content hash of the
  candidate set and only opens a review issue when that set actually changed - no more
  duplicate issue every day while the sources are still seed-only.
- Ship gate: Forever 312/312, Classic 266/266.

*Features:* UI-insights, DATA-top-builds

## 0.58.0 - 2026-11-06 (weapon-config survivability + hidden cross-tree synergies)

Two kinds of synergy you shouldn't have to work out yourself.

- **Weapon swaps now account for the whole configuration change.** Hover a two-hander
  while you're wearing a one-hander and a shield: Foresight now folds in the shield you'd
  drop, so the comparison shows the survivability you lose - not just the weapon's damage.
  It names what comes off ("also unequips your Bulwark - you lose its block and armor")
  and always shows the survivability row for that swap, even when it isn't the biggest
  number. Same for dropping an off-hand weapon when going two-handed.
- **Hidden synergies the meta overlooks.** Foresight now surfaces when a single stat
  scales several output lanes for your class at once - e.g. an Intellect-stacked Shaman
  whose Enhancement converters turn Int into attack power AND spell power AND healing, so
  one stat powers melee, casting, and totems together. Shown on `/foresight synergy`, and
  folded into the "why it works" on every example build. Class-scoped (it only ever lists
  your own class's converters) and data-driven, so it stays correct across patches.
- **Top-rated framing for the builds listener.** The daily top-builds pipeline now ranks
  candidates by the source's rating (top-rated first), per the steer that examples should
  be what the community rates highly - with the hidden-synergy analysis attached to each.
- Ship gate: Forever 311/311, Classic 265/265.

*Features:* UI-item-tooltip, SYNERGY-engine, DATA-top-builds

## 0.57.0 - 2026-11-05 (why builds work + a top-builds listener + button robustness)

Understanding builds, not just showing them - and a pipeline that learns from popular ones.

- **Every build now explains WHY it works.** Hover an example build in the planner's
  Examples list and Foresight shows its synergy rationale: the shared-lever clusters it
  stacks ("3 talents push Fire damage"), the stat-converter chains it feeds, and the
  capstone it pays off into. Powered by a new `Synergy.analyzeBuild` that reads the same
  synergy index the tooltips use - no new data, no network.
- **Daily top-builds listener (dev pipeline, review-gated).** A new
  `pipeline/fetch_top_builds.py` + daily GitHub Action pulls candidate popular builds
  from a public source, decodes them DATA-ONLY (the addon's own `TB.decode` re-validates;
  imported content is never executed), runs each through the SAME synergy analyzer to
  explain why it works, and opens a human-review issue. Nothing auto-ships - approved
  builds are promoted by hand into `curated_builds.json` and merged as example presets at
  the next build, legal-by-construction (the selftest decodes every preset). Sources are
  pluggable; the crowd-aggregate and talentsforever feeds are scaffolded (S46), with a
  local seed so the job runs today. Honors the crowd-data law (k-of-n + human PR).
- **The Forever button is more robust.** The "Foresight Planner" button on the talent
  frame now retries its hook for a few seconds after login, so a load-on-demand or
  renamed talent frame on the launch client can't leave it missing. The slash command and
  the character-sheet buttons remain independent ways in.
- Ship gate: Forever 309/309, Classic 264/264. (Also publishes the untagged RUN-bridge
  API work from 0.55.0/0.56.0 below.)

*Features:* SYNERGY-engine, UI-talent-planner, DATA-top-builds

## 0.56.0 - 2026-11-05 (RUN bridge grows: offense/dps + the growth contract)

The bridge is designed to DEEPEN as Foresight grows. API v1 -> v2:

- `GetCombatProfile()` now includes **`dps`** - a sustained-offense estimate
  from the live weapon + power reads (`BridgeAPI.estimateDPS`: white-swing +
  AP scaling + a spell-power contribution). Rough + presumed for now;
  Foresight's real sim can refine it later WITHOUT changing the contract.
- `profileFrom` takes a named `fields` table (not positional) so new optional
  fields append cleanly. Every field stays optional + additive; RUN reads them
  defensively, so each capability Foresight exposes (offense now; mitigation,
  sustain, burst, schools next) sharpens RUN's odds with no lockstep release.
- `API_VERSION` bumped to 2 so both sides negotiate the shape.
- Still addon-to-addon only - nothing leaves the client. New selftest for
  `estimateDPS`; gate green both flavors. Consumed by RUN v0.9.2
  (`Odds.readiness` now folds in mitigation = armor + avoidance, and uses
  `dps` for offense when present).

## 0.55.0 - 2026-11-05 (the RUN bridge: a read-only character-profile API)

ADDITIVE, addon-to-addon. New `core/bridge_api.lua` publishes `_G.ForesightAPI`
for the sibling living-world addon **RUN** (`_G.RunAdvisor`):

- `ForesightAPI.GetCombatProfile()` returns a light, STABLE character combat
  profile - `{ v, level, stamina, attackPower, spellPower, armor, avoidancePct,
  maxHealth, class, source }` - read straight off the live sheet through
  Guards (missing/secret values land as 0). Read-only, pcall-wrapped, never
  throws at the caller.
- Why: RUN computes "your odds vs this creature" and was falling back to
  "advice degraded" when Forever hides the player's live health (PvP realms /
  restricted contexts). Foresight already knows the character, so it hands RUN
  the survivability + offense it needs - Foresight owns the CHARACTER, RUN owns
  the ODDS (no capability duplication; the two addons stack as addons do).
- Scope guard: **nothing leaves the client, no backend, no T&Cs/privacy
  surface** - this is two addons sharing a table in memory. No existing
  Foresight behaviour changes (new file + 2 `.toc` lines + version trio).
- Tests: `profileFrom` shape + junk/secret-clamp selftests; gate 262/262 both
  flavors. Consumed by RUN v0.9.0 (`core/bridge.lua` -> `model/odds.lua`
  `Odds.readiness`), which validates the profile as untrusted sibling input.

## 0.54.0 - 2026-11-04 (LAUNCH DAY client sync; tag pending the owner's in-game verify)

LAUNCH-DAY CLIENT SYNC. Forever went live and the `wowf` client landed on build
1.60.1.70790 - the shipped data matches it exactly. (This supersedes the launch-eve
70707 refresh and the pre-diffed 70753 staging build; 70790 is the real launch state.)

- **70790 data refreshed - the launch balance pass.** Highlights players feel:
  - Paladin tree rework: new Turn Evil / Divine Strength / Boundless Light; One-Handed
    Weapon Spec + Instrument of Law removed; **Champion of the Light became an
    Intellect -> Spell Damage CONVERTER** (a 4th Forever converter - the chains engine
    now shows Paladins "Intellect -> spell power via Champion of the Light" for free).
- **Decode fix - the 174/175 stat-conversion auras were swapped (caught at launch).**
  The launch Paladin/Mage reworks shipped the FIRST single-aura converters (Champion of
  the Light, Arcane Blast = 174-only; Natural Instinct = 175-only), and their own
  tooltip text settled a mapping that was ambiguous before: aura 174 = spell DAMAGE,
  175 = spell HEALING (we had them reversed). It never surfaced earlier because every
  prior converter - Mental Quickness, Spiritual Guidance - carries BOTH auras ("damage
  and healing"), so the direction never mattered. Now correct on both flavors.
- **Example builds in the planner (new).** The planner gains an "Examples" button:
  one ready-made deep build per spec, for every class (27 in all), that you can load as
  a starting point and tweak - nothing is applied in-game, it's the planner as always.
  The builds are generated from the live talent grid itself (legal by construction, so
  a balance patch can never ship a broken example) and load through the same code path
  as Import. Works on both flavors.
  - Rogue tree: new Relentless Strikes / Dual Wield Specialization / Reckless Swings;
    Improved Distract removed; Venom reworked; Mutilate / Coup de Grace retired.
  - Druid buffs: Starfire base 81 -> 113, Shred weapon 155% -> 200%, Leader of the Pack
    now a crit aura; Hunter Serpent Sting ticks up across ranks; Shaman Riptide reworked
    and Lava Burst pulled from several talents.
  - Earlier launch-ramp changes folded in too: Mage's Accelerant rename (ex-Improved
    Fireball) + Precision all-spells, Trueshot Aura ranged AP 30 -> 15, Orc Blood Fury
    cooldown 3min -> 2min, The Human Spirit +5% -> +10%, Elixir of Wisdom nerf, new
    ilvl-10 launch-event epics.
  - Racial renames: **Savage -> Command**, **Earth Fury -> Artisan's Precision**, Human
    Ruthless crit 2% -> 1%.
- **Rename-proof fixtures (incident-to-gate).** Launch renames broke fourteen
  name-literal checks across two builds (Accelerant rename: 10; Savage->Command +
  Human Spirit + the LB/Stormstrike rebalances: 4). All re-pinned to the LIVE value of
  the stable ID, not a name/number Blizzard owns - the S41 Savage law, now addon-wide:
  the weapon-normalization gate folds the decoded `wpn.pct` (Stormstrike gained
  pct=150), the crit discriminator moved to Ruthless (20597), the damage-envelope gate
  keeps Fireball's float-noise guard (14-22, the durable epsilon case) and asserts LB
  stays a sane integer envelope pending in-game re-verify.
- **Deploy targets are the live clients**: `deploy.py` installs to `_forever_` (wowf)
  and `_classic_era_` - one multi-TOC folder serves both; the dead beta install is
  retired. Classic Era refreshed to 1.15.9.70576 (zero content change - stamps only).
- Ship gate: Forever 304/304, Classic 259/259.

*Features:* DATA-generated-tables, DATA-pipeline-generate, DATA-pipeline-fetch, SYNERGY-engine, UI-talent-planner

## 0.53.0 - 2026-10-21

ORGANIZED COMPLEXITY. A UI wave driven by an audit of the big character-stat addons
(ExtendedCharacterStats, DejaCharacterStats, Details!, Pawn, ElvUI, Titan Panel): keep
every number Foresight computes, put the depth one deliberate gesture away.

- **Collapse the Matrix.** A title-bar chevron shrinks the Foresight Matrix to its title
  bar (the Details!-style minimize); state persists per character.
- **Both windows close together.** Closing the character menu now closes the Matrix with
  it by default - two windows opened by one button close as one. Prefer the old behavior?
  The new "Pin the Matrix open" setting keeps it up (the pinned-dashboard convention).
- **More WoW-esque chrome.** Forged gold corner brackets + studs on the stats panel
  (your class color) and the Matrix - code-drawn, so they match any UI skin.
- **Hold Shift for the full breakdown.** Talent hovers now lead with the verdict (At max,
  next-point ability deltas, Synergy, Chains); the depth - the Affects list, the fold
  context, your crit baseline - appears while Shift is held, appended LIVE mid-hover.
  Works on the talent-frame hover (both flavors) and the planner tree.
- **`/foresight synergy` reads like a report, not a dump:** members grouped by source
  (talents / racials / buffs), eight names per line, "(+N more)" past that.
- **Classic synergy truth:** vanilla hardcodes its stat-conversion auras to Spirit - the
  classic decode now pins that, so Spiritual Guidance correctly chains Spirit into spell
  damage/healing (it misread Strength from the modern-shaped column). Classic talent
  hovers now carry the same Synergy:/Chains: lines as Forever. New classic-truth duals:
  Divine Spirit chains through Spiritual Guidance, on the engine AND the hover.
- Ship gate: Forever 304/304, Classic 259/259.

*Features:* UI-matrix-panel, UI-stats-panel, UI-talent-tooltip, SYNERGY-engine,
CORE-options, CORE-classic-flavor

## 0.52.0 - 2026-10-21

FORESIGHT COMES TO CLASSIC ERA. One addon, two flavors: the same engine now ships a
Classic Era (1.15.9) build alongside the WoW: Forever one - `Foresight_Vanilla.toc` loads
a classic dataset generated from the 1.15 client's own files.

**Faithful to classic datapoints, verified against the raw data:**
- The planner runs on the REAL classic talent table (432 talents, all 9 classes, ClassID
  populated natively) - and classic ships **321 of 432 talents with exact datamined
  per-rank values** (classic keeps real rank spell rows; Forever only has 31).
- Vanilla magnitude semantics decoded correctly: damage is the old BasePoints + DieSides
  roll (Fireball rank 1 = 13 + d9 -> **14-22 exactly**), flat values are bp + die
  (Arcane Intellect r1 -> +2, Imp Fireball r1 -> -0.1s) - all cross-checked.
- The 1.15 export's spell-coefficient column is NOT the vanilla coefficient (Fireball
  reads 0.123 vs the true ~1.0) - classic ships no stored coefficient and derives the
  vanilla castTime/3.5 law at runtime, tagged (p) until live tooltips verify.
- Vanilla truths the tests now pin: Elixir of the Mongoose is **1 hour** (Forever
  shortened it), the classic 8 races exactly (no Skyborne), classic build codes keep the
  plain FT1 prefix.
- Forever-only systems degrade honestly on classic: no trait trees, no talentsforever
  text, no Forever-verified rank rules (classic starts presumed + your own scans).
- The synergy/catalog/ability-map ecosystem now walks ONE cross-flavor source (trait
  nodes on Forever, the classic talents on Classic) - synergies, chains, and the catalog
  work on both.
- The ship gate runs BOTH flavors: every release is green on Forever (303 checks) and
  Classic (256 checks, with classic-truth duals) before it can tag.

*Features:* UI-talent-planner, SYNERGY-engine, DATA-formula-registry

## 0.51.0 - 2026-10-20

CHAINED SYNERGIES + ONE MATH FOR GEAR.

- **Chains: see where a point really pays out.** Talent tooltips (planner and in-game) now
  show a "Chains:" line when a talent's stat feeds a converter - e.g. a talent boosting
  Intellect chains through Mental Quickness into spell damage. The long-promised layer on
  top of the Synergy line: not just who pushes the same lever, but where the lever LEADS.
- **Gear comparisons now use one math everywhere.** The per-dimension "vs equipped" rows
  are computed from the same single swap model as the headline verdict and the
  "Best for your spells" lines - the three can never disagree again (they could drift by
  ~0.5% before on non-linear lenses).
- **Honesty call, recorded**: of the talents whose cross-references our model can't fold
  yet, nearly all are proc/conditional mechanics ("a 50% chance to...") that SHOULD NOT be
  folded as flat stats - they await the proc-families expected-value program. Their
  tooltips already tell the truth via the description + "Interacts with" lines.
- The stats panel now boots even if the character frame loads late (addon-reskin setups).

*Features:* SYNERGY-engine, DATA-items, UI-talent-tooltip

## 0.50.1 - 2026-10-20

PLAYS NICE WITH YOUR UI. A full window-behavior + text-layout audit against how the big
addons behave (ElvUI, WeakAuras, Details!), with every finding fixed:

- **ESC closes Foresight windows now** (planner, options, export) instead of opening the
  game menu over them - the universal addon convention we were missing everywhere. The
  Matrix deliberately stays pinned (the Details!-dashboard convention).
- **Windows behave like windows**: the one you click raises above the others, nothing can
  be dragged off-screen anymore, the Matrix no longer sinks UNDER other addons' frames
  (it defaulted to a lower layer), and the options window remembers where you put it.
- **One scale slider rules every window**: the Layout panel-scale setting now also applies
  to the planner, options, and export windows (it only reached the stats panel and Matrix) -
  the lever for fitting Foresight alongside a scaled ElvUI setup.
- **Text can't pile up anymore**: the planner's budget line no longer runs under the level
  controls, a wrapped build-summary pushes the trees down instead of being overdrawn,
  saved-build chips page (5 + a pager) instead of marching off the frame edge, options
  descriptions grow their row instead of overlapping the next setting, and long tooltip
  lines wrap instead of making mile-wide tooltips. Rows measure their text so larger fonts
  (ElvUI font settings) grow the layout instead of clipping it.
- Talent-tree glows now match the talent window's layer instead of drawing over unrelated
  windows floated above it.

*Features:* UI-talent-planner, UI-stats-panel, UI-matrix-panel

## 0.50.0 - 2026-10-19

THE PLANNER LOOKS LIKE A TALENT TREE NOW, and every talent names what it touches.

**WoW-esque planner skin.** The planner trees are now proper talent-tree plates: dark cards
with class-tinted header bands, gold hairline frames, per-tree "N points invested" footers,
engraved slot rims on every talent button - and, the signature piece, **prerequisite arrows**
drawn between talents (from the game's own TraitEdge data): grey until the requirement is
met in your plan, gold once it is. The header now reads "N points left of B" at a glance,
and flips red with the exact overage when a loaded build exceeds the planning level.

**Cross-impact: how talents and skills affect one another.** Each talent's authoritative
description is now mined for the spells and talents it references (466 talents, all nine
classes - credited to talentsforever.com), and the planner tooltip shows **"Interacts with:
Lightning Bolt, Earth Shock..."** whenever our impact model can't fold that talent yet - so
every talent names what it touches, with modeled numbers where we have them and honest text
links where we don't.

Behind it: a new cross-impact audit comparing those text references against the impact
model's links - 462 cross-references found, 55% already modeled; the remaining gap list
(heavily the known unmapped-ops set) is now the curation queue with exact spell names.

**Updated for today's Blizzard patch (client 1.60.1.70450).** The talent trees now match
the new build: the Shaman Elemental tree's reshuffle (Lava Burst / Elemental Mastery /
Earthbound re-positioned, prerequisite ranks changed), Mage gains **Arcane Wrath**, Priest
loses Improved Mind Blast, and the Orc racial is now **Savage** (renamed from Axe
Specialization, its weapon condition removed - it folds as unconditional crit now). Under
the hood Blizzard split flat armor into a new aura type, which briefly dropped every
armor consumable (Scrolls of Protection, Defense elixirs) from the model - the decode
learned the new aura and all 390 consumables are back. This also resolves the earlier
"Improved Fire Blast" naming drift against the community calculators.

**The data now watches for patches by itself.** A daily check detects any new Forever
client build on wago.tools, refreshes all the game data and the credited talent text,
runs the full test gate, and opens a review PR - nothing ships without the gate and a
human tag, but drift is caught within a day instead of whenever someone notices.

*Features:* UI-talent-planner, DATA-crossimpact

## 0.49.1 - 2026-10-16

The prod re-ship: fixed packaging, Forever talents with credited per-rank data, UI
flexibility, a one-click planner from the talent frame, and two audit hardening passes.

**FIXED: the CurseForge package was broken.** The 0.49.0 zip's folder layout stranded the
addon's entire `data/` tree in a nested folder (a `.pkgmeta` collision with the repo-root
`data/` + an inline-comment bug that also leaked `web/` and `functions/` into the zip), so a
CurseForge install couldn't load its data - the same "Error loading data/*.lua" crash we
chased locally (the 16:44 "install pollution" WAS the CF app installing this broken zip).
0.49.1 ships a clean, addon-only package.

**Fable audit fixes (2026-10-16):** TraitEdge Type-0 back-edges created prereq CYCLES that
permanently deadlocked 4 talents (Druid Nature's Majesty<->Splendor, Hunter Bestial
Wrath<->Intimidation) - edges are now type-filtered + down-tree only, with a hard cycle guard
in the generator AND a shipped-graph selftest. FT1 build codes are version-fenced (forever
codes are `FT1F-`; an old `FT1-` code refuses with a message instead of silently decoding
into WRONG talents). Saved options window sizes and snapshot chips are validated (tampered
SavedVariables heal instead of erroring); failed chip/import loads speak instead of no-op;
planner tooltips keep their confidence tags; the talentsforever fetch refuses partial writes
and escapes WoW "|" sequences.

**Move and size everything.**
- The **Foresight Matrix** can now be dragged by its title bar (it used to swallow the
  grab); click still switches the view. All panels stay clamped on-screen.
- The **stats table** has its own collapse/expand chevron - shrink it to the title bar
  without hiding the Matrix.
- **Options are reorganized**: a **Character** tab (your identity/armory settings) leads,
  then General, Tooltips, Synergy Matrix, and a **Layout** tab (scale, opacity, motion,
  plus Reset-positions / Reset-Matrix-width). The options window is now **resizable** and
  remembers its size - room for heavy UI-overhaul setups.

**Plan straight from the talent frame.**
- A **Foresight button on the talent UI**: your own tree opens the planner; inspecting a
  player turns it into **Copy to Foresight**, saving their build as a snapshot. Right-click
  toggles **plan mode** (the ghost-highlight editor on the live tree).
- **Copy an inspected player** now saves a **named, deletable snapshot** (a chip you can
  reload or remove) instead of a one-off overlay.
- **"Load my current build"** (`/foresight planner current`, or the Current button) seeds
  the planner from what you have now, so you can **plan by removing and reallocating points
  display-only** - nothing is ever unlearned in-game.
- **Plan for a future level.** Set the **planning level** (Lv - / Lv + in the planner,
  default 30 for the beta) and you get the points you'd have at that level to pretend-allocate
  a future build - **20 points at level 30, or 25 with the legacy talent** toggled (+5).
  Nothing is applied in-game.
- **Reset** in the planner now also clears copied/edited highlights.
- **The planner now shows Forever's REAL talents.** It had been drawing the dead classic
  talent table (vanilla-style - the wrong talents for Forever). It now renders Forever's
  actual talent trees: the live Trait data mapped into the familiar **7-tier × 4-column ×
  3-spec** grid, with real prerequisite arrows, for **all nine classes** (466 talents). The
  build rules, share codes, the live tree overlay, and the impact readout all work on these.
  (Per-rank values still use base + a tagged scaling presumption until live tooltips verify
  them at launch - same gap every tool has, since the client ships only rank-1 effect data.)
- **Talent tooltips now show the stats behind each talent.** Hovering a talent in the planner
  shows its full description (the same text the game and the Forever talent site render), our
  per-rank progression computed from the baseline (e.g. "33 / 66 / 100%", marked (p) when the
  scaling is still presumed - the game's own description is the authoritative value on top), and
  the modeled impact on your output for the next point - so you see what each point does.
- **Authoritative per-rank text, credited to talentsforever.com.** Across all nine classes the
  planner now shows the real per-rank tooltip text for each talent (from talentsforever.com's
  Forever-client export, credited in the planner), with our math as the fallback and ranks
  marked (est) where that source flags them estimated. The tooltip also now carries the full
  **Affects / At-max / Synergy** breakdown (which talents push the same lever) - the same one
  the in-game talent hover shows.

**Hardening (from the full code verification):**
- Foreign/corrupt talent share-codes always fail safely now (a crafted FT2 code could
  previously error on decode; it reports an invalid code instead).
- `/foresight oom` shows whole seconds again.
- Honest numbers where data could be fractional (imbue proc chance, Windfury bonus Attack
  Power, threat-standing %) - exact value instead of a silent round-down.

*Features:* UI-talent-planner, UI-matrix-panel, UI-stats-panel, SIM-engine (hardening)

## 0.49.0 - 2026-10-15

GEAR -> YOUR SPELLS. An item tooltip now answers "what does this do to the spells I actually
cast?" Right under the upgrade/downgrade verdict, Foresight lists the few of YOUR top
abilities the item changes the most, ranked - e.g. "Best for your spells: Frostbolt +3.2%,
Frost Nova +1.1%". It works for every item type: a Strength or Attack Power piece ranks your
melee strikes, a +spell-damage piece ranks your casts, a healing piece ranks your heals. It
uses the exact same honest swap math as the headline verdict (what you'd gain over the item
you're replacing, never a double-count on gear you already wear), so the per-spell lines can
never disagree with the verdict above them. Off on your own equipped gear (that's your
baseline), and you can hide it entirely with `/foresight set spellImpact off`. This replaces
the older caster-only version that only ever named one spell.

Also: the local deploy now verifies every file the addon lists actually landed, so a
half-copied install can't reach the game and silently break the talent hover.

*Features:* DATA-items (ITEM-spellimpact)

## 0.48.0 - 2026-10-14

THE CROWD PIPELINE WAVE (S34). Your scans now become everyone's in-game-ready data, there's
an opt-in way to show off, and the whole crowd contract got hardened against leaks.

OWNER SCANS -> EVERYONE BENEFITS. When the maintainer verifies a talent's rank scaling just
by playing (hovering it trained, or inspecting other players), a new tool pushes those
confirmed rules to a shared table, and the addon bakes them in - so a brand-new character
sees "rank rule crowd-verified" (green) instead of "(p) presumed", with zero scanning. Your
OWN scan still wins on your own client, and datamined values still beat everything; the
baked table slots in just beneath the hand-curated corrections.

SHOW YOURSELF ON THE LADDERS (opt-in, OFF by default). Turn on `/foresight set named on` and
pick a handle, and when you Contribute you can appear by that handle on the public champion
ladders (Biggest Armor, Biggest Earth Shock, ...), with the buffs you had shown for honesty.
Everyone else stays anonymous - their numbers still feed the averages, they just never get a
named row. It's a nickname you choose, never your real name, and it's fully revocable.

ZERO-CLICK VERIFY. Open your talents and Foresight now scans the ones you've trained
automatically (out of combat, once per open) - no hover, no command. Toggle it with
`/foresight set autoVerify off`.

KNOW YOUR GAPS. `/foresight coverage` tells you how much of the all-class talent roster
you've captured and verified, and which classes you still haven't seen - inspect players of
those classes to fill them in (inspecting already captures).

UNDER THE HOOD. The crowd allow-list that decides what may ever leave your machine now lives
in ONE place and is generated into the addon, the website, and the server rules together, so
a new field can never slip past one of them (a privacy-safety hardening). The backend also
began turning your item sightings and observed buffs into item-popularity and
crowd-verified-value data. Gate 293.

*Features:* CROWD-share, DATA-formula-registry, DATA-overrides, UI-coverage, CORE-bootstrap, CROWD-companion

## 0.47.1 - 2026-10-14

FIX: the v0.47.0 live self-verify could break the character/Matrix panel. Its rank-rule
check runs on the hot path (every impact calc and talent tooltip) over your saved captures
and a client API, and a single bad capture or a throwing lookup cascaded into a full panel
error. That whole computation is now fail-safe: any error degrades to "no self-verified
rules" (the shipped/presumed rule simply stands) and is caught per-capture, so one odd entry
can never break the panel. Also: the Matrix now opens RIGHT BESIDE the character stats panel
when you press FS (until you drag it somewhere you prefer, which is then remembered). Gate 285.

*Features:* DATA-formula-registry, UI-matrix

## 0.47.0 - 2026-10-14

YOUR OWN SCANS NOW COUNT (S33). Two features that make the addon trust what you've seen
in-game over what it shipped guessing.

LIVE SELF-VERIFY. When you hover a talent you've trained, Foresight now scores your own
captured tooltip against how the value should scale - the exact check the offline data
pipeline runs, now done live in the client (colour codes and the "Rank N/M" line are
stripped so they can't skew it). A decisive capture settles that talent's rank rule for
your character, overriding even the shipped crowd rule (your client's truth wins), and the
honesty line turns green: "verified from your scan" instead of "(p) rank rule presumed".
Ambiguous captures change nothing - a scan can only confirm or correct, never make the
number worse.

SCAN -> DB. The items you've seen and the buffs you've observed now travel with your
Contribute upload (capped to the most-seen, so your share link stays usable) and reach the
crowd database - so the ladders can grow on everything you scan, not just your lenses and
talent build. The browser compare ignores these; only the backend reads them. The fully
exhaustive export remains the job of the future read-only companion app.

Gate 284.

*Features:* DATA-formula-registry, CROWD-share

## 0.46.14 - 2026-10-14

ONE MASTER BUTTON (user restructure of the 0.46.13 buttons). The character-sheet Foresight
furniture is now **FS + Share + Options** - the standalone Matrix button is folded in. **FS**
is the single master toggle: one click expands BOTH your character stats panel AND the Matrix
(and collapses both). The Matrix stays independent once open - draggable and resizable, so it
pins wherever you put it. **Share** (button 2) copies your compare link; **Options** (button
3) opens settings. Every button calls Foresight directly (never a typed slash), so controller
players don't hit the chat-parse taint block. Gate 279.

*Features:* UI-stats-panel

## 0.46.13 - 2026-10-14

NO-SLASH UI BUTTONS (user directive "all within the UI" + the controller account-safety
fix). The character-sheet Foresight panel now carries **Matrix** and **Share** buttons next
to the FS toggle and the options cog - open the Matrix and grab your crowd-compare link with
a click, no typed command needed. This also sidesteps the gamepad taint pinned from the
taint log: typing `/foresight` on a controller makes Blizzard's chat parser
(`ImportAllListsToHash`) read addon `SLASH_*` globals in a secure path and block the gamepad
interact op - a button calls `HM.onSlash` directly, with no chat parse, so no taint. The
buttons are UIParent-anchored to the character frame (taint-isolation law) and shown/hidden
with it. Gate 279.

*Features:* UI-stats-panel, CROWD-share

## 0.46.12 - 2026-10-14

ACCOUNT-SAFETY FIX (taint - the actual controller vector). The login taint-block on gamepads
persisted after v0.46.8 (CSI-in-share) and v0.46.11 (RNG) because the LIVE source was
elsewhere: the once-per-login talent-API shape probe (`core/collect.lua`, run via
`/foresight verify`) still CALLED `C_SpecializationInfo.GetSpecialization` and
`GetNumSpecializations` through its `record()` helper - hidden behind a `CSI` alias that the
direct-call lint didn't see. Those CSI calls carry "Lua Taint: Foresight" and run at login,
so the environment was tainted and every gamepad interact
(`SetPreferredGamepadInteractTarget`) got blocked - out of combat, nothing open, matching the
captured events (8+ on 2026-10-14; the user confirmed unplugging the controller stopped them,
and the clientId was cached so the RNG path wasn't re-running). Fixed: the probe now records
ONLY that the C_SpecializationInfo namespace exists - it never aliases it, touches a member,
or calls in (the live talent path is C_Traits). The v0.37.1 fix had retired GetTalentInfo but
left these two. Compliance lint now also reds aliasing `C_SpecializationInfo` to a local, so
an alias can never hide a tainting call again. Gate 279.

*Features:* QA-verify-command, QA-compliance-gate

## 0.46.11 - 2026-10-14

ACCOUNT-SAFETY FIX (taint, part 2 - controller users). The second `/foresight share` taint
vector: the crowd clientId pseudonym was generated with `math.randomseed` + `math.random`,
and reseeding the shared Lua RNG from addon code TAINTS it on the classic client - so secure
code that later reads the RNG, specifically the GAMEPAD interact path
(`SetPreferredGamepadInteractTarget`), gets blocked. Controller players hit
ADDON_ACTION_FORBIDDEN on share (and on the first Matrix refresh that generated the id);
unplugging the gamepad stopped it, which pinned the cause. Fixed: the clientId is now
derived from the wall clock + the high-resolution profiler - stable, collision-unlikely, no
RNG. The compliance taint lint now reds any `math.random`/`math.randomseed` call so it can't
regress. Companion to the v0.46.8 CSI fix; both vectors came from v0.46.0's crowd.lua. No
other behavior change; existing ids are untouched. Gate 279.

*Features:* CROWD-share, QA-compliance-gate

## 0.46.10 - 2026-10-14

GROUND-TRUTH IMBUE ATTACK POWER (user catch: hovering Rockbiter showed our 58 vs the
client's 75). When you hover a weapon-imbue / buff spell, the "Its buff gives you: N Attack
Power" line now reads the attack-power value the GAME already prints on that tooltip (the
live, level-scaled number) instead of our stored classic-presumed `maxValue`. It falls back
to the presumed value only when the client doesn't state one (headless / unreadable), so
the number matches what you see on the skill. The imbue DPS-per-swing compare still uses
the presumed value - that's the remaining half of the backlog item (`DATA-live-imbue-ap`).
In-game verify queued.

*Features:* UI-spell-tooltip

## 0.46.9 - 2026-10-14

SMALLER SHARE LINK. `/foresight share` was producing an enormous URL because it packed the
full item-sightings and observed-buff journals (potentially hundreds of entries) into the
link fragment. Those aren't needed for the compare, so the link now carries only the
compare-essential data: class/level, your computed lenses, the challenge metrics, and your
talent build. The item/observed journals stay recorded locally (a dedicated bulk path can
contribute the item DB later without a giant URL). Buckets and rankings are unchanged;
`buildPayload` still sanitizes items/observed for any future bulk path (selftest intact).
Gate 279.

*Features:* CROWD-share

## 0.46.8 - 2026-10-14

ACCOUNT-SAFETY FIX (taint). `/foresight share` - and, since v0.46.6, every Matrix refresh
through the peer readout - called `C_SpecializationInfo.GetSpecialization()` to tag the
crowd bucket by spec. But C_SpecializationInfo calls carry "Lua Taint: Foresight"
(apiWatch-confirmed; the v0.37.1 lead), so that tainted call propagated and the client
blocked the next protected action - the ADDON_ACTION_FORBIDDEN you hit on `/foresight
share`. Removed the CSI call entirely: crowd buckets are now per-class ("any" spec), which
also suits Forever's classic talent trees (there are no retail specs to read anyway). The
compliance taint lint now reds ANY `C_SpecializationInfo.*()` invocation so this can't
regress (presence checks and name strings stay allowed). No other behavior change; the
peer readout and the engine card are unchanged. Gate 279.

*Features:* CROWD-share, QA-compliance-gate

## 0.46.7 - 2026-10-14

LEVEL/SKILL-AWARE ENGINE CARD (user ask - "we don't have Stormstrike"). The Matrix
ecosystem card no longer presents abilities your character hasn't learned as if they were
yours (a low-level or non-Enhancement Shaman was shown Stormstrike). It now leads with
your biggest hits RIGHT NOW (your learned abilities ranked by output), shows only the loop
pieces you've actually trained as the current engine, and frames the rest as
"Building toward: <abilities> (spec via talents)" - the future direction, not current kit.
Learned-status comes from your known spells (`Spellbook.known`) plus trained talents
(`walkTraits` rank > 0); the live numbers under each were already level-gated. FAIL OPEN:
if the spellbook can't be read at all (headless / API didn't enumerate), the whole engine
shows rather than blanking. `PanelModel.ecoMembership` is pure + selftested (gate 279).
Edits only - `/reload` loads it.

*Features:* UI-matrix-panel

## 0.46.6 - 2026-10-14

IN-GAME PEER READOUT - the payoff of the crowd data (CROWD-share). The Matrix now carries
an "Among your spec" section: how your dimension lenses and challenge numbers (armor,
abilities, schools) rank against others in your class/spec/level bracket ("Spellcasting:
top ~10%, median 110"), plus TODAY'S FEATURED CHALLENGE - rotating by day-of-year to match
the website's daily trial exactly ("Today - Biggest Earth Shock: you 240, top ~8% (record
360)"). It is a pure model (`PanelModel.peerModel`) fed the same sanitized payload
`/foresight share` sends, the baked per-spec baselines, and the day-of-year; it degrades
honestly - a "be the first" prompt when your spec has no data, suppressed small brackets
stay hidden, and the whole block is dark until baselines ship. New `peerReadout` setting
(default on) toggles it. Baselines are baked offline by the new `pipeline/fetch_baselines.py`
(reads the public `aggregates` with the maintainer's gcloud OAuth token - App Check blocks
anonymous reads - and writes `data/generated/peer_baselines.lua`; no service-account key in
the repo). Ships empty and fills as the crowd grows. Selftest 278 pins the percentile
placement, the global featured record, and the honest degrades. NEW GENERATED FILE in the
TOC -> a full client restart loads it (/reload will not).

*Features:* CROWD-share, CORE-options

## 0.46.5 - 2026-10-14

PUBLISHING - automated CurseForge release pipeline armed. Bound the CurseForge project
id (`## X-Curse-Project-ID: 1744126`) in the TOC and set the `CF_API_TOKEN` repo secret,
so pushing a `vX.Y.Z` tag now runs the ship gate, packages `Foresight/` via the BigWigs
packager, and uploads to CurseForge + GitHub Releases automatically - no more manual
zips. This version is the first tag through that path (the v0.46.4 build was uploaded by
hand while the project was in moderation). No addon behavior change.

*Features:* QA-publish-train

## 0.46.4 - 2026-10-14

REPOSITIONING (pre-publish copy). Dropped the "hardcore safety net" framing (the Panic
pillar isn't built) in favour of what Foresight actually is today: the layman's oracle
for Forever - insight, not simplification - built on a crowd-sourced, live-verified
Forever database. Updated the addon's TOC Notes, the README intro, and the CurseForge
listing copy (`docs/CURSEFORGE.md`) to match. No behavior change.

*Features:* (none - copy only)

## 0.46.3 - 2026-10-14

ABILITY-HIT CHALLENGES (the "Biggest Earth Shock" layer). `/foresight share` now ranks
your OWN known abilities by computed hit (via the spellbook + `Sim.topOutputs`) and
shares the top few as `ability:<name>` -> hit numbers - so every class automatically
surfaces its signature spells (Earth Shock, Fireball, Greater Heal, …). They ride the
same generic metrics pipeline shipped in v0.46.2: the aggregator builds per-ability
quantiles with the bucket max as the record, and the web compare shows "Biggest Earth
Shock: you X - top ~Y% (record Z)". Still anonymous game data (the ability name is not
identity). Selftest 277 pins the ability metric key (accepted up to 48 chars, overlong
dropped). Named/weekly leaderboards (who holds the record, with an opt-in Twitch
handle) ride the opt-in Armory tier - next.

*Features:* CROWD-share

## 0.46.2 - 2026-10-14

CROWD CHALLENGES - the gamified layer. Beyond the abstract lenses, `/foresight share`
now carries concrete, rankable CHALLENGE METRICS (a generic key->number map, so a new
challenge is just a new key, never a schema change): Most Armor, Most Health, and the
six Most <School> Spell Damage (Frost/Fire/…). The aggregator produces per-metric
quantiles with the bucket MAX as the live record, and the web compare shows a
Challenges block - "Most Frost Spell Damage: you 50 - top ~31% (record 70)". Still
non-identifying + anonymous; proven end-to-end live. Ability-hit challenges (the
"Biggest Earth Shock" headline) and named/weekly leaderboards are the next steps - the
latter via the opt-in Armory tier (doc S8). Selftest 277 (+1): challenge metrics
allow-listed, non-numbers dropped.

*Features:* CROWD-share

## 0.46.1 - 2026-10-14

ONE-LINK CROWD SHARE + the aggregator went live. `/foresight share` now hands you a
single link with your sanitized data packed into the URL fragment (#d=...): copy it,
paste it into your browser's address bar, and the compare page opens pre-filled and
auto-ranks you against your spec - no separate data paste. The addon still never
networks; your clipboard carries it, and nothing uploads until you opt in on the site.
The fragment is client-side only (never sent to a server). Behind it, the S13 Cloud
Function aggregation is deployed and proven live (per-spec/level quantiles with
small-bucket suppression; the web compare places your value against them). Selftest
276 (+1): the share-link packs data into the fragment, unreserved-safe.

*Features:* CROWD-share

## 0.46.0 - 2026-10-13

S13 CROWD BACKEND - FOUNDATION (the "compare to others in your spec" build begins).
Full design in `docs/S13-CROWD-BACKEND.md`. This ship lays the account-safe, privacy-
first groundwork:

- ADDON SHARE CONTRACT (`core/crowd.lua`). `/foresight share` builds a sanitized JSON
  payload by an ALLOW-LIST - only non-identifying game data (class/spec/level, your
  computed lens numbers, talent build, item-id counts, observed buff values, and a
  random pseudonymous contributor id). Character name, realm, account, guild,
  timestamps, and all free text (your /foresight report notes) CANNOT appear - the
  builder copies named fields only, and the selftest proves a payload stuffed with
  identity + notes + timestamps emits none of it. The addon still never networks; you
  copy the text out yourself.
- FIRESTORE RULES (`web/firestore.rules`). Default-deny; the only write path is
  create-only, App-Check + auth gated, and shape-validated (hasOnly allow-list) so a
  modified client still can't add a field. Raw contributions are never client-readable;
  only pre-suppressed aggregates are.
- WEB APP SKELETON (`web/`) wired to the wow-foresight config: consent gate,
  client-side re-validation mirror, contribute + compare flows, and a plain-language
  privacy disclosure (`web/privacy.html`). The web apiKey is a public identifier, not a
  secret - security is the rules + App Check.
- Selftest 275 (+1): the crowd allow-list contract.

Remaining (in the design doc): the Cloud Function that aggregates contributions into
per-spec/level percentiles with small-bucket suppression; the Firebase console setup
(owner); and the pipeline bake-back so the in-game panels show "vs your spec." Gated on
S12 publish for real-user scale.

*Features:* CROWD-share, CORE-options

## 0.45.8 - 2026-10-13

OPTIONS + FLEXIBILITY PASS (user direction).

- "+X% vs base" is now OPT-IN. The caster/ranged/heal lenses compared to a no-gear
  floor, a number that climbs as you gear and reads oddly. New setting growthView
  (default OFF) governs it: off shows the plain current index, on restores the
  "+X% vs base / how far you've come" framing. The decision numbers people act on
  were always diffs from the current character anyway; the real "vs others in your
  spec" comparison is the planned crowd build.
- PANEL SCALE. New panelScale slider (0.7-1.3) scales the Foresight panels so they
  fit alongside other UI addons - the first of the "make it flexible" controls.
- BIGGER OPTIONS WINDOW. The options view grew (560x460, roomier rows, wider tabs)
  since it was cramped; sliders and enum/toggle changes now apply to the panels live.
- Selftest 274: the display-law test now pins BOTH growthView modes.

Next (user-confirmed): the crowd "compare to others in your spec" build (S13,
Firebase) - what "vs base" should ultimately become; plus finer flexibility (text
size, padding, character-panel horizontal resize).

*Features:* CORE-options, UI-stats-panel, UI-matrix-panel

## 0.45.7 - 2026-10-13

RADAR HINT + PROFESSION TRIAGE. The Shape chart gets a "mouseover an axis for details"
line above it, so the collapsed rows don't leave the hover feature undiscoverable
(user ask). Also recorded the profession harvest: the 18 without-data consumable
hovers are combat potions, engineering gadgets/bombs, and bandages (no persistent
stat buff -> the S10 Panic registry's job, same deferral as the restore items),
EXCEPT armor kits (Mystic Rugged, Forceful Thick) which add stats as a GEAR-APPLIED
enchant, not a buff - noted on the record as a future gear-kit model, not dropped. No
generated-data change. ACCOUNT-SAFETY: the v0.45.5 panel reparent is confirmed in-game
- the v0.45.6 session used the character tab with zero new taint events (only the six
pre-fix ones remain on record).

*Features:* UI-stats-panel, QA-probe

## 0.45.6 - 2026-10-13

RADAR HOVER-TO-EXPAND (user ask, UI tuning). The Shape chart's eight axis tips are now
hover targets: point at Melee (or any axis) and a tooltip expands that dimension's
detail - its value, the plan projection if you have one, and what it actually measures
- while the tip label brightens. With the chart carrying the detail on demand, the
per-axis text rows under it COLLAPSE (only the basis line stays); the raw numbers
still live in the Dimensions section at the top of the panel, so nothing is hidden.
Text-fallback mode (uiMotion off, no chart) keeps every row as before. All hover
widgets are on our own chart frame (UIParent-anchored), taint-safe.

*Features:* UI-stats-panel

## 0.45.5 - 2026-10-13

TAINT VECTOR PINNED AND FIXED (account-safety). The hardened recorder earned its keep:
the login block journaled with full context - func=SetPreferredGamepadInteractTarget,
`open=[char+fs]`, uptime 15852s (not a login race). Translation: with the character
tab and our stats panel both open, the client's gamepad interact-targeting hit our
panel and blocked. Cause: the stats panel and its two buttons (FS + options) were
CHILDREN of Blizzard's CharacterFrame, so they inherited its secure context and our
addon taint contaminated a protected operation on it. Fix (the v0.33.2 law, applied):
the panel and buttons are now UIParent children that only ANCHOR to the character
frame, shown/hidden with it via hooks - never inside its frame tree. GATE
(incident-to-gate): the compliance taint-law lint now also reds on a frame PARENTED
into an interactive Blizzard frame (UIParent/WorldFrame excluded); proven red on the
three pre-fix sites, green after. The old "parenting is fine" carve-out is gone - it
was this exact vector.

*Features:* UI-stats-panel, QA-compliance-gate

## 0.45.4 - 2026-10-13

MATRIX RUNS HORIZONTAL (user ask: "make the chart run horizontal instead of vertical
for all of the context"). v0.45.1 let you stretch the panel; this makes the stretch
reorganize. Past ~500px wide the Matrix lays its context into TWO columns - dimension
bars + pathways + focus on the left, the Enabler->Engine->Payoff diagram + radial
gauges on the right - so a wide panel reads as a landscape dashboard instead of one
tall strip. Narrow stays single-column, so the mobile binding (1280x720 @ 0.65) is
untouched. The layout was refactored into column-aware section renderers; honesty and
motion laws are unchanged (fill bases print, (p) never animates away, all on our
frames). Pure model selftests unchanged at 274.

*Features:* UI-matrix-panel

## 0.45.3 - 2026-10-13

FIFTH RANK-RULE PROMOTION ROUND - the ~10 high-level inspect pull (human-reviewed).
Trained-backed votes jumped 18 -> 29; 12 lines promoted, taking the verified total
from 25 to 37: 10 new across mage/warrior/rogue/priest/shaman/warlock (Arcane Impact,
Cruelty, Hack and Slash, Improved Power Word: Shield, Meditation, Improved Renew,
Restorative Totems, Purification, Mental Strength, Precision) plus two RE-PROMOTES -
the v0.44.3 demotions of Tidal Focus and Ferocity are resolved: the pull delivered
clean single-direction trained votes (593 A=3/B=0, 796 A=1/B=0), exactly the
mid-rank trained evidence the demotion note asked for. The 4 contradicted lines
(untrained-only splits) stay held. Taint did NOT re-fire this session (only the two
pre-fix morning events, now shown in the richer format).

*Features:* DATA-overrides, QA-probe

## 0.45.2 - 2026-10-13

TAINT RECORDER HARDENED (account-safety). The v0.45.0 session reported another client
block, but the harvest showed NO new journaled event - only this morning's two
pre-fix ones. Root cause: the sentinel only journaled when the collect store already
existed, so a block that fires before init (early login - exactly when the client
assigns gamepad interact targets, the function both morning blocks named) printed the
warning and recorded nothing. We stayed blind. Fix: every block now buffers into a
plain Lua table the instant it fires and flushes into the store as soon as it exists
(and again on PLAYER_LOGIN), with richer context - uptime (near-zero = a login-time
block) and which surface was open (talents / character / matrix / FS) - so the next
occurrence names its own vector instead of leaving us to guess. The harvest print
shows the new context. Observer-only; changes no addon behavior.

*Features:* QA-probe, SYNERGY-highlight

## 0.45.1 - 2026-10-13

S33 IN-GAME FEEDBACK PASS (first live look at the UI dynamics). The radar drew and
reads well ("Radar is good!"); three fixes from the session:

- STUCK TALENT OVERLAY FIXED. A talent focus set once (the user's Lightning Bolt) was
  persisted per character and auto-re-applied on every login - the tree lit up on its
  own forever. Focus AND theme are now SESSION-ONLY: nothing highlights until you ask
  this session (`/foresight focus <ability>`, the ALT trace, or `/foresight synergy
  <theme>`), and login wipes any legacy persisted value so the stuck overlay is gone.
  This also removes a login-time talent-overlay vector from the taint class v0.33.2
  flagged.
- MATRIX HORIZONTAL STRETCH. The panel was a fixed 320px vertical strip and the new
  ecosystem diagram cramped. It is now user-resizable: drag the bottom-right grip to
  widen it (300-680, validated + saved per char), and the whole layout re-flows off
  the live width - bars, the Enabler->Engine->Payoff node boxes, and the gauges all
  get room. Height stays content-driven.
- Selftest 274 (+2): width validation/clamp, and the focus session-only contract
  (set round-trips, a planted legacy DB value is wiped, never persists).

ACCOUNT-SAFETY (open): the session also reported another client block naming
Foresight. The flushed sentinel record pins the exact function + context, and
SavedVariables only flush on logout/reload - so the vector gets pinned from the
harvest on the next /reload. The focus fix above removes one plausible login-time
vector in the meantime; the taint-law lint stays green (no new key-writes/regions on
Blizzard objects in this change).

*Features:* SYNERGY-highlight, UI-matrix-panel, CORE-options, QA-selftest-harness

## 0.45.0 - 2026-10-13

UI DYNAMICS (S33, the user directive: "i dont like the text - rig up some dynamic
visual"). One motion spine, four surfaces, zero honesty bends:

- `ui/motion.lua` - the ONE home for dynamic visuals: tweens on a self-stopping
  OnUpdate driver (zero work when idle or hidden), accent pulses as AnimationGroups
  (GPU-side, no per-frame Lua), pooled connector lines with a traveling pulse,
  SetVertexOffset triangle-fan polygon fills, Cooldown-swipe radial gauges (masked
  disc + paused swipe). Pure geometry (radar points, triangle fan, diagram layout)
  lives above the headless guard and is selftest-covered.
- MATRIX: dimension bars SWEEP from their previous fill to the new one (keyed by
  dimension id - pooled widgets have no identity), the top lens breathes, changed
  values flash once. The ecosystem's stacked text cards become a CONNECTED
  Enabler -> Engine -> Payoff diagram - three tagged node boxes joined by real lines
  (a pulse travels them in full); each card's explainer sentence moved to its box's
  hover tooltip; the insight box keeps every computed number and (p).
- CHARACTER TAB: the radar finally DRAWS (closes the S31 deferral) - spokes, the
  filled per-axis polygon in class color, the saved plan as a gold OUTLINE overlay
  (never a second fill), abbreviated tip labels; the display-law rows and the basis
  line stay below the chart (text reduced, never removed). Dimension/ledger value
  changes flash.
- RADIAL GAUGES, honest-only: rings render exclusively where a TRUE fraction exists -
  Flurry steady-state uptime when the engine is trained, chain-cast time-to-OOM for
  the focused mana spell against a PRINTED 60s cap (pure PanelModel.gaugeModel;
  empty list otherwise, never a fake ring).
- OWNER CONTROL (trust law): settings key uiMotion = off|subtle|full, default
  subtle. off IS the v0.44.x static render - text-card eco, text-row radar, instant
  bars, no rings. The options GUI picked the key up from the spine automatically.
- Laws held: all drawing on OUR frames (the taint-law lint watches); animations
  cancel on hide/relayout (throttle law); (p) marks and fill-basis lines never
  animate away. Selftest 272 (+5): uiMotion validation, radar point/clamp geometry,
  triangle fan, diagram layout, both gauge paths + the honest-empty case.

In-game verify queued (the P1 sweep): motion-level round-trip (off == pre-S33
render), diagram/chart/gauge renders, mobile binding at 1280x720 @ 0.65.

*Features:* UI-motion, UI-matrix-panel, UI-stats-panel, CORE-options,
QA-selftest-harness

## 0.44.4 - 2026-10-13

RESISTANCE KEYS MAPPED + HARVEST TRIAGE RECORDS (the unknownItemStats journal pays
out again). The six elemental resistances now map DISPLAY-ONLY (the weaponDps
pattern: a stat line, never a delta claim - no graph node models mitigation yet).
Live catch inside the catch: the client emits TWO key shapes for one resist stat on
the same item (RESISTANCE2_NAME + ITEM_MOD_FIRE_RESISTANCE_SHORT, identical x1585
journal counts) - the summing mapper would have DOUBLED every resist line; twins
dedupe, index-only shape still maps, and the selftest pins it (267, +1). Triage
records in the same change: Well-Fed level-scaling evidence state updated (Mackerel
+80 AP observed vs gen +6 at n=20 - a 13x gap, still parked: all observations at one
level); hovered-without-data consumables (healing potions, bandages, utility items)
deferred on the record - restore effects belong to S10 Panic's registry, not the
buff-impact model.

*Features:* DATA-items, QA-probe

## 0.44.3 - 2026-10-13

FOURTH RANK-RULE PROMOTION ROUND + TWO HONEST DEMOTIONS (human-reviewed, post-v0.44.x
harvest, 24 merged archives). Promoted, all trained-backed: Lightning Reflexes,
Improved Sinister Strike, Endurance, Improved Eviscerate, Blood Frenzy, Feral
Swiftness, Heart of the Wild = maxTotal; Dual Wield Specialization = perRank. DEMOTED
back to (p) presumed - the honesty law outranks a growing count: Ferocity (a new
trained r5/5 capture votes B against round-3's trained A - the trained evidence
self-conflicts) and Tidal Focus (round-3's trained votes are gone from the corpus and
3 untrained votes now point B). Both need a trained mid-rank hover (r2-r4, where the
hypotheses diverge) to settle. 25 talents now carry verified rank scaling; the 5
contradictions stay held. Also noted: the harvest's two "Healing Wave mismatch" lines
are a STALE hitAudit record (2026-10-12 13:44, pre-v0.37.1 heal-rounding law) - re-run
/foresight audit in the next session to refresh it.

*Features:* DATA-overrides, QA-probe

## 0.44.2 - 2026-10-13

TAINT INCIDENT FIX + GATE (account-safety doctrine). The first live session with the
S32 trace fired two ADDON_ACTION_FORBIDDEN events (SetPreferredGamepadInteractTarget,
out of combat, talent UI closed) naming Foresight - journaled by the taint sentinel,
surfaced by the harvest; every archive before v0.44.x is taint-free. Vector: the S32
talent-frame hint was created ON PlayerSpellsFrame (an insecure region inside
Blizzard's tree) plus a psf.foresightHint key write - the one taint-isolation-law
violation in the v0.44.x window. The hint now lives on OUR UIParent-parented frame and
only ANCHORS to the talent frame (the S22a overlay pattern). GATE (incident-to-gate):
the compliance scan grows a TAINT-LAW LINT - key writes onto, or regions created on,
Blizzard-owned objects (including file-local aliases of them) go red; proven red on
the exact pre-fix lines, zero false positives across the other 42 files. Causality is
presumed, not proven (the client's taint blame is fuzzy): the law violation is gone
either way, and the next in-game session must show zero sentinel events.

*Features:* SYNERGY-highlight, QA-compliance-gate

## 0.44.1 - 2026-10-13

OPTIONS, IN THE UI (user ask): the options window now has click entry points, not just
/foresight options. A cog button sits beside the FS button on the character frame (same
reliable text-button style you liked) and on the Matrix title bar - both open the S30
settings window, both tooltip-named, combat-gated by the window itself.

*Features:* CORE-options, UI-stats-panel, UI-matrix-panel

## 0.44.0 - 2026-10-12

ACTION-BAR SYNERGY TRIGGER (S32): with the talent tree open, hold ALT (or Shift, or
off - the actionTrigger setting from S30) and hover any button on your real action
bars to light up every talent that feeds it. It is a TRANSIENT trace into the existing
focus machinery (S22a classification + dual glow + overlay dim) - it NEVER saves over
your persistent /foresight focus; on modifier release, hover end, or talent-UI close it
clears and restores your prior look exactly. The slot resolves through GetActionInfo
(Guards-routed, read-only); macro/item/unknown slots honest-skip (we only trace spells
we have data for). TAINT LAW held: we read action slots and hook GameTooltip:SetAction,
but never create, touch, or overlay an action BUTTON - all visuals stay on the talent-
tree overlays; combat-gated throughout. A one-line hint appears in the talent frame
when the trace is on. apiWatch gains GetActionInfo + the modifier keys. Selftest 266
(+2): the slot->spell resolver (spells resolve, macros/items/unknown skip) and the
transient-vs-persistent state machine (apply sets state without leaking to the saved
focus; end restores and is idempotent).

*Features:* SYNERGY-highlight, UI-mapping-panel, CORE-options, QA-verify-command,
QA-selftest-harness

## 0.43.0 - 2026-10-12

THE EXPANDED CHARACTER TAB - models + sections (S31). The FS side panel grows three
sections, each on a pure, honesty-lawed model:

- TOP OUTPUTS: your strongest buttons on your real numbers. New core/spellbook.lua
  enumerates your KNOWN spells (guarded C_SpellBook with a classic fallback, apiWatch,
  headless-empty), and Sim.topOutputs ranks by the RANKING-BASIS LAW: average NON-CRIT
  output PER USE, damage and healing ranked SEPARATELY (a healer top-3 is heals -
  roster law), the kind shown matching your primary dimension. No DPS claim (rotation
  weights are post-launch).
- THE LEDGER: where each pool comes from. PanelModel.ledgerModel attributes the live
  equipped-item scan per pool (six schools, AP/RAP, healing, regen as the labeled MP5
  view) under the RECONCILIATION LAW - a "Base + other: N" remainder ALWAYS renders,
  and an attribution exceeding your sheet prints as a (p) discrepancy (a bug detector).
  Zero pools render no row (roster-law relevance).
- THE RADAR: PanelModel.radarModel - 8 dimension axes, each normalized INDEPENDENTLY
  so the shape is per-axis fill not cross-axis magnitude (the basis line says so);
  layer 2 is the saved PLAN projection through the one plan delta path, never a goal
  vector. Ships edges-only (the mobile-binding fallback law); the spoke polygon is the
  screenshot pass.
- New reads (C_SpellBook, GetActionInfo, modifier keys, spell texture) are on the
  apiWatch drift tripwire.
- Selftest 264 (+5); existing panel tests moved to id-based section lookup.

*Features:* UI-stats-panel, MODEL-ability-outcomes, MODEL-snapshot, SIM-engine,
WHATIF-planner, QA-verify-command, QA-selftest-harness

## 0.42.0 - 2026-10-12

OPTIONS MENU (S30): a settings window, and the spine behind it. core/settings.lua
declares SETTINGS_KEYS - one validated table (type, default, validator, description per
key) that the slash commands, the GUI, and the docs all read, so a setting is one edit
everywhere. /foresight set is now generic over that table; the S27 standing branch
migrated into it. New keys: coaching (default ON; one gate in Impact.coachingLine
silences all three coaching surfaces), actionTrigger (off|alt|shift, default alt -
consumed by S32), panelAlpha (the opacity slider; /foresight matrix opacity now aliases
it so both panels read one key). ui/options_panel.lua is the house-skinned GUI (tab
column + content, checkbox/enum/slider rows built from the declared keys) - tabs render
ONLY for groups with shipped features (no Panic Advisor tab until the pillar exists),
with a wired Report-an-issue button and a combat-gated open. Every write goes through
the same validators as the slash path; a tampered settings table heals on read. Caught
and pinned a false-value read bug (the and/or idiom dropped a stored alse to the
default). Selftest 259 (+5).

*Features:* CORE-options, MODEL-stat-advisor, UI-matrix-panel, QA-selftest-harness

## 0.41.0 - 2026-10-12

CLASS ROSTER (S29, the roster-law data source): the pilot is a Shaman, so sampled
coverage hides the other classes' gaps. gen.classes (id -> name/token) now ships -
from ChrClasses when fetched (added to the fetch table list), degrading to the
CLASS_NAMES set when the table is absent so a pre-fetch run still produces a usable
roster. Resource/power type is deliberately NOT guessed offline - S31's per-class
honesty reads it live (maxMana > 0). Two gates land on it: a conversions-per-class
completeness check (every roster class must have a statConversions entry or the model
would silently mis-scale it) and the S26 loop-coverage check now enumerates from
gen.classes rather than a remembered token map. The harvest prints a per-class
coverage matrix (classic talents mapped per class) every run. Selftest 254 (+2).

*Features:* DATA-roster, DATA-pipeline-generate, QA-harvester, QA-selftest-harness

## 0.40.0 - 2026-10-12

GOAL-FIRST: ability-level goals + plan-aware gear relevance (S28). You can now set
"maximize Stormstrike" (or any decoded ability) as your gearing goal: gearGoal grows
to ability:<spellId> (validated - a goal must be judgeable, else it degrades to auto),
itemVerdict judges by the NET-SWAP effect on abilityHit under the baseline law (honest
fallback note when a swap can't be composed, never a silent wrong judge), and the
Matrix "best next points" ranks talent steps by abilityHitDelta with unit-honest
"per hit" rows. Plan goals (up to 3, /foresight plan goal <ability>) make world drops
tell you when they serve your saved plan: ONE concrete line beneath the verdict -
"Your 'Stormstrike' plan: this adds ~+3.4 per hit (p)" - never a made-up closeness
percent, never on equipped gear. Concept boundary held: focus (S22a) LIGHTS the tree,
goal JUDGES the gear - shared resolver, distinct settings. Selftest 252 (+6).

*Features:* MODEL-ability-outcomes, MODEL-impact-diff, SIM-engine, WHATIF-planner,
UI-item-tooltip, UI-matrix-panel, QA-selftest-harness

## 0.39.0 - 2026-10-12

UI DISPLAY GRAMMAR + THE STANDING TOGGLE (S27). New pure ui/display.lua: six claim
shapes (magnitude, translation, comparison, verdict with a fixed vocabulary, the
bracket-exclusive cascade, and the Gemini-ratified attribution), the five-step
honesty ladder (play-verified / datamined / crowd-verified / (p) / silence) with
weakest-tag inheritance, and THE color table - one semantic, one color. Dimension
values stay with D.display (delegation, never a second renderer). Phase b migration:
the item verdict line and the Melee-DPS-change comparison now speak the grammar;
panel/matrix/command printers and formatter deletion follow as phases c/d. And the
recorded user decision ships: archetype/standing names stay, DEFAULT ON, with
/foresight set standing on|off (validated; tamper defaults ON) respected at all four
render sites - the NAME hides, the numbers never do. Options GUI menu backlogged.
Selftest 246 (+4).

*Features:* UI-display-grammar, UI-stats-panel, UI-matrix-panel, UI-item-tooltip,
UI-playstyle-label, QA-selftest-harness

## 0.38.0 - 2026-10-12

CLASS LOOP PARITY (S26): all nine classes on the Matrix. Six new curated loops -
Rogue combo engine (with the Instant Poison per-swing line from the real imbue
decode), Hunter hawk shots, Paladin seal/judgement, Priest shadow weave, Warlock
Nightfall, Druid Omen of Clarity - every member name gate-verified against shipped
data (two Gemini names failed the gate and were substituted, never forced). Payoff
numbers come only from abilityHit; undecoded proc engines say 'proc rate not yet
decoded' instead of inventing expected values (DATA-proc-families pipeline decode
backlogged). Roster-law selftest: the full client class list must have a loop.
Selftest 242 (+3).

*Features:* DATA-loops, UI-matrix-panel, QA-selftest-harness

## 0.37.2 - 2026-10-12

THIRD RANK-RULE PROMOTION ROUND (human-reviewed, build-filtered corpus): 8 more
trained-backed lines from the inspect-pass harvest - Holy Specialization + Improved
Healing Wave = perRank; Searing Light, Improved Healing, Tidal Focus, Ferocity,
Improved Corruption (weak line now trained-confirmed) and Divine Fury = maxTotal.
19 talents now carry verified rank scaling; the 5 contradictions stay held. The
build filter confirmed the corpus was retail-clean (18 trained-backed unchanged
after scoping).

*Features:* DATA-overrides, QA-probe

## 0.37.1 - 2026-10-12

THE AUDIT PAYS OFF + THE STORY TOOLTIP (live catches #9-#12 from one harvest + two
screenshots).

- HEAL ROUNDING LAW: /foresight audit's two "mismatches" were Healing Wave - and the
  math proves the client renders HEALS round-half (raw 36.4-47.2 -> "36 to 47", raw
  68.5-83.5 -> "69 to 83") while DAMAGE keeps the widest envelope (LB 25.4-29.4 ->
  "25 to 30"). The display law is now kind-split and pinned on all three live
  observations. Audit score after the law: 7 of 8 parseable spells confirmed.
- TAINT LEAD RETIRED: the harvest showed the login shape-probe's failing
  CSI.GetTalentInfo guesses carrying "Lua Taint: Foresight" - a spec-system query
  called wrong at login can taint later protected talent actions (the "blocked"
  dialog fired on OPENING TALENTS). Those call shapes answered their question in S3
  (none-answered; C_Traits is the live path) and are now presence-only, never called.
- CONSISTENCY LAW (screenshot: verdict "+17.1%" over a bottom row "-1.2% Melee DPS"):
  for weapon hovers, the per-dimension melee row IS the weapon-aware swap number -
  one claim, one number, everywhere. The summary stays; the contradiction dies.
- THE COMBINED SPELL-POWER STAT (Cauldron Stirrer catch): "Increases damage and
  healing by up to 8" now maps as spellPower = ALL six school pools AND healing
  power (the old mapping fed damage only - heals missed it). SPELL_DAMAGE_DONE stays
  damage-only.
- "WHAT IS THIS FOR" LINES (user ask): when a swap moves caster inputs, the tooltip
  names YOUR abilities in their units - "With this: Lightning Bolt +4 per hit,
  Healing Wave +3 per cast (p)" (best known damage spell + heal, net of the swap,
  baseline law intact, max two lines, in-game only).
- ITEM_MOD_DAMAGE_PER_SECOND_SHORT (x1889 in the journal!) maps as display-only
  weaponDps - the swap compare stays the DPS judge. Resistance keys remain journaled
  (deferred: no resistance nodes yet).
- HARVEST CROSS-FORK SCOPING: the parent-dir glob swept the RETAIL install's
  SavedVariables into the Forever harvest. find_savedvars now accepts install roots,
  and aggregation BUILD-FILTERS archives (foreign-build archives excluded + counted) -
  fork corpora can never mix again.
- Selftest 239 (+3): kind-split rendering pinned on the live numbers; spellPower
  feeds six pools + healing; melee-row consistency.

*Features:* MODEL-ability-outcomes, UI-item-tooltip, MODEL-loadout-whatif,
DATA-formula-registry, QA-probe, QA-harvester, QA-selftest-harness

## 0.37.0 - 2026-10-12

SCHOOL DAMAGE POOLS (S25, the beta-sensitive cut of the S25-S28 handoff): +Frost
means frost. The snapshot read all six GetSpellBonusDamage schools and kept only the
max; +Frost gear was invisible to frost spells and school item keys journaled as
unmapped.

- Snapshot RETAINS all six school totals (stats.schoolDamage, guarded, headless-zero)
  plus the one-source school maps (Snapshot.SCHOOLS / SCHOOL_MASKS / schoolPoolName).
  Pool law tagged in the registry (F.schoolPoolLaw, classic-presumed:
  GetSpellBonusDamage(school) = generic + school-specific combined).
- Graph: six stat.school.* nodes; stat.spellDamage becomes the MAX formula node so
  every existing consumer (spellcasting lens, tooltips, conversions) keeps reading
  the same id. ONE folding law: generic spell-damage deltas (item spellDamage,
  statConvert outputs, plan/stat what-ifs) feed ALL SIX pools; school-specific
  deltas feed exactly one; FLAT schoolDamage ops ("+15 Frost spell damage"), which
  previously had no node at all, now fold into their pool.
- abilityHit draws a damage spell's power from ITS school pool (mask -> pool via the
  one-source map); physical/multi-school/unknown falls back to the generic max -
  honest degrade, never a guess. The frost != best fixture is selftest-pinned: a
  Fireball on an 80-frost/10-fire caster now composes with 10, not 80.
- Item keys: the ITEM_MOD_<SCHOOL>_SPELL_DAMAGE family maps by pattern into
  school.<name> stats (display names, stat order, PLAN_STATS all first-class); the
  unknown-key journal remains the tripwire for any key shape Forever actually emits.
- /foresight verify prints the six pools - the one-glance in-game check against the
  character sheet's own breakdown (do this + one frost-gear hover before 10-21).
- Selftest 236 (+7): legacy-fixture seeding, generic-feeds-six, school-feeds-one,
  frost != best abilityHit, mask-map edges (physical/multi -> nil), item school keys,
  data-driven flat-school-op fold.

*Features:* MODEL-snapshot, MODEL-loadout-whatif, MODEL-ability-outcomes,
UI-item-tooltip, DATA-formula-registry, WHATIF-planner, QA-verify-command,
QA-selftest-harness

## 0.36.0 - 2026-10-12

THE MODULAR SPLIT PASS + THE SUMMARY DISPLAY LAW (S24 kickoff + live catch #8).

- ARCHITECTURE AUDIT (docs/ARCHITECTURE-AUDIT-2026-10-12.md): measured, not asserted
  - the _G census proves the ENTIRE engine layer (graph, model, data structures,
  pure UI models) has zero client-API coupling; all coupling concentrates in 8
  adapter/surface files. Full data-element inventory (every generated table shape,
  formula registry, SavedVariables, pipeline artifacts) + the modularization action
  list.
- RETAIL FORK HANDOFF (docs/RETAIL-FORK-HANDOFF.md): the program to validate the
  calculation engine on live RETAIL (fully-known data) before 2026-11-04 - fork
  procedure, what retail CAN validate (decode laws, composition, display envelope,
  audit loop, plumbing, harness) vs what must NEVER port back (formula VALUES,
  data/, loops), the in-game validation protocol, and the port-back law
  (engine/pipeline cherry-picks only, gate green on both forks).
- `core/client.lua`: the ONE item-API namespacing swap point extracted (C_Item-first
  resolvers); tooltips + snapshot delegate - a fork or client migration edits one
  file.
- SUMMARY DISPLAY LAW (user catch: the Dimensions summary mixed real units with raw
  indices - "Melee DPS 15.4 DPS" next to "Ranged DPS 102.6" read as broken):
  `D.display` is now the one renderer - real units where they exist (15.4 DPS, 467
  EHP, 672/min, 100%), "+X.X% vs base" for the 100-floor output indices
  (spellcasting/ranged/healing), survivability stays the labeled composite. Used by
  the FS panel dimensions, Matrix bars; what-if lines show before -> after only for
  real-unit lenses.
- Selftest 229 (+2): the display law string-for-string; HM.Client nil-safe headless.

*Features:* CORE-client, GRAPH-dimensions, UI-stats-panel, UI-matrix-panel,
MODEL-stat-advisor, QA-selftest-harness

## 0.35.0 - 2026-10-12

THE GETITEMINFO AMBUSH + THE PANEL CLEANUP + TWO PERMANENT TRIPWIRES. Both user
screenshots (equipped axe claiming "+2.8 (added)", bag axe with no weapon compare and
no why-line) trace to ONE root cause: the classic GetItemInfo GLOBAL is absent on
Forever's 12.x client - C_Item is the canonical home (the same migration pattern as
talents, and the codebase had already shimmed GetItemStats but missed GetItemInfo).
Every equip-location lookup silently returned nil, disabling baseline mode, the
equipped compare, AND the weapon swap at once.

- FIX: C_Item-first resolvers for GetItemInfo/GetItemInfoInstant in tooltips.lua and
  snapshot.lua (weaponType read included) - all bare-global call sites converted.
- PANEL FIXES (the "what-if / future build need fixing" ask): wide rows now set
  SetWordWrap(true) + unlimited lines EXPLICITLY (the 12.x client was ellipsizing
  instead of wrapping); what-if lines humanized and shortened ("Melee DPS +3.3%
  (27.4 -> 28.3 DPS)" instead of raw index soup; "Survivability +1.9%" instead of
  "survivability index 1676.4 -> ..."); and lens VALUES route through the ONE human
  transform - Melee DPS displays as real DPS (score/10) on the FS panel dimensions
  AND the Matrix bars, so the number finally relates to your weapon.
- API DRIFT WATCHLIST (user binding: "a compare to what may change so we can quickly
  change these values"): ~40 API paths the addon depends on (legacy globals + C_
  namespaces) presence-probed at every login, journaled, surfaced by the harvest with
  absent-list AND a drift diff vs the previous harvest (collected/api_watch_last.json)
  - at live launch, a moved API is a printed report, never a silent outage.
- /foresight report [note] (user binding: one-click issue submission): bundles
  version/build/level/class/main-hand/stats/last-tooltip context, takes a screenshot
  via the official Screenshot() API, journals (capped 20, self-initializing store) -
  the harvest prints pending USER REPORTS for review after the next logout/reload.
  The clickable button form is groomed with the UI skill-picker backlog item.
- Selftest 227 (+2): dotted-path watchlist probe; report journaling round-trip
  (residue-free).

*Features:* UI-item-tooltip, MODEL-snapshot, UI-stats-panel, GRAPH-dimensions,
MODEL-stat-advisor, QA-verify-command, QA-collector, QA-harvester,
QA-selftest-harness

## 0.34.3 - 2026-10-12

ITEM IDENTITY FIX (live catch: the EQUIPPED weapon still claimed "+2.8" after a full
relog). Nothing was cached - the equipped-detection compared raw link STRINGS, and
WoW links carry volatile tail fields (linkLevel/context) that differ between a
paper-doll hover and GetInventoryItemLink for the SAME physical item, so baseline
mode silently never fired.

- `Tooltips.itemKey`: stable identity = the first 8 link payload fields
  (itemID:enchant:gems:suffix:uniqueID); the volatile tail is context, not identity.
  All three compare sites now use it: equipped-self detection (baseline mode), the
  weapon-swap same-item check, and the equipped-stats compare slot skip.
- Selftest 225 (+1): same item across differing tails -> same key; a different COPY
  (uniqueID) -> different key; garbage -> nil.
- For the record: tooltip blocks are recomputed on every hover - no session caching
  exists to go stale; logout/login fully reloads the addon from disk.

*Features:* UI-item-tooltip, QA-selftest-harness

## 0.34.2 - 2026-10-12

COMPOSE, DON'T DUPLICATE (user binding): the game already prints the component diffs
(-4.9 damage per second, +10 Attack Power) - Foresight's job is putting them together
and explaining the character impact. The weapon block is now two rows:

- "Melee DPS change: 33.1 -> 28.9 (-4.2 DPS, -13%)" - from, to, absolute net and
  percent, red on a loss.
- "= weapon -4.9 DPS; its stats are worth +10 AP = +0.7 DPS (14 AP = 1 DPS for you
  (p))" - the decomposition: the weapon term plus the stat bundle's AP-equivalent
  term sum EXACTLY to the net (selftest-pinned identity), with the AP law stated so
  a Shaman knows what Attack Power does. No-stat-difference weapons say so. The
  per-swing row (duplicative) is retired.
- Direction flip after equipping is confirmed automatic: everything nets vs the
  current main hand, so the better item in the bag reads positive with the same
  explanation.
- Selftest 224 (updated): decomposition sums to the net; explanation + AP law + loss
  color render; why-line and non-weapon silence unchanged.

*Features:* UI-item-tooltip, SIM-engine, QA-selftest-harness

## 0.34.1 - 2026-10-12

WEAPON COMPARE: FROM -> TO, AND NEVER SILENT. The bag-vs-equipped weapon readout
still looked stat-only in live play - meaning the hidden tooltip scan was failing
quietly and the compare degraded to identical-looking stat rows. Three changes:

- The hovered weapon's damage/speed now parse from the VISIBLE tooltip's own lines
  first (both text columns) - no hidden-scan round trip to fail; the hidden frame
  remains only for the EQUIPPED side.
- The readout is the user's framing: "Melee DPS change: 33.1 -> 24.0 (-27%)" -
  from value, to value, red on a loss, green on a gain - with the per-swing from ->
  to beneath it and the AP folded stated explicitly.
- HONESTY ON FAILURE: a weapon hover that cannot be compared now says why ("couldn't
  read this weapon's damage line" / "...your equipped weapon's..." / "no main-hand
  weapon equipped") in grey instead of silently showing stat-only rows that look the
  same for every weapon.
- Selftest 224 (updated): downgrade direction reads negative with the loss color,
  from->to rows render, the why-line renders, stat-less non-weapons still show
  nothing.

*Features:* UI-item-tooltip, SIM-engine, QA-selftest-harness

## 0.34.0 - 2026-10-12

THE MELEE LENS TELLS THE TRUTH + TOTEM BUFF CHAINS (live catches #6 and the
Strength-of-Earth ask).

- MELEE LENS FIX: the FS-tab Melee DPS read 47.9 with an 11.9-DPS weapon (sheet
  82-101) and 54 with a 7-DPS fast weapon - INVERTED, because the old index was
  (100 + AP-term) / swing time: weapon damage wasn't in the formula at all and
  faster always won. The lens now rides a new mech.whiteDps graph node - your real
  sheet range per hasted swing, marginal what-if AP folded by the one substitution
  law - so score/10 = your actual white DPS including crit, and a better weapon
  ALWAYS scores higher (inversion selftest-gated with the live numbers). rangedDps
  keeps the old shape for now (no ranged weapon range in the snapshot - noted).
- TOTEM BUFF CHASE (user ask: "7 Strength is X AP is Y DPS - short and simple"):
  "X Totem" summons a creature whose aura is the spell named "X"; the creature hop
  isn't in DB2 tables we ship, so generate.py pairs them by NAME at the SAME
  SpellLevel (rank-exact: totem 8075 L10 <-> buff 8076 L10). 17 totems decoded;
  grants land on the cast spell. The spell tooltip now renders the chain on the
  button that drops it: "Its buff gives you: +7 Strength" -> "+14 Attack Power,
  ~+1.3 damage per swing" via statImpactDetail (the ONE stat-chain path); non-stat
  grants use the shared describeOp line; no match = no claim.
- Confirmed working as designed (user observation): dropping Strength of Earth
  raises the FS-tab melee number while SHRINKING the weapon tooltip's marginal
  impact - the baseline law doing its job (the buff grew your base).
- Selftest 224 (+3): lens inversion gate with the live weapon pair + exact
  whiteDps-x10 formula check; totem grant decode rank-alignment gate (r1 +7 via
  8076, r2 +14 via 8162); the tooltip chain render.

*Features:* GRAPH-dimensions, MODEL-loadout-whatif, DATA-generated-tables,
UI-spell-tooltip, QA-selftest-harness

## 0.33.2 - 2026-10-12

TAINT ISOLATION HARDENING. A live "Foresight has been blocked from an action only
available to the Blizzard UI" dialog fired in-game (no taint.log enabled, exact
function unknown; the auto-verify probe is exonerated - it presence-checks protected
APIs without calling them). Most likely vector: our glow/dim overlays were PARENTED
INTO Blizzard's talent-button tree while the player spent talent points (protected
config operations). Account-safety doctrine says fix the class, not debate the
instance:

- TAINT ISOLATION LAW: all highlight/dim overlays now live on our OWN layer
  (ForesightHighlightLayer on UIParent) and merely ANCHOR to the node buttons -
  Foresight no longer parents any frame into any Blizzard tree. The tooltip
  injected-once flag moved off the GameTooltip/ItemRefTooltip objects into a
  weak-keyed local table. Net state: Foresight writes NO key onto any Blizzard
  object and inserts NO frame into Blizzard's hierarchy, anywhere.
- COMBAT GATES: apply/applyAbility and the talent-UI OnShow reapply timer all no-op
  during InCombatLockdown - the talent UI is never enumerated or decorated in combat.
- TAINT SENTINEL: ADDON_ACTION_BLOCKED/ADDON_ACTION_FORBIDDEN listener journals the
  exact blocked function + context (talent UI open? in combat?) to SavedVariables
  when the client names Foresight, prints one chat notice, and the harvest surfaces
  it prominently - the next occurrence self-reports instead of being a dialog
  screenshot.

*Features:* SYNERGY-highlight, UI-talent-tooltip, UI-item-tooltip, UI-spell-tooltip,
QA-collector, QA-harvester

## 0.33.1 - 2026-10-12

THE BASELINE LAW (live catches #4 and #5, same principle, user-stated): "once it's on
your character it's the new base." Two violations fixed:

- EQUIPPED = BASELINE: hovering an item you are WEARING no longer claims any gain -
  its stats are already inside every number, so re-adding them double-counts. The
  block switches to baseline mode: header "equipped - your baseline", no verdict, no
  % lines, no standing-shift/swap claims; stats render as "Giving you:" with the
  derived chain in absolute units (the contribution).
- SWAP-RELATIVE DELTAS: when you wear something comparable, every number on a hover
  now nets the swap instead of adding to the base - the derived chain subtracts the
  equipped item's bundle before adding the hovered one (a +4 AP weapon while wearing
  +10 AP reads "-6 Attack Power, ~-1.1 damage per swing"), and the per-dimension
  block shows compareItems' NET rows tagged "(vs equipped)" instead of add-marginals
  (the old weapon no longer shows "+melee damage" while a better one is equipped).
  Items with no equipped counterpart keep the add-marginal view with the "(added)"
  verdict tag.
- Groomed (user ask): in-UI skill picker for focus mode - click/search a known
  ability instead of typing /foresight focus; rides the existing focus plumbing
  (backlog).
- Selftest 221 (+2): equipped-baseline (no verdict/% on worn gear; normal path
  unchanged), swap-relative negativity (worse item reads negative + Downgrade).

*Features:* UI-item-tooltip, MODEL-impact-diff, QA-selftest-harness

## 0.33.0 - 2026-10-12

STAT COVERAGE FOR ALL TYPES + THE SELF-AUDIT (prevalidation so the pilot doesn't
eyeball ability-by-ability).

- ITEM STAT COVERAGE: +Mana, +Health and Armor now map into the model (all were
  already graph nodes - maxMana/maxHealth/armor - so pools, tank and sustain lenses
  move with them; spell power was already mapped both key variants). And the FAILURE
  CLASS itself is closed: `mapItemStats` now returns the keys it could NOT map and
  every hover journals them (capped counts) - the harvest prints "UNMAPPED item stat
  keys seen live" so a Forever-specific key can never be silently dropped the way
  flat AP was. Deliberately deferred (not dropped): crit/haste/hit RATINGS, pending
  a rating-conversion law.
- /foresight audit: scans the GAME'S OWN rendered tooltip for every known decoded
  damage/heal spell (hidden scan frame, SetSpellByID, display-only) and verdicts
  each against our base envelope AND our gear-composed envelope - "match with gear" /
  "match base only (tooltip ignores gear)" / "mismatch" (printed with numbers).
  One command replaces per-ability eyeballing, completes the S19 verification
  criterion at scale, and settles empirically whether Forever folds gear bonuses
  into tooltip numbers. Results journal to SavedVariables; the harvest prints the
  tally + every mismatch.
- docs/VALIDATION-1PAGER.md: the external-reviewer micro-check brief (impact chains,
  laws + confidence, verification machinery, 8 adversarial questions with the
  cite-file:line / "not verified" rule).
- Selftest 219 (+2): mapper coverage incl. unknown-key surfacing; spell-range parser
  (damage/heal/commas/nil-degrade).

*Features:* UI-item-tooltip, QA-probe, QA-harvester, QA-selftest-harness

## 0.32.0 - 2026-10-12

WEAPON-SWAP HONESTY (S23, live catch #3): an 18-27 weapon vs a 34-52 weapon showed
"+4.7% Melee DPS" - the stat bundle's contribution only, because a weapon's own damage
range was never part of the compare. The verdict now counts the thing the weapon IS.

- `Sim.weaponSwap` (pure): white DPS = baseAvg/speed + AP/14 (the one AP law), both
  weapons' BASE ranges scanned off their rendered tooltips (never UnitDamage - it
  already folds AP), and `Sim.apFromStats` nets BOTH items' AP-equivalent stats
  (flat AP + Str/Agi through statConversions) into the swap.
- The ONE `itemVerdict` judge gains the swap term: for a MELEE gearing goal the
  white-DPS swap pct replaces the stat-only lens pct; other goals keep the lens math.
  A stat-less weapon now still gets judged - its damage range IS the item (the S20
  user binding, honored: count everything the item brings).
- Tooltip renders the full A->B beneath the verdict: "Weapon swap: ~43 -> ~61 per
  swing, ~15.1 -> ~23.7 white DPS (+57%) vs your main hand (p)". Scans reuse the
  house ForesightScanTooltip (one hidden frame, both text columns); pure parser
  skips bonus-damage lines and handles comma numbers; nil-degrades on empty main
  hand / unscannable / hovering your own weapon.
- CAPTURE NO-DOWNGRADE LAW: a trained talent-tooltip capture (rank known) is ground
  truth and is never overwritten by a later untrained hover - today's harvest showed
  Deflection's trained capture degraded to a weak untrained vote after a re-hover.
  Selftest-pinned.
- SECOND RANK-RULE PROMOTION ROUND (human-reviewed, same trained-capture standard as
  round one): Improved Revenge/Malice/Ruthlessness/Shield Specialization = maxTotal;
  Lethality/Nature's Focus/Naturalist = perRank. Corpus now 300 captured tooltips,
  227 voting, 129 decided, 10 trained-backed; 5 contradictions held (4 weak
  untrained splits + Destructive Reach's trained split).
- Known limits (stated, not hidden): main-hand compare only (offhand/ranged later);
  crit/proc stats don't enter the swap pct; offline damage ranges need the
  ItemDamage* tables (deferred with DATA-items).
- Selftest 217 (+5).

*Features:* UI-item-tooltip, SIM-engine, MODEL-impact-diff, DATA-overrides, QA-probe,
QA-selftest-harness

## 0.31.4 - 2026-10-12

LIVE CATCH #2 (auction-house pass): a "+10 Attack Power" item showed NO melee impact
while a "+3 Strength" item of the same slot showed the full chain - so the one
question the tooltip exists to answer ("which do I buy?") was unanswerable. Root
cause: flat Attack Power was missing from the item stat map; the model itself
(stat.attackPower graph node, chain explainer, verdict) handles it generically.

- ITEM_MOD_ATTACK_POWER_SHORT and ITEM_MOD_RANGED_ATTACK_POWER_SHORT now map into
  the pipeline: "+10 Attack Power" renders the derived chain ("+10 Attack Power ->
  ~+1.9 damage per main-hand swing"), moves the dimension deltas, joins the
  vs-equipped compare, and the verdict judges it - a +10 AP item correctly beats a
  +3 Str item (= +6 AP for a Shaman) for Melee DPS.
- Incident-to-gate: a selftest pins the exact buy question (mapping, chain line,
  +10 AP > +3 Str on the melee lens, head-to-head verdict = upgrade).
- Gear RATINGS (crit/haste/hit) remain honestly unmapped until the model converts
  ratings; AP is a direct stat, not a rating.
- Selftest 212 (+1).

*Features:* UI-item-tooltip, MODEL-impact-diff, QA-selftest-harness

## 0.31.3 - 2026-10-12

FIRST RANK-RULE PROMOTIONS (S21 operational step, human-reviewed). The post-reload
harvest grew the captured-tooltip corpus to 151 nodes / 117 voting / 67 decided, and
the four TRAINED-backed lines (Blizzard's own rendered text at a known rank - ground
truth, not statistical votes) moved from rank_rules_draft.lua into
overrides.rankRules:

- Improved Frostbolt (37) = perRank (inspected mage, r4/5 text)
- Deflection (130) = perRank
- Thundering Strikes (613) = perRank (pilot shaman, r2/5)
- Ancestral Knowledge (614) = maxTotal (pilot shaman, r1/5)

These four now scale by their verified rule through every value path and drop the
"(p) rank rule" mark (green "rank rule crowd-verified" header). HELD: the 63 weak
untrained-r1 lines (need trained captures) and Destructive Reach (964, trained votes
split 1-1 - contradiction surfaced, never averaged). Also in this harvest: Oil of
Olaf armor +50 re-confirmed (n=10); Goretusk Liver Pie +1-vs-+3 Strength mismatch
persists (n=2, suspected level-scaled Well-Fed - still needs multi-level
observations).

*Features:* DATA-overrides, QA-probe, QA-harvester

## 0.31.2 - 2026-10-12

FIRST LIVE VERIFICATION of the S19 decode - and its first correction. In-game
Lightning Bolt r2 (level-12 Shaman, Valley of Trials): the decoded base (bp 27 +
0.1/level above 8), the level clamp, and the datamined-coefficient header all
CONFIRMED against the rendered tooltip. One mismatch: the game shows "25 to 30"
where our round-half printed "25-29" (raw range 25.44-29.36).

- Correction: Blizzard renders the WIDEST integer envelope - floor the min, ceil
  the max (the tooltip never understates the roll). `F.spellBaseDamage.display`
  now encodes that law with a float-noise epsilon (Fireball r1's stored variance
  puts the raw max at 22.0000001; naive ceil would invent 23). All three display
  surfaces (spell tooltip lead line, /foresight hit, Shatter loop claims) route
  through it; raw floats for composition are unchanged.
- Incident-to-gate: a selftest now pins LB r2 @ L12 -> 25-30 AND Fireball r1 @ L1
  -> 14-22 through the display law, so neither the envelope nor the epsilon can
  regress silently.
- Verification ledger: 1 of >= 3 abilities confirmed before beta close 2026-10-21.
  The law keeps (p) until the remaining passes land.
- Selftest 211 (+1).

*Features:* MODEL-ability-outcomes, DATA-formula-registry, QA-selftest-harness

## 0.31.1 - 2026-10-12

LUA 5.1 DIALECT LINT (incident-to-gate). An external adversarial validation pass
(Gemini, against the 7 validation questions) confirmed the v0.31.0 architecture but
exposed one unguarded failure class: the headless harness runs NEWER Lua, which
silently ACCEPTS 5.2+/5.3+ constructs (goto, ::labels::, `//` integer division,
bitwise ops) that the 5.1 game client rejects - so such code would pass every test
and then fail to load in game. The same session's %d-on-float catch proved dialect
drift is a live hazard in the other direction.

- check_compliance.py gains `dialect_scan()`: strings and comments are scrubbed
  first (newlines preserved; WoW color codes and URLs never false-positive), then
  any 5.2+ construct reds the ship gate with file:line. Proven green on all 38
  shipped files and red on a planted probe.
- Validation-report corrections recorded (Gemini's verdicts stand where our gates
  back them; its proofs drift): modern SpellEffect has NO EffectDieSides (variance
  lives in the Variance column - the exact reason the S19 decode exists); highlight
  overlays parent to the node buttons ABOVE them, not below; harvest DoS hardening
  (wall-clock timeout, cycle detection) is NOT shipped - only the 20MB size cap is;
  it remains the open audit P1 gating S13, as SPRINTS records.

*Features:* QA-compliance-gate

## 0.31.0 - 2026-10-12

SKILL-CENTRIC MATRIX + PATHWAY ROWS (S22): pick one ability and the whole addon
orients around it - the talent tree lights its modifiers by CLASS, and the Matrix
draws the cascade from raw stat to the number the button actually hits for.

- CLASSIFIED REVERSE LOOKUP (S22a): `Mapping.classifiedForSpell` buckets an ability's
  modifiers into direct (ops whose affected edges name it), school (% school-damage
  ops matching its school mask), and statFeeders (character-level ops whose LEVERS
  feed its scaling input - AP/crit + conversion-gated Str/Agi for weapon instants,
  spell damage/healing/crit + Int-per-spell-crit for casters). Rides Levers.of and
  the statConversions gates - no second stat-chain walker; priority-deduped; nil for
  unknown abilities.
- DUAL GLOW + THE OVERLAY-DIM LAW: direct modifiers glow GOLD SOLID, indirect ones
  pulse BLUE, and every other node dims under our own dark overlay texture - zero
  Blizzard-frame mutation (v0.27.0's SetAlpha dim is REPLACED; same taint discipline
  as the glow). Name-scan fallback stays glow-only (honest degrade).
- `/foresight focus <ability|clear>`: persistent skill-centric mode (validated saved
  value; outranks the synergy theme on talent-UI open). The Matrix insight area gains
  a Focused-skill block listing the three classes.
- PATHWAY CHIP ROW (S22b): `PanelModel.pathwayModel` visualizes the cascade from
  EXISTING computed data - "[+10 Strength] -> [+20 Attack Power] -> [+3.7 per swing]
  -> [+3.4 Stormstrike per hit] (p)" - probe stat through the built graph to the S19
  abilityHit endpoint. Every link must have actually computed (nil-degrade per link,
  never an invented middle step); (p) propagates; rows WRAP at low resolution (the
  mobile binding), never truncate. Coexists with the v0.27.0 "Best next points" rows.
- CORRECTNESS FIX surfaced by the pathway tests: abilityHit's weapon branch now
  subtracts the SNAPSHOT AP term (what UnitDamage actually contains) and folds the
  graph's what-if AP back in - normalized at normalized speed, non-normalized at
  actual speed (marginal-only). What-if AP gains now move weapon hits correctly;
  live-loadout numbers are unchanged by construction.
- Selftest 210 (+8): bucket fixtures (direct/school/feeder + disjointness), unknown ->
  nil, dual selector sets, weapon cascade consistency vs abilityHit, caster chain =
  probe x coefficient, missing-endpoint nil-degrade, focus/matrix passthrough.

*Features:* UI-mapping-panel, SYNERGY-highlight, UI-matrix-panel,
MODEL-ability-outcomes, QA-selftest-harness

## 0.30.0 - 2026-10-12

STAT COACHING, DERIVED NEVER SCRIPTED (S20): when a stat does nothing for your focus
by MECHANISM, Foresight explains why - with live numbers - and never argues with the
item verdict. USER BINDING honored: math-derived, never anti-flexibility.

- `Impact.coachingLine`: fires only when the focus leader carries a real marginal, a
  ranked stat sits under the dead gate (relative to the leader - crit leaks a little
  of a dead stat into the melee lens, so absolute-zero would never fire), AND a
  statConversions ZERO confirms the mechanism (SHAMAN apPerAgi == 0 names it:
  "Agility adds no Attack Power for a Shaman (p) - it only adds crit (+0.11%/pt).
  Strength carries your Melee DPS (+0.45%/pt)."). The crit number is read off the
  built graph (the same live derivation the model folds), the dimension numbers are
  rankStats marginals - no per-class string registry anywhere (anti-registry
  selftest: mutate the conversion table and the line moves/vanishes).
- Surfaces: `/foresight advisor` (after the priority sentence), the panel "Stat value
  (per +1)" footer row, and item tooltips - attribution ONLY when the hovered item's
  largest stat is the dead stat, placed beneath the verdict headline, which is never
  altered or suppressed ("its other stats carry this - the Agility only adds crit
  for you (p)").
- Max ONE line per surface, threshold constants documented as display gates.
- Selftest 202 (+5): mechanism line fires on the melee-Shaman fixture, no line for a
  caster's Intellect, anti-registry numbers-move, item dominance gating, verdict
  unchanged and above the attribution.

*Features:* MODEL-stat-advisor, UI-item-tooltip, UI-stats-panel, QA-selftest-harness

## 0.29.0 - 2026-10-12

RANK-RULE TRUTH (S21): decode first, vote second. Where classic talents carry per-rank
spell IDs with real effect rows, the true per-rank values are now datamined directly -
no rule, no guess, no (p).

- PIPELINE: for every multi-rank talent whose rank spells ALL carry SpellEffect rows
  (44 candidates this build), ops are matched across ranks by signature (kind +
  property + school/stat + affected set) and gain a datamined `values = {v1..vMax}`
  array - 31 talents decoded, 13 skipped on op misalignment (printed count, honest
  degrade to the rule path). The arrays bridge onto classic-overlap trait nodes (the
  definition spell is one of the talent's rank spells), so the LIVE C_Traits what-if
  path sees them too. `talentsWithRankValues` lands in build.lua counts.
- RESOLUTION ORDER: `F.talentRankValueFor` is still the ONE path, now (1) op.values
  [rank] datamined -> (2) overrides.rankRules crowd-verified -> (3) global presumed
  rule. `rankRuleMark` returns "" for datamined ops too; the talent tooltip header
  reads "rank values datamined". loadout/impact/tooltips/sim all pass op.values
  through - no second math path anywhere.
- KNOCK-ON: S19 ability-hit talent-mod portions drop their (p) automatically wherever
  values arrays landed; the remaining 300 rank-1-only talents keep the crowd pipeline
  (harvest voting -> rank_rules_draft.lua -> human-reviewed overrides) as before.
- Selftest 197 (+6): counts gate, maxRank-length gate, exact per-rank resolution,
  values > override > default order, (p) drop + fallback, trait-bridge gate.

*Features:* DATA-pipeline-generate, DATA-formula-registry, DATA-generated-tables,
MODEL-loadout-whatif, UI-talent-tooltip, QA-selftest-harness

## 0.28.0 - 2026-10-12

MODEL-ABILITY-OUTCOMES (S19): the translator now covers the thing you actually press -
"Fireball hits for ~141-156 with your gear", composed from decoded client data and your
live numbers, never invented.

- PIPELINE DECODE: generate.py now reads each shipped spell's SpellEffect rows into
  `dmg`/`heal` {base, var, lvl, maxLvl, coef}, `wpn` {pct, flat, norm} and `dotTick`
  (modern layout: EffectBasePointsF +/- Variance/2, EffectBonusCoefficient only from
  Effect 2/10 rows, EffectRealPointsPerLevel clamped by SpellLevels.MaxLevel; baseLevel
  emitted where it diverges). 509 damage / 158 weapon / 145 heal spells; counts land in
  build.lua so regressions show in the diff; multi-row spells first-row-win with a
  printed count. Cross-checked vs classic ground truth: Fireball r1 18+/-22% -> 14-22,
  Heroic Strike r8 flat 138, Backstab 150% normalized, coefficient 0.429.
- FORMULA LAWS: `F.spellBaseDamage` (min/max + level term, datamined-presumed) and
  `F.critMultiplier` (melee 2x / spell 1.5x framing constants, classic-presumed) join
  the registry - no game math inlined anywhere.
- SIM TIER: pure `Sim.abilityHit` (spell/heal via base + power x coefficient; weapon
  instants via the normalization SUBSTITUTION on your live weapon range - UnitDamage's
  AP term swapped from actual to normalized speed, identity selftest-pinned) +
  `Sim.abilityHitDelta` (before/after of one rank change) + level-capped rank resolver.
  Selected talents' damage spellmods fold via the generated affected edges through the
  ONE rank rule; every what-if delta flows in through the one graph build.
- SURFACES: spell tooltip LEADS with the absolute line (+ crit framing, datamined-
  coefficient header upgrade, weapon abilities honestly suppress the spell-power
  translation); talent hover appends before->after ability deltas (<=3, trainable
  ranks); Shatter loop claims level-capped Frostbolt/Ice Lance numbers (fallback
  retained); `/foresight hit <ability>` prints the whole composition - the in-game
  verification lever for the beta window.
- S19's talent-mod portions keep the (p) wherever the rank rule is unverified; the S21
  per-rank decode shrinks those marks next.
- Fixed a latent Lua-dialect hazard the new degrade test exposed: the chain-cast OOM
  line formatted fractional seconds with %d (fine on the client's 5.1, an error on
  newer Lua) - now rounds explicitly.
- Selftest 191 (+14), incl. five decode data gates vs classic values.

*Features:* MODEL-ability-outcomes, DATA-generated-tables, DATA-formula-registry,
SIM-engine, UI-spell-tooltip, UI-talent-tooltip, DATA-loops, QA-selftest-harness

## 0.27.0 - 2026-10-12

PER-TALENT RANK RULES + SKILL-CENTRIC MODE + MATRIX PATHWAYS (the three groomed asks).

- PER-TALENT RANK RULE (S11): Forever re-authored talent values talent-by-talent, so
  the scaling hypothesis is now resolved per talent. `overrides.rankRules[talentId] =
  "maxTotal"|"perRank"`, consulted by new `formulas.talentRankValueFor` through EVERY
  value path (loadout op folding incl. trait-node bridging, talent summaries, tooltip
  next-point math). A verified talent drops its "(p)" - the tooltip header turns green
  "rank rule crowd-verified". Harvest drafts the table: per-talent vote tallies
  (trained authoritative, unanimous untrained = weak + flagged), contradictions
  surfaced never averaged -> `collected/rank_rules_draft.lua` (human review, never
  auto-applied). First real run: 108 talents voted, 62 decided (4 trained-backed),
  1 contradicted. Gate-covered end to end.
- SKILL-CENTRIC MODE (S7b): `/foresight affects <ability> show` - the talent tree
  DIMS and the ability's modifier nodes glow (impact map -> tree nodes; enumerator
  path dims, name-scan fallback glows only - honest degrade; alphas restored on
  clear/close). Transient by design.
- MATRIX PATHWAYS: the Matrix panel now shows "Best next points - <your goal>" - the
  top 4 unspent talent steps ranked by marginal goal impact. Computed only on talent
  changes (cached; one evaluate per open node is too heavy for aura ticks).
- Selftest 177 (+7). Pipeline selfcheck extended (per-talent verdict + draft render).

*Features:* QA-probe, QA-harvester, DATA-overrides, MODEL-loadout-whatif,
UI-talent-tooltip, SYNERGY-highlight, UI-matrix-panel, QA-selftest-harness

## 0.26.0 - 2026-10-12

THE FORESIGHT MATRIX (S7b renderer): the class-ecology dashboard from the user's
mockup (`mockups/foresight-matrix-2026-10-12.html`), WoW-native and user-modifiable.

- NEW `ui/matrix_panel.lua` + pure `PanelModel.matrixModel`: character header with the
  class-colored STANDING BADGE ("PRIMAL HYBRID"), dimension BARS, and the class's
  Enabler -> Engine -> Payoff ecosystem cards (blue/yellow/green accent strips) with
  the actionable-insight box fed by the loop's live computed lines.
- HONEST BARS (the fill-basis decision, recorded in S7b): each bar fills RELATIVE
  WITHIN ITS GROUP (strongest output lens = full; defense/economy lenses scale in
  their own group) and the basis is printed on the panel - never fake absolutes.
- MODIFIABLE baseline: `/foresight matrix opacity <0.2-1.0>` (validated via pure
  `normalizeOpacity` - garbage falls back to 0.92), draggable with per-character
  validated saved position, `/foresight matrix reset`. Title click cycles the active
  loop (the mockup's goal dropdown, taint-free).
- Live refresh on the debounced gear/stats/talents/buffs event set; house code-drawn
  skin (no art assets); close button; `/foresight matrix` toggles.
- Stale-file check now expects Sim + MatrixPanel (a /reload can't load newly added
  TOC files - the check tells the player to restart).
- Selftest 170 (+5: opacity validation, standing badge + basis honesty, within-group
  fills, tagged eco cards, garbage loop-id fallback).

*Features:* UI-matrix-panel, UI-mapping-panel, DATA-loops, SIM-engine, QA-selftest-harness

## 0.25.1 - 2026-10-12

Captured talent tooltips now VOTE (the user's in-game scans become rank-rule evidence).

- harvest.py `probe_from_tooltips`: parses the "Rank N/M" line off every captured
  tooltip (recovers ranks on INSPECTED players' trees, where the journal field can't),
  strips chrome (the rank line + beta "Press F6" footer would pollute number
  extraction), and feeds the real descriptions into the existing rank-rule voting.
  Gate-covered in analyze_selfcheck (rank parse + chrome strip + identical vote).
- First live run over the 141-node capture (own Shaman tree + inspected Orgrimmar
  players): trained votes A=2 B=4 none=5 (incl. an inspected mage's Improved Frostbolt
  r4); untrained-r1 A=50 B=32 either=10 none=45. VERDICT: Forever's rank rule is
  PER-TALENT - next step is a harvest-drafted per-talent rank-rule table.
- `mockups/foresight-matrix-2026-10-12.html`: the user's Matrix UI spec versioned into
  the repo; S7b carries the render binding + the honest fill-basis decision
  (within-group relative bars, basis labeled).

*Features:* QA-harvester, QA-probe, UI-mapping-panel

## 0.25.0 - 2026-10-12

SIM-ENGINE (S18): the simulation tier - the math behind the class, on your numbers.
Design record + PRD corrections: `docs/SIM-ENGINE-2026-10-12.md`.

- NEW `model/sim.lua` (pure, out-of-combat surfaces only):
  - melee cascade: crit -> Flurry uptime (steady-state 1-(1-c)^N) -> effective swing
    speed -> Windfury burst/EV -> first-order sustained DPS. `/foresight sim`.
  - time-to-OOM: chain-cast drain vs your pool with five-second-rule honesty
    (`/foresight oom <spell>`, plus a "Chain-cast: ~N casts, empty in ~Xs (p)" line on
    ability tooltips).
  - standings: plain-English build identity (Glass Cannon/Bruiser, Endurance,
    Primal Hybrid, Threat Anchor) - ratio-honest (stat-space, not cross-index); leads
    the panel subtitle; item tooltips flag "Shifts your build: X -> Y" on swaps that
    change it.
  - goal pathways: `/foresight path [dimension]` ranks your unspent trait steps by
    marginal impact on the dimension you're building toward.
- NEW `data/loops.lua`: curated Enabler -> Engine -> Payoff class loops (The Shatter
  Loop, The Windfury Engine, The Flurry Engine) with live computed lines
  (`/foresight loop`); every named member is selftest-gated against shipped data so
  renames can't rot it.
- PIPELINE decodes (never hand-copied): Windfury `extraAttacks` via tooltip-macro
  chase (20% on hit, 2 extra attacks, +46/119/249/333 AP by rank); Flurry-family
  `critHaste` via the $Nn macro -> trigger buff aura 319 (+10% x 3 swings, Shaman r1;
  per-rank scaling tagged unverified); weapon `speedMs` on all 4,621 gear items.
- Imbue compare now folds the Windfury expected value on YOUR weapon (slow weapon =
  bigger burst); gear hover shows the Windfury-engine AP-term delta for other speeds.
- Formula registry: weapon normalization constants (dagger 1.7 / 1H 2.4 / 2H 3.3 /
  ranged 2.8, classic-presumed) + flurry steady-state uptime (model-presumed).
- Snapshot captures main-hand weapon class (dagger/oneHand/twoHand) for normalization.
- Selftest 165 (+21). PRD claims the data refuted are recorded, not shipped (Instant
  Poison is flat 20% not PPM; Int doesn't bend coefficients; WF rides actual speed).

*Features:* SIM-engine, DATA-loops, IMBUE-compare, UI-item-tooltip, UI-spell-tooltip,
UI-playstyle-label, DATA-generated-tables, MODEL-snapshot, QA-selftest-harness

## 0.24.0 - 2026-10-11

OBSERVED-VS-GENERATED auto-compare (S11 phase B): real play now grades the datamined data.

- harvest.py compares every journaled buff observation against the generated ops and
  verdicts each stat field: OK confirmed / !! mismatch / ?? learned (percent and
  statConvert ops predict no flat number - never guessed; melee/ranged crit are
  at-least checks because stat ops add derived crit on top).
- Cross-account aggregation (newest harvest per account) -> `collected/
  observed_impacts.json` + a human-review draft `collected/overrides_draft.lua`
  (fully commented-out Lua - never loadable by accident) holding verifiedBuffs
  candidates and correction leads, with the k-of-n (>= 3 accounts) + human-review
  law stated in the file. Nothing is ever auto-applied.
- `overrides.lua` grows `verifiedBuffs` (consumable tooltip header upgrades grey
  "(p) presumed" to green "play-verified <build>") and `consumableImpacts` (a
  reviewed correction fully replaces the generated entry and relinks the live-aura
  index). Override application factored into `HM.overrides.apply()`.
- New ship-gate step: observed-compare selfcheck (verdict paths + draft render on
  real generated data). Selftest 144 (+2: verified-tag upgrade, correction round-trip).
- FIRST REAL RESULTS (pilot account): Oil of Olaf +50 armor play-CONFIRMED vs
  datamined; Goretusk Liver Pie FLAGGED - observed +1 Strength vs generated +3
  (n=2), suspected Forever level-scaled Well-Fed values; lead journaled in the draft.

*Features:* QA-probe, QA-harvester, DATA-overrides, CONSUME-buffs, QA-selftest-harness

## 0.23.1 - 2026-10-11

S12 publish train ACTIVATED: the repo is live at github.com/simulatecx/foresight-forever.

- GitHub remote created (PUBLIC - user decision 2026-10-11; code+datamined tables only,
  the crowd-harvested `pipeline/collected/` corpus stays local/gitignored, never published).
- All workflow action refs SHA-pinned (checkout/setup-python/BigWigsMods-packager);
  `.github/dependabot.yml` added so pins update by reviewed PR, never by hand.
- Branch protection on `main`: CI gate required on PRs, force-push/deletion blocked
  (owner direct-push allowed - solo-dev flow until community PRs arrive).
- TOC X-Website now points at the real repo URL.
- Remaining for full S12: CurseForge + Wago slug registration and API-token secrets
  (user account actions), then the first `vX.Y.Z` tag ships via the packager.

*Features:* QA-publish-train

## 0.23.0 - 2026-10-11

Gear verdict + gearing goal (borrowing Pawn's best UX, done honestly).

- HEADLINE VERDICT on item tooltips: a one-line at-a-glance answer at the top of the
  Foresight block - "Upgrade for Spellcasting (+4.1%)" / "Downgrade" / "Sidegrade" -
  so the detail no longer buries the answer. Unlike Pawn's one-directional stat weights,
  it uses the real diff: the NET swap vs your equipped item when comparable, or a marginal
  add otherwise (tagged "(added)"). `Impact.itemVerdict` (pure).
- GEARING GOAL: `/foresight goal <survival|tank|dps|caster|healing|...|auto>` picks the
  dimension the verdict judges against, per character - so a hardcore player gearing for
  survival sees survival verdicts, not raw DPS. Default "auto" follows the build's primary
  output. Validated on read (tampered goal -> auto). `HM.gearGoal()`.
- Selftest 142 (+6: verdict upgrade/goal-flip/vs-equipped net, headline placement, goal
  validation).

*Features:* UI-item-tooltip, MODEL-impact-diff, CORE-saveddb, QA-selftest-harness

## 0.22.0 - 2026-10-11

- FIX (talents-affecting block not showing): the ability-map tooltip now resolves by the
  spell's NAME, not its id - the game hands us a rank/variant id that isn't our shipped
  one, so the id lookup silently failed. Name resolution always matches our name-keyed
  map (Lightning Bolt has 440 modifier edges in the data); sources deduped by talent name.
- CurseForge readiness: `LICENSE` (MIT), TOC `X-License`/`X-Website`, and
  `docs/CURSEFORGE.md` - the listing copy, the 3-product lineup (Foresight / Foresight:
  Assist / Foresight: Panic), a logo prompt, and the deploy checklist.
- Selftest 137 (+1 name-resolution).

*Features:* UI-mapping-panel, UI-spell-tooltip, QA-publish-train

## 0.21.1 - 2026-10-11

- Impact map on the ability tooltip: hovering a spell now shows "talents affecting this"
  - the inverse map (Improved Fireball -0.5s cast, Fire Power +10% damage...) right where
  you decide what to press. Appends to the existing spell-power/imbue block, or stands
  alone. Pure line builder; selftest 136 (+1).

*Features:* UI-mapping-panel, UI-spell-tooltip, QA-selftest-harness

## 0.21.0 - 2026-10-11

IMPACT MAP (S7b) - the Talent Impact Map's bidirectional core.

- New `model/mapping.lua`: the talent<->ability index, both directions off the same
  affected-spell edges. INVERSE - "what modifies this ability" (`/foresight affects
  Fireball` -> every talent/trait that changes it, with the magnitude). FORWARD - "what
  does this talent touch" (name a talent -> the abilities it changes). One data source,
  so the two views can never disagree.
- `/foresight affects <ability|talent>` surfaces it; `Mapping.describeOp` humanizes each
  modifier (-0.5s cast time, +15% damage...).
- Pure + selftest-covered (135 checks, +4): inverse find, forward find, humanized op,
  honest nil for unknown abilities.

*Features:* UI-mapping-panel, SYNERGY-engine, CATALOG, QA-selftest-harness

## 0.20.0 - 2026-10-11

Provenance stamp + publish-train (S12) scaffolding.

- Every generated fact now carries its source: `HM.provenance()` = "Forever-verified -
  <channel> <build>" (e.g. "beta 1.60.1.70338"), built from a new `channel` stamp in
  the generated build metadata. Gear tooltips (for items in our client-decoded catalog),
  `/foresight items`, and `/foresight catalog` show it - so the player knows the data is
  real Forever client content at a known patch, not a datamined guess. Flip the channel
  to "live" at launch (`generate.py --channel live`).
- CI scaffolding (`.github/workflows/`): `ci.yml` runs the full ship gate on push/PR;
  `release.yml` packages + uploads to CurseForge/Wago/GitHub Releases on a version tag
  (BigWigsMods/packager, gate-first); `data-freshness.yml` daily-polls wago.tools and
  regenerates+gates when Forever ships a new build. All inert until the repo has a remote
  + secrets; action refs flagged for SHA-pinning before public use.
- TALENT VERIFICATION CAPTURE: hovering a talent now journals the REAL rendered node
  tooltip text + the node's current rank (`collect.talentTooltips`), via the working
  owner-name hook - the classic SetTalent probe is dead on Forever, so mousing over
  talents previously captured nothing for rank-scaling. Now "mouse over all talents"
  gathers authoritative per-node text; the harvest surfaces it to settle the (p) rank
  rules against the generated ops.
- Selftest 131 checks (+1 provenance).

*Features:* DATA-generated-tables, DATA-items, QA-publish-train, QA-collector, CORE-bootstrap

## 0.19.2 - 2026-10-11

- Gear seed trimmed to Uncommon+ quality (your call) - statted gear only existed at
  Uncommon+ anyway, so 4,663 -> 4,621 (~594KB).
- FIX (observatory pollution, caught in the first live harvest): an elixir was recorded
  with +22 Agility / +225 armor / +all-stats - a coincidental gear swap mis-attributed
  to one buff. The observatory now CLAIM-FILTERS each observation to the stats the buff
  is actually known to move (from its generated ops), so a gear change or second buff in
  the same window can no longer pollute the ground truth. We confirm what the buff
  claims, nothing else. Unknown buffs (no ops) still record raw, to be learned.

*Features:* DATA-items, QA-collector, QA-selftest-harness

## 0.19.0 - 2026-10-11

GEAR SEED + secondary-stat vocabulary - the in-client item database, no scraping.

- `data/generated/items.lua`: 4,663 equippable items with stat mods, decoded straight
  from the client's own ItemSparse (the SAME source ForeverDB/Wowhead datamine from) -
  name, slot, item level, required level, quality, and WHICH stats each carries. Exact
  stat AMOUNTS are intentionally omitted: they ride the item-budget system, and live
  GetItemStats already computes them precisely for any item the player touches. So the
  catalog answers "what exists / what has Dodge / what's my next upgrade", the live read
  answers "exactly how much" - neither guesses. (~600KB; trimmable by quality/level if
  bloat matters at publish.)
- Secondary stats are now first-class: the ITEM_MOD legend maps Dodge, Parry, Defense,
  Block, Hit/Crit/Haste/Mastery/Expertise/Resilience ratings, Attack/Spell Power, Mana
  Regen, Armor/Spell Penetration into the stat vocabulary; the lever taxonomy accepts
  ANY stat name, so gear and talents touching the same secondary stat synergize like
  primaries do.
- `/foresight items <stat>` browses the seed ("Dodge", "Attack Power", "Intellect"),
  sorted by required level so the nearest upgrades surface first. `/foresight catalog`
  now counts gear too.
- Note: items stay OUT of the talent/build synergy index (which remains focused on
  build-defining talents/racials/buffs); gear is browsable + stat-filterable instead.
- Selftest 129 checks (+3: gear scale, stat search + sort, secondary-stat axis).

*Features:* DATA-items, CATALOG, LEVER-taxonomy, DATA-pipeline-generate, QA-selftest-harness

## 0.18.0 - 2026-10-11

LEVER TAXONOMY - makes the synergy/relationship graph principled and growth-proof.

- New `model/levers.lua`: the ONE declarative map from an impact op to the canonical
  levers it pushes (axis + key). Attack Power, Spell Power, Healing, crit, defense,
  resource and tempo are DISTINCT keys - "attacks" never blur into "spells". statConvert
  yields two levers (its source stat + the output it feeds - the chained-synergy bridge);
  spellmod routes affected spells to the ability axis (so "what touches this skill" and
  "skills this talent touches" are the same edge, both directions free).
- `model/synergy.lua` now groups ENTIRELY off the taxonomy (the hand-written per-op-kind
  chain is gone) - one source of truth shared by synergy, and available to the catalog
  and tooltips.
- COMPLETENESS GATE (selftest): every op kind present in the shipped data must be
  classified by the taxonomy or declared label-only - otherwise the ship gate reds. New
  pipeline content can no longer silently drop out of synergies; it either classifies
  cleanly or blocks the release. This is the "grows without breaking for users" guarantee.
- Selftest 126 checks (+5: completeness gate, AP-vs-SP distinct keys, the statConvert
  bridge, ability-axis routing, unknown-kind flagged).

*Features:* SYNERGY-engine, CATALOG, QA-selftest-harness, DATA-pipeline-generate

## 0.17.0 - 2026-10-11

CONTENT CATALOG + CHAINED SYNERGIES + crit tooltips - the "all content in one table,
with real relationships" build.

- CATALOG (`model/catalog.lua`): one normalized table over every impact source -
  talents, trait nodes, racials, consumables (by potion/elixir/flask/food/scroll),
  weapon imbues - with a uniform entry shape. `/foresight catalog` prints the reference
  table (counts + how many carry decoded impact + how many need curation);
  `/foresight catalog <name>` searches across all kinds. Adding a source to the pipeline
  makes it appear here (and in synergy/search) for free - clean as new content lands.
- CHAINED SYNERGIES: new stat-conversion decode (aura 598 Attack Power, 175 Spell
  Power, 174 Healing - each "= N% of a primary stat"; ground-truthed on Mental
  Dexterity Int->AP 100% and Mental Quickness Int->spell power). The synergy engine now
  bridges: querying "Attack Power" lists the converters (Mental Dexterity) AND the
  direct sources (Flurry, Elemental Weapons, Rockbiter); querying "Intellect" shows it
  feeds Attack Power via Mental Dexterity - the Diablo-style "what connects to what".
  `/foresight synergy <theme>` prints a "chains (stat -> output)" section. The model
  folds a conversion as a flat amount off your live source stat (take Mental Dexterity
  -> "+150 Attack Power from your Intellect").
- Thundering Strikes & crit talents: the trait tooltip now renders the crit op's value
  ("+1% crit chance"), the for-you DPS chain, AND your CURRENT crit ("Your crit now:
  23.4% melee, 18.1% spell") so the number reads against a real baseline.
- Selftest 121 checks (+5: catalog unify/search/op-kinds, Int->AP decode, synergy chain
  shape).

*Features:* SYNERGY-engine, CATALOG, UI-talent-tooltip, MODEL-loadout-whatif, DATA-pipeline-generate, QA-selftest-harness

## 0.16.0 - 2026-10-11

MAX-HEALTH FIX (user report: sheet says 267, panel said 340) + the IMPACT OBSERVATORY
(S11 phase A) - gameplay now verifies the datamined model automatically.

- FIX: pool maxima (max health/mana) now read the LIVE character sheet - the classic
  10 hp/stamina and 15 mana/int rules hold only above the ~20 base points, so deriving
  pools from them overstated low-level characters (34 stamina -> 340 vs real 267).
  What-if deltas still convert at the per-point rules, marginal-only - the same law
  the AP/crit nodes already follow. Regression selftest pins the exact 267 case.
- IMPACT OBSERVATORY: when exactly ONE known consumable buff appears or fades (and
  gear didn't change / no level-up in the window), the live stat sheet is diffed
  around the event and the OBSERVED impact is journaled per buff spellId
  (`collect.observedImpacts`, capped, gain-shaped). Conservative attribution: any
  simultaneous change discards the sample. The harvester prints each observation
  resolved to its consumable name - the ground truth that upgrades/corrects (p) ops.
- Selftest 116 checks (+3: the 267 regression, statDiff field selection,
  single-change attribution incl. fade sign).

*Features:* MODEL-snapshot, MODEL-loadout-whatif, QA-collector, QA-harvester, QA-selftest-harness

## 0.15.0 - 2026-10-11

ITEM-SIGHTINGS JOURNAL - crowd-DB phase A (S13): each login AND logout, the addon
journals which item IDs this character actually encountered (equipped + bags; IDs and
a seen-counter only - no quantities, no bank, no money). The logout scan is the last
write before the SavedVariables flush, so every logout updates the local record of
"what items are actually in game"; the harvester merges archives into
`collected/item_sightings.json` with a distinct-ACCOUNT count per item - the k-of-n
seed for the future backend - and cross-checks generated consumables ("sighted =
confirmed live-obtainable"). The addon still never networks: the companion app
(S13 phase B) is what will upload sanitized JSON for multi-user validation.

- `Collect.scanItems()` (read-only container/inventory APIs, both C_Container and
  classic shapes, capped 400 ids/account, self-heals a tampered journal); PLAYER_LOGOUT
  wired; verify gains an "item sightings journaled" line.
- harvest.py: per-account sightings count + `aggregate_sightings` (newest archive per
  account wins; consumable cross-check).
- Selftest 113 checks (+1 headless degrade + self-heal).

*Features:* QA-collector, QA-harvester, QA-verify-command, QA-selftest-harness

## 0.14.0 - 2026-10-11

WEAPON-IMBUE SIMULATION (S17, the user's live Rockbiter-vs-Flametongue question):
every temp weapon enchant becomes per-swing and per-second numbers on YOUR weapon.

- Pipeline: fetch `SpellItemEnchantment`; generate `weapon_imbues.lua` (377 entries:
  shaman imbues, rogue poisons, sharpening stones, oils - via class/poison-line spells
  AND ClassID-0 item on-use spells, since poisons are items subclass 8 here). Decodes:
  type-3 equip spells through build_ops (Rockbiter +AP & threat aura), type-1 procs
  (flat school damage + chance from EffectPointsMin), type-2 flat weapon damage
  (sharpening stones). Flametongue's basis rides the tooltip macro - /77 and /25 are
  the 1.3s/4.0s weapon-speed extremes, so per-hit = basis x speed / 100 (r1 basis 326
  = the in-game "3-13"); parsed for both macro syntaxes.
- New pure `model/imbues.lua`: Imbues.compare(snapshot, ids) -> per-swing/per-second
  rows on the live weapon speed (14 AP = 1 DPS, one law with the chain explainer),
  expected value for known proc rates (Instant Poison 20% x 15), honest "proc rate
  not in the data (unverified)" for unknown ones (Frostbrand), rank dedupe keeps the
  strongest known rank. Imbues.known() filters by IsPlayerSpell (read-only).
- Surfaces: `/foresight imbue` compares every known imbue on your weapon and names
  the best-DPS and biggest-swing choice; hovering an imbue spell/poison item's APPLY
  spell injects "On your 3.6s weapon: ~+11.7 damage per swing (+3.26 DPS)" + notes
  ("slower weapon = bigger hits, same DPS" / "extra threat, tank-friendly").
- Snapshot captures the main-hand damage range (UnitDamage, guarded) as the baseline
  for future proc expected-values (Windfury extra-attack EV needs it).
- Selftest 112 checks (+6: chain decodes, speed scaling vs constant DPS, the 2H-axe
  verdict incl. threat note, rank dedupe, honest proc rates, tooltip block).

*Features:* IMBUE-compare, DATA-pipeline-fetch, DATA-pipeline-generate, DATA-generated-tables, MODEL-snapshot, UI-spell-tooltip, QA-selftest-harness

## 0.13.1 - 2026-10-11

Field-report fixes (pilot hover session) + the in-game verify/write-back loop for
consumable data.

- FIX (fish +6): Forever's reworked foods park UNIT values on shared Well-Fed spells
  and carry the real magnitude on the aura-227 trigger effect - Slitherskin Mackerel
  showed "+1 Attack Power" instead of +6. generate.py now scales hop ops by the trigger
  bp when > 1 (Mackerel x6, Mud Snapper x10, Mithril Head Trout x20, Mightfish x40);
  the classic pattern (magnitude on the triggered spell, Dirge's Chops +25) unchanged.
- FIX (version drift, incident-to-gate): `HM.version` sat at 0.10.0 for three releases,
  so session journals mislabeled the running build and the harvester's staleness
  warning fired wrongly. run_tests.py now REDS when Foresight.toc and core/init.lua
  versions differ (permanent gate).
- Stale-file-list detection: a client started before a deploy that ADDS .toc files
  never loads them on /reload (full restart required). Login + verify now run
  `HM.staleCodeCheck()` (expected modules present + TOC metadata vs code version) and
  print a loud restart warning when it trips.
- In-game verify additions (/foresight verify, auto-collected every login):
  "running code matches the loaded file list", "all-sources data loaded"
  (consumables/racials/trait counts), "live buff read available"
  (C_UnitAuras.GetPlayerAuraBySpellID), "active known buffs captured".
- WRITE-BACK LOOP: every consumable hover journals to SavedVariables - injections into
  `collect.buffTipLog` (last 15), ClassID-0 items with NO data into
  `collect.missedConsumables` (capped 100, with name/subclass/count). harvest.py
  surfaces both, so "this elixir shows nothing" becomes a named pipeline gap on the
  next harvest. The addon never edits its own data in-game - gaps close through the
  pipeline/overrides (account-safety doctrine).
- Selftest 106 checks (+1 Mackerel/Trout magnitude law).

*Features:* CONSUME-buffs, QA-verify-command, QA-harvester, QA-selftest-harness, CORE-bootstrap

## 0.13.0 - 2026-10-12

SYNERGY TREE-HIGHLIGHT + the FUTURE-BUILD PLANNER (the PoE-style "what if I got those
pants" workbench), plus fully dynamic panel scores.

- SYNERGY-highlight: `/foresight synergy <theme>` now also lights up every talent node
  in that theme on the talent tree (Diablo-paragon selection) and saves the theme per
  character - the tree glows whenever you open it; `/foresight synergy clear` stops it.
  New `ui/synergy_highlight.lua`: pure selector (theme -> trait node ids/names; racial/
  buff members excluded - no buttons) + locator (official enumerator PROBED first,
  bounded name-match scan fallback - node button frame name = talent name, the proven
  owner-name signal) + house glow (own pulsing border/fill textures parented to the
  buttons; no Blizzard glow reuse, no taint; LibCustomGlow can slot in at packaging).
- WHATIF-planner (triaged S16): compose a persistent future build - `/foresight plan
  add stat Agility 5`, `add item Pants Agility=5,Stamina=3`, `add buff mongoose`,
  `add talent ancestral knowledge 5`, `remove <n>`, `clear` - and the plan + its net
  dimension impact render in a new stats-panel "Future build" section and in
  `/foresight plan`. New pure `model/plan.lua`: typed deltas validated against the
  generated data on EVERY read (untrusted-input law - tampered SavedVariables heal to
  the valid subset), composed through the ONE loadout delta stack (no new math);
  `Impact.chainLines` exposes the derived-stat chain between any two loadouts.
- Panel scores are now fully live: refresh on talent changes (TRAIT_CONFIG_UPDATED /
  PLAYER_TALENT_UPDATE / CHARACTER_POINTS_CHANGED) and buff changes (UNIT_AURA) in
  addition to gear/stats - debounced to one rebuild per 0.2s; event names pcall-
  registered so client drift degrades silently.
- Selftest 105 checks (+6 planner, +2 highlight selector; panel section count now 6).

*Features:* SYNERGY-highlight, WHATIF-planner, SYNERGY-engine, UI-stats-panel, MODEL-loadout-whatif, QA-selftest-harness

## 0.12.0 - 2026-10-11

CONSUMABLE BUFFS + ALL-SOURCES SYNERGY (phases 2+3 of the expansion): hover a flask/
elixir/food/scroll and see what it's worth for YOUR character while active - and what
you lose when it expires; synergy themes now draw from talents + racials + active buffs.

- Pipeline: fetch `Item`/`ItemSparse`/`ItemEffect`/`ItemXItemEffect`/`SpellAuraOptions`/
  `SpellEquippedItems`; generate `consumables.lua` (390 items: potion/elixir/flask/
  scroll/food) via Item(ClassID 0) -> ItemXItemEffect -> ItemEffect(on-use) -> buff
  spell -> the shared build_ops. Foods chase `EffectTriggerSpell` ONE hop and key the
  TRIGGERED Well-Fed spell (the aura the player actually carries). durationMs/maxStacks/
  reqLevel + `buffsBySpell` index. Validated: Mongoose 13452 -> 17538 (+25 Agi, +2%
  crit, 30m); Supreme Power +150 all-magic; Titans +1200 health; Dirge's Chops -> +25 Stam.
- New foldable ops (ground-truthed): aura 290 crit% folds into all three crit stats,
  with the SpellEquippedItems discriminator (weapon-conditional racial 290s stay
  label-only - resolves the phase-1 deferral); aura 34 flat max health (Flask of the
  Titans); aura 22 armor (Scrolls of Protection; magic resistances label-only);
  aura 99/124 flat attack power (Well Fed).
- Model: `Loadout:withBuff(itemId or buff spellId)` + `Impact.buffDelta` (one diff =
  while-active gains; sign-flipped = the expiry loss). `Snapshot.captureActiveBuffs()`
  probes the generated index via `C_UnitAuras.GetPlayerAuraBySpellID` - spellId is
  NeverSecret; new `Guards.aurasSecret` (C_Secrets.ShouldAurasBeSecret) degrades buff
  features to display-only in restricted contexts.
- UI: consumable item tooltips inject "While active: ... (30m)" + the derived chain +
  "On expiry these gains reverse." (the hardcore warning). New `/foresight buffs`
  lists active known buffs with time left and what each is worth.
- SYNERGY from all sources: `Synergy.build/query/themes` accept player context
  (raceId/class/active buffs) - `/foresight synergy intellect` lists racials and
  flasks alongside talents (typed members `racial:<spellID>`/`buff:<itemId>`, one
  shared op-walker). Without context the index stays trait-only, so tooltip synergy
  counts are unchanged.
- Selftest 97 checks (+14: chain decode cases, exact crit/health folds, spellId-keyed
  withBuff, the 290 discriminator, tooltip block, headless degrade, synergy ingestion
  + class gating + static-view isolation).

*Features:* CONSUME-buffs, RACIAL-impact, SYNERGY-engine, DATA-pipeline-fetch, DATA-pipeline-generate, DATA-generated-tables, MODEL-snapshot, MODEL-loadout-whatif, CORE-guards, UI-item-tooltip, QA-selftest-harness

## 0.11.0 - 2026-10-11

RACIAL IMPACT (phase 1 of the all-sources expansion): the pipeline now generates every
race's racials, and the model answers racial what-ifs through the same ops engine.

- Pipeline: fetch `ChrRaces` + `SkillRaceClassInfo`; generate.py decodes the racial
  skill lines into `data/generated/race_racials.lua` - 10 races (the classic 8 + both
  Skyborne variants), 45 racial spells with build_ops impact ops, per-spell class gates,
  passive/active split (SPELL_ATTR0_PASSIVE), and confidence tags (`classic-presumed`
  vs `forever-new-unverified` for the 1.25M+ rework ids), plus `racialsBySpell` and
  `raceTokens` (Scourge=5) indexes.
- Decode discovery: the RaceMasks bit index is `ChrRaces.PlayableRaceBit` (verified
  Human=0..Troll=7 in _0; Skyborne 95/96 = bits 32/33 -> _1 bits 0/1), so the planned
  Skyborne hardcode was unnecessary - the decode is fully data-driven.
- New ops (tooltip-ground-truthed): aura 133 max-health% (Tauren Endurance) and aura
  178 max-power% (Expansive Mind rework; misc0 = power type) fold via applyOps into
  stat.maxHealth / stat.maxMana; label-only decodes for dodge/hit/AP%/SP%/crit%
  (49/54/55/166/167/317/290) surface without folding - 290 is weapon-conditional on
  racials (fold decision deferred to the consumables phase).
- Model: snapshot captures `raceId`/`raceToken` (guarded UnitRace, token fallback);
  new `model/racials.lua` (class-mask gating, bySpell/forRace access);
  `Loadout:withRacial` + `withRace` what-ifs reuse applyOps - no forked math.
- PLAN CORRECTION (recorded in docs/RESEARCH-2026-10-11.md): racial passives are NOT
  folded unconditionally into the base build. Live snapshot stats already include them
  (UnitStat/UnitHealthMax/GetDodgeChance...), so a permanent fold would double-count.
  They model as what-if deltas and surface via synergy/panel in phase 3.
- Selftest 83 checks (+9): race coverage incl. both Skyborne, Scourge token, Human
  Spirit/Endurance/Expansive Mind decodes, class gating (Mage gets mana - not the
  rage/energy variants), confidence tags, active exclusion, tankability/maxMana folds.

*Features:* RACIAL-impact, DATA-pipeline-fetch, DATA-pipeline-generate, DATA-generated-tables, MODEL-snapshot, MODEL-loadout-whatif, QA-selftest-harness

## 0.10.0 - 2026-10-11

Talent tooltips CONFIRMED working in-game (the owner-name hook landed). New feature:
SYNERGIES - which talents work together.

- New `model/synergy.lua`: groups every trait node by the lever it pushes - stat
  (Intellect, Strength...), affected spell (Lightning Bolt...), school (Nature...), or
  mechanic (crit, threat, cost, cast time, cooldown) - from the generated trait data.
- Talent tooltips gain a "Synergy:" line (the top shared levers + how many other talents
  feed them). `/foresight synergy <name>` lists every talent on a theme
  (e.g. "intellect", "crit", "lightning"); no-arg lists the themes.
- Pure + selftest-covered (74 checks). Next: bake synergies into a persistent UI view
  (talent-tree highlight, feasible now that node buttons are named by talent) and extend
  the impact engine to buffs/consumables and racials.

*Features:* SYNERGY-engine, UI-talent-tooltip, CORE-bootstrap, QA-selftest-harness

## 0.9.5 - 2026-10-11

Talent tooltip - SOLVED via the owner-name signal. The diagnostic showed neither
SetTraitEntry nor GetTraitEntry fires on hover, but the tooltip's owner frame is named
exactly the talent ("Ancestral Knowledge"). So match the owner name to our trait node.

- The trait-tooltip hook now matches `GameTooltip` owner's frame name against our trait
  node names (`traitNameIndex`) and injects the impact block on the next frame once the
  base node tooltip is built. No dependency on SetTraitEntry/GetTraitEntry (kept as
  fallbacks). Works for every node - classic and new Forever - since names come from the
  generated trait data.
- Diagnostic now records `source="ownerName"` so the harvest confirms the path + inject.

*Features:* UI-talent-tooltip, QA-verify-command

## 0.9.4 - 2026-10-11

Safety-net diagnostic so the next harvest completes the talent tooltip regardless of
outcome: hook `GameTooltip:SetOwner` to record the frame each tooltip anchors to. If the
`GetTraitEntry` hook fired, the talent block renders; if not, the last-hovered talent
node's frame name (`lastTooltipOwner`) tells us exactly which button frame to hook
`OnEnter` on next. Harvester prints it.

*Features:* UI-talent-tooltip, QA-verify-command

## 0.9.3 - 2026-10-11

Talent-tree tooltip hook, take two - the harvest proved SetTraitEntry is NEVER called on
Forever's trait UI, so hook the actual data getter instead.

- The `traitTipProbe` diagnostic came back ABSENT: `GameTooltip:SetTraitEntry` is not how
  Forever builds node tooltips. But `C_TooltipInfo.GetTraitEntry` (the 10.0.2 tooltip-data
  API) IS present - that's the getter the trait UI calls on hover.
- Now hook `C_TooltipInfo.GetTraitEntry(configID, entryID)` via hooksecurefunc, then inject
  on the next frame (once the base tooltip is populated) into GameTooltip. Resolution tries
  (cfg,entry) and (activeConfig,firstArg) so arg-order surprises still resolve. SetTraitEntry
  stays as a fallback. The diagnostic now records which hook fired + the raw args.
- Research: confirmed against forever-addon-kit + the cjber/tweaks-forever Forever addon and
  the retail trait-tooltip pattern (TooltipDataProcessor / C_TooltipInfo, 10.0.2).

*Features:* UI-talent-tooltip, QA-verify-command

## 0.9.2 - 2026-10-11

Impact depth + accuracy overhaul - the "+1 Agility shows 0.00%" complaint. Now the
answer is the CHAIN and the SKILLS, and it's right at your level.

- ACCURACY: crit-per-point is now DERIVED from your live crit and stat (critPct / stat),
  which auto-scales to your level and gear. The old fixed level-60 constant badly
  understated crit from Agility while leveling (hence the ~0% readings). Falls back to
  the classic constant only when live crit is unavailable.
- DEPTH: new `Impact.statImpactDetail` / `derivedChainLines` show the chain step by step:
  "+2 Attack Power -> ~+0.5 damage per main-hand swing (3.2s weapon)", "+0.21% melee crit
  (your swings + special attacks)", "+N max mana", then the net dimension deltas.
  `/foresight stat <name> <amount>` now prints this.
- TALENTS now show an impact block for EVERY node, not just classic-overlap ones.
  `Tooltips.nodeImpactLines` (via the generated trait data) lists the affected spells,
  each op's effect at max rank, AND the derived "what this does for you now" chain
  (e.g. Ancestral Knowledge's +Intellect% -> your spell crit + max mana). The
  SetTraitEntry hook now resolves spell -> node -> this block, and records a diagnostic
  (`traitTipProbe`) so a harvest confirms it fires + what it resolved.
- ITEM tooltips now show the concrete derived gains too (`Impact.itemDerivedLines`):
  "+1 Agility -> +X% melee crit" instead of only a tiny dimension %.
- Selftest grows to 72 (stat chain AP/per-swing + crit, trait node impact block).

*Features:* MODEL-impact-diff, MODEL-loadout-whatif, UI-talent-tooltip, UI-item-tooltip,
DATA-formula-registry, QA-verify-command, QA-selftest-harness

## 0.9.1 - 2026-10-11

Three live-render bugs fixed from the first real in-game screenshots (level-10 Shaman).

- TALENT TOOLTIPS now hook the right method. The harvest proved `GameTooltip.SetTraitEntry`
  exists but `Enum.TooltipDataType.TraitEntry` does NOT, so the data-processor hook never
  installed. Now we hook `SetTraitEntry` directly (like SetTalent): entry -> definition
  spell -> talent -> block. (Classic-overlap talents show; purely new Forever nodes - e.g.
  the pilot's cooking traits - have no combat impact block yet.)
- ITEM TOOLTIP "flash then vanish" fixed. Items load async and rebuild the tooltip; the
  old per-item guard then refused to re-inject, so our block showed once and was wiped.
  Now a single `foresightInjected` flag is cleared on `OnTooltipCleared` (fires on every
  rebuild) and set before attach (so attach's Show() can't recurse) - re-injects cleanly
  on each rebuild, for item/spell/trait alike.
- WHAT-IF / wide panel rows no longer overlap: wide rows anchor their text to the top,
  wrap, and the row is sized to the wrapped height instead of a fixed 15px.
- `/foresight verify` reports the SetTraitEntry hook status.

*Features:* UI-talent-tooltip, UI-item-tooltip, UI-spell-tooltip, UI-stats-panel

## 0.9.0 - 2026-10-11

Gear compare (DATA-items v0): the item tooltip now tells you whether a drop is an upgrade
for *your* character, dimension by dimension.

- `Impact.compareItems(loadout, statsA, statsB)` nets two items' per-dimension impact,
  built on the existing explainItemDelta diff path (no forked value math).
- The item tooltip gains a "vs equipped [slot]" line: it reads the item currently in the
  slot this one would occupy (live GetItemStats) and shows the net dimension swing of
  equipping it ("+3.0% Spellcasting, -2.0% Tankability"). Degrade-safe; nothing shown
  when the slot is empty or the item isn't comparable gear.
- SCOPE: the offline ItemSparse database is deliberately NOT shipped - it would add
  megabytes of addon bloat, and live GetItemStats already covers every item in hand (the
  leveling use case). A curated/filtered item DB can follow if out-of-hand lookup is wanted.
- Selftest grows to 69 (compare nets Int-item vs Stamina-item to the right dimensions;
  the vs-equipped block renders).

*Features:* DATA-items, UI-item-tooltip, MODEL-impact-diff, QA-selftest-harness

## 0.8.3 - 2026-10-11

DATA-traits Phase 2: Forever's trait talents now move the what-if model, not just show
their name. Closes the "recognized but doesn't model" gap.

- `Loadout:withTraitNode(nodeId, rank)` folds a trait node's impact ops into the graph,
  so modelling any Forever node (including new ones with no classic talent) shifts the
  dimension scores - the same what-if path as classic talents.
- The op-folding logic is now one shared `applyOps()` used by both the classic-talent and
  trait paths (no second math path); `addTalentModifiers` / `addTraitModifiers` wrap it.
- Captured talents now carry `nodeId` alongside `talentId` for future "model my current
  build" use.
- Selftest grows to 67 (modelling trait node 104756, an Intellect% node, raises a
  caster's spellcasting). DATA-traits is now ☑ (data + coverage + modelling).

*Features:* DATA-traits, MODEL-loadout-whatif, MODEL-snapshot, QA-selftest-harness

## 0.8.2 - 2026-10-11

S2 talent tooltips on Forever's trait UI. SetTalent renders nothing there (confirmed by
the probe), so Foresight now hooks the trait-entry tooltip instead.

- New TraitEntry-tooltip hook: TooltipDataProcessor.AddTooltipPostCall for
  Enum.TooltipDataType.TraitEntry -> resolve the hovered entry -> its definition spell
  -> our classic talent -> the same "Affects / next point / for-you-now" talentLines
  block. Degrade-safe; activates only when the TraitEntry type is exposed.
- `TalentAPI.talentForSpell(spellID)` exposes the classic spell->talent bridge for it.
- Discovery now probes the trait-tooltip surfaces (Enum.TooltipDataType.TraitEntry,
  GameTooltip.SetTraitEntry, C_TooltipInfo.GetTraitEntry, ClassTalentFrame,
  PlayerSpellsFrame); `/foresight verify` shows the classic vs trait S2 hook status.
- Best-effort pending live confirmation: if the TraitEntry type isn't exposed, the next
  harvest names the real hook. New Forever nodes without a classic talent fall through
  for now (the spell-tooltip hook may already cover them on hover).
- Selftest grows to 66 (talentForSpell resolves 11069 -> Improved Fireball).

*Features:* UI-talent-tooltip, CORE-talent-api, QA-verify-command, QA-selftest-harness

## 0.8.1 - 2026-10-11

The Foresight panel is now movable - it defaults to docking beside the character sheet,
which can sit on top of other panels.

- Drag the panel anywhere; the position is saved per character and restored on login.
  `/foresight panel reset` re-docks it beside the character frame (and `/foresight panel`
  toggles it).
- The saved position is validated (`PanelModel.normalizePanelPos`) - a malformed or
  out-of-range value (tampered SavedVariables) falls back to the default instead of
  flinging the panel off-screen or erroring the renderer (untrusted-input law).
- Selftest grows to 65 (position validation: good value kept, junk/off-screen/bad-anchor
  rejected or clamped).

*Features:* UI-stats-panel, CORE-bootstrap, QA-selftest-harness

## 0.8.0 - 2026-10-11

`DATA-traits`: full talent coverage. Foresight now has data for EVERY Forever trait node,
not just the ones that overlap the classic trees.

- Pipeline: `fetch.py` pulls the Retail Trait DB2 (TraitNode, TraitNodeEntry,
  TraitNodeXTraitNodeEntry, TraitDefinition, SkillLineXTraitTree). `generate.py` walks
  TraitNode -> entry -> definition -> SpellID (the same SpellID the live C_Traits walk
  returns) and emits `traits.lua`: 555 nodes keyed by nodeID (spellID, name, maxRank,
  impact ops) + a bySpell index + tree->class skill-line map.
- Impact ops for trait nodes come from the definition spell's SpellEffect rows via the
  SAME `build_ops()` now shared with the classic-talent path (extracted, no behavior
  change - talent_impacts.lua is byte-identical).
- The C_Traits adapter resolves EVERY selected node by nodeID (name/maxRank), so capture
  is no longer limited to classic-overlap nodes. `/foresight verify` now reports
  resolved vs classic-mapped counts.
- Selftest grows to 64 (trait load + node coverage, the 16178->"Purification" bridge,
  ops present, 50+ non-classic nodes covered).
- Phase 2 (noted): feed new-node ops into the what-if model/dimensions; classic-mapped
  nodes already model via talentImpacts.

*Features:* DATA-traits, DATA-pipeline-fetch, DATA-pipeline-generate, DATA-generated-tables,
CORE-talent-api, QA-verify-command, QA-selftest-harness

## 0.7.2 - 2026-10-11

The C_Traits repoint is CONFIRMED LIVE, and the harvest exposed the next gap.

- Live confirmation (Shaman, after a clean logout/login flush): the C_Traits walk works -
  config 13926795, tree 1082, 77 nodes, 7 selected, adapter `mode=traits`. The
  spellID->talent bridge is proven: 38/77 nodes map to our generated talents. All three
  tooltip hooks install and their live APIs are confirmed present (TooltipDataType
  Item/Spell, C_Item.GetItemStats, GameTooltip.GetItem). SetTalent renders 0 lines, so
  S2 talent-tooltip injection still needs a different (trait-node) hook.
- Harvester staleness guard: prints the newest in-game session version + file write time
  and shouts STALE when it differs from the shipped TOC version. (A prior "we ran it"
  turned out to be last night's 0.5.3 capture - this stops that misread recurring.)
- Shape probe now samples ALL purchased nodes (+10 others), not the first 15, so the
  next harvest shows exactly which talents the player has and how each maps.
- GAP: only 1 of the pilot's 7 selections maps - Forever trait trees include new nodes
  and baseline passives absent from our classic-Talent-derived data. Logged as the
  triaged `DATA-traits` backlog item (pull the Trait DB2 tables for full coverage).

*Features:* CORE-talent-api, QA-harvester, QA-verify-command

## 0.7.1 - 2026-10-10

Repoint talent reads to C_Traits - the real Forever talent system, confirmed against a
working addon kit (not a guess, not an AI summary).

- FINDING (Thunderz96/forever-addon-kit): Forever talents are Retail's C_Traits node
  trees; the classic GetTalentInfo/GetNumTalentTabs globals are gone. This invalidated
  both a Google AI Overview (which described the classic global signature as if it were
  Forever's) and this addon's own three C_SpecializationInfo.GetTalentInfo guesses -
  all aimed at the wrong system, hence the earlier "none-answered".
- `core/talent_api.lua` rewritten to walk C_Traits exactly like the kit's dumpTraits:
  GetActiveConfigID -> GetConfigInfo -> GetTreeNodes -> GetNodeInfo -> GetEntryInfo ->
  GetDefinitionInfo.spellID, with node.ranksPurchased as the rank. That spellID maps
  back to our generated talent via spellRanks (the capture bridge). Classic globals
  remain a fallback; degrade-safe when no talent surface exists.
- `Snapshot.captureTalents` now returns talents matched to our generated talent ids.
- The shape probe runs the same C_Traits walk and records nodes/purchased/
  mapped-to-generated + a sample; `/foresight verify`'s adapter line reports it. The
  next harvest confirms the path live and proves the spellID bridge.
- Selftest (60) now mocks C_Traits end-to-end (node -> spell 11069 -> talent 26 rank 2).
- STILL OPEN: the S2 talent-tooltip injection hook (GameTooltip.SetTalent) is classic-
  only and won't fire on the trait UI; identifying the trait-node tooltip hook is the
  remaining S2 unknown. Talent DATA capture is now correct.

*Features:* CORE-talent-api, MODEL-snapshot, QA-verify-command, QA-harvester,
QA-selftest-harness

## 0.7.0 - 2026-10-10

`GRAPH-threat`: threat becomes the 8th outcome lens, built on real client data.

- Generator: discovered + mapped SPELL_AURA_MOD_THREAT (aura 10, EffectMiscValue_0 =
  school mask) to a "threat" op. Ground-truthed against tooltips - Subtlety mask 72 =
  Nature/Arcane, Silent Resolve 2 = Holy, Frost Channeling 16 = Frost - the same
  base-points-match-tooltip bar as the stat-bitmask fix. Side effect: 4 threat talents
  moved OUT of needs-curation (186 -> 182).
- Threat ops fold through a new `agg.threatModPct` graph node (not a second math path);
  the `threat` dimension scores 100% baseline + your own talent threat %, (p)
  classic-presumed. The talent tooltip now surfaces threat lines for free.
- Per-ability base threat + stance multipliers are explicitly future, scaffolded in
  `overrides.abilityThreat` under the k-of-n crowd rule - no fabricated values now.
- Selftest grows to 60 checks (op mapping + school, lens baseline, modeled Suppression
  lowering the lens to 80%). Live signal depends on the S3 talent-read unblock; panel
  8th-row readability folds into the S3 pass.

*Features:* GRAPH-threat, GRAPH-dimensions, DATA-pipeline-generate, DATA-generated-tables,
DATA-formula-registry, QA-selftest-harness

## 0.6.2 - 2026-10-10

`UI-spell-tooltip`: ability tooltips now translate your gear onto the button.

- `Tooltips.spellLines`: uses the client cast time + the (p) spell-coefficient formula
  to show how much of your live Spell/Healing Power lands on a spell per cast ("Your
  Spell Power (+250) adds about +179 to this spell per cast (71% coefficient at a
  2.5s cast)"). Deliberately NOT a flat hit number - base spell damage per rank isn't
  in the shipped tables yet; when DATA-items/probe add it, this upgrades to an absolute.
- Shares the ONE injection module (TooltipDataProcessor(Spell) path + OnTooltipSetSpell
  fallback, per-spell guard, degrade-safe). `/foresight verify` gains a spell-hook line.
- Selftest grows to 57 checks (coefficient translation, zero-power nil case).
- In-game hook verify folds into the S3 pass.

*Features:* UI-spell-tooltip, DATA-formula-registry, QA-verify-command, QA-selftest-harness

## 0.6.1 - 2026-10-10

New `UI-item-tooltip` (user ask): item tooltips now translate stats into what they do
for YOUR character - the "+1 Agility, so what?" answer, on gear.

- Item hook on the SHARED injection module (ui/tooltips.lua) - no second hook system.
  GetItemStats -> `mapItemStats` (GetItemStats keys -> our stat names) ->
  `Impact.explainItemDelta` (applies all the item's stat deltas at once and diffs vs
  your current character - reuses the diff path, no forked value math) -> injected
  "This item: +4 Agility, +6 Stamina" + colored dimension lines ("+1.8% Melee DPS").
- Modern TooltipDataProcessor(Item) path with a legacy OnTooltipSetItem fallback;
  per-item guard prevents re-stacking; degrades to no injection on any failure.
- v0 covers primaries + spell/healing power (all base graph nodes); gear ratings
  (crit/haste/hit) wait until the model converts ratings. All values (p)-tagged.
- `/foresight verify` gains an "item tooltip injection hook" status line.
- Selftest grows to 55 checks (mapper, line builder, explainItemDelta, empty case).
- In-game verify (no taint, GetItemStats key shape on Forever) folds into the S3 pass.

*Features:* UI-item-tooltip, MODEL-impact-diff, QA-verify-command, QA-selftest-harness

## 0.6.0 - 2026-10-10

Two layman-impact features from the "Layman's Oracle" triage - what each stat is worth
for YOUR build, and what your build even is. Both pure/selftest-covered (51 checks).

- MODEL-stat-advisor: `Impact.rankStats` / `statPrioritySentence`, built entirely on
  the existing explainStatDelta path (no forked value code). Headline sentence orders
  stats by the build's primary output lens ("For your Spellcasting right now: Intellect
  > ... per point"); the per-stat breakdown names each stat's strongest dimension move.
  Surfaced via `/foresight advisor` and a new panel "Stat value (per +1)" section.
- UI-playstyle-label: `PanelModel.playstyleLabel` classifies the build from dimension
  scores (top output lens = Caster/Melee/Ranged/Healer) plus a within-character
  offense/survival stat lean. Shown in the panel subtitle and `/foresight build`.
- Both labeled "(v0 heuristic)". /foresight help + command list updated. In-game checks
  (panel subtitle fit, advisor readability at mobile baseline) fold into the S3 pass.

*Features:* MODEL-stat-advisor, UI-playstyle-label, MODEL-impact-diff, UI-stats-panel,
QA-selftest-harness

## 0.5.4 - 2026-10-10

Level-10 read-back: the adapter's guessed conventions still return no data, so stop
guessing - capture the raw API shape and auto-collect on every login.

- Level-10 finding: C_SpecializationInfo.GetTalentInfo exists but none of the three
  guessed calling conventions returns usable data (adapter mode none-answered, probe 0
  talents) even after allocating a point - the S2 hook installs but injects nothing.
- New `Collect.probeTalentApiShape`: records the LITERAL return of five GetTalentInfo
  call shapes (positional, 3-arg, and table-queries), C_SpecializationInfo spec calls,
  C_ClassTalents/C_Traits config calls, and a GameTooltip:SetTalent(1,1) render test -
  table keys, scalars, or the error string - into SavedVariables. The harvester prints
  it. Next read-back hands us the real signature to write the adapter against.
- `/foresight verify` now AUTO-RUNS once per login (silent, C_Timer-deferred 1s, one
  summary line) - a reload alone gathers verify + probes, no typing needed.
- Shape discovery expanded to item/spell tooltip surfaces (Enum.TooltipDataType.Item/
  Spell, GetItemStats, SetSpellByID, TooltipDataProcessor) for the upcoming spell- and
  item-tooltip layman-impact features.
- Selftest grows to 46 checks (describeValue, shape-probe headless persistence).

*Features:* QA-verify-command, QA-collector, QA-selftest-harness

## 0.5.3 - 2026-10-10

Shape-discovery read-back answered S3's API question; this build is the response.

- VERDICT (live, build 70338): talent info lives on C_SpecializationInfo.GetTalentInfo
  (convention undocumented); GameTooltip.SetTalent EXISTS (the S2 hook was blocked only
  by its install guard requiring the classic global); C_TooltipInfo.GetTalent,
  TooltipDataProcessor, C_ClassTalents, C_Traits present. Absent: classic globals,
  C_SpecializationInfo.GetNum* enumerators, Enum.TooltipDataType.Talent.
- New `core/talent_api.lua`: THE talent-read adapter. Pcall-probes known conventions
  (classic multi-return / spec table-query / spec positional), locks the first that
  yields a sane result, normalizes to classic shape { name, tier, column, rank,
  maxRank }; enumerates by brute coordinate probing with a consecutive-miss cutoff
  (no GetNum* needed); selftest-reset hook so mocks never poison the live adapter.
- Rerouted ALL talent reads through the adapter: Snapshot.captureTalents, the tooltip
  probe (now also records adapterMode), and the S2 hook install/inject.
- `/foresight verify` gains "talent API adapter returns data" - reports the locked
  convention and a sample talent; this line is the next read-back's payload.
- Selftest grows to 44 checks (adapter normalization, sparse cutoff, capture path).

*Features:* CORE-talent-api, MODEL-snapshot, QA-verify-command, QA-collector,
UI-talent-tooltip, QA-selftest-harness

## 0.5.2 - 2026-10-10

First live harvest read-back (build 70338): big S3 finding plus three fixes it exposed.

- FINDING: the classic talent API is ABSENT on Forever (GetTalentInfo/GetNumTalentTabs
  nil) - talent capture, the tooltip probe, and the S2 hook all degraded as designed,
  which the verify results proved. `/foresight verify` now runs a 16-candidate
  talent-API shape discovery (C_SpecializationInfo.*, C_ClassTalents, C_Traits,
  C_TooltipInfo.GetTalent, TooltipDataProcessor, GameTooltip.SetTalent, ...) so the
  next harvest tells us exactly what S2 hooks instead.
- VERIFIED LIVE: SavedVariables persistence under ForesightDB, UnitStat indices,
  crit/haste/weapon-speed reads, C_SpecializationInfo, C_AssistedCombat (with
  GetNextCastSpell - the ASSIST-hud pillar is feasible), secret-values system,
  C_TooltipInfo.
- FIXED armor=0: UnitArmor return #3 is classic-only; effectiveArmor is #2 on both
  shapes - read via new `Guards.select(n, fn, ...)` (multi-return guarded reads).
- FIXED dataBuild journaled as "?" and the login line printing "data build ? (?
  talents)": HM.gen.build is the build STRING and was indexed like a table.
- Harvester prints the discovered talent-API shape; selftest grows to 43 checks
  (Guards.select, session dataBuild journaling).

*Features:* QA-verify-command, QA-collector, CORE-guards, MODEL-snapshot, QA-harvester,
QA-selftest-harness

## 0.5.1 - 2026-10-10

S3 initial pass: two latent pipeline bugs found via harvest dry-run, fixed, and gated
(incident-to-gate both times). Live pilot confirmed v0.5.0 login + verify at level 9.

- FIXED generator stat decode: modern-format clients encode a stat aura's stat as a
  BITMASK in EffectMiscValue_1 (8=Intellect, 31=all stats); reading MiscValue_0 as an
  index mislabeled six talents "Strength" (Ancestral Knowledge, Arcane Mind, Heart of
  the Wild, Mental Strength, Lightning Reflexes, Toughness, Demonic Embrace's Stamina
  op) - the model would have buffed the wrong stat. All twelve stat ops now match
  their tooltips; data regenerated; selftest pins the decode (41 checks).
- FIXED harvester lua_to_py: any all-integer-keyed table became a Python list, so
  sparse talent-id tables silently lost their ids - rank-rule voting would have
  crashed on the first real probe. Lists now only for true 1..n Lua arrays.
- GATE: `harvest.analyze_selfcheck()` wired into run_tests.py - synthetic probe must
  vote A (Improved Fireball) + B (Concussion), trained and untrained, against real
  generated data on every ship.
- Harvester now votes on untrained talents' rank-1 tooltip text as a separate
  clearly-presumed tally - a pre-level-10 probe already gives rank-rule signal.
- Harvest dry-run also confirmed: SavedVariables on disk is still the migration
  skeleton (client flushes only on logout//reload) - pilot read-back pending.

*Features:* DATA-pipeline-generate, DATA-generated-tables, QA-harvester,
QA-selftest-harness, MODEL-loadout-whatif

## 0.5.0 - 2026-10-10

S2 build: Talent Impact Map tooltip injection, code-complete (in-game verify folds
into the S3 beta session - no taint, line rendering, resolver vs live positions).

- New `ui/tooltips.lua`: THE shared tooltip-injection module (triage law: the future
  UI-spell-tooltip surface reuses this core, never a second hook system). Talent
  provider ships now: post-hook on `GameTooltip.SetTalent` (this object only - the
  hidden probe tooltip keeps capturing clean text; inspect skipped) appends the
  approved mockup block: "Foresight | (p) rank rule presumed" header, "Affects: ..."
  (capped +N more), per-op "Next point: -0.1s cast time (now -0.2s, max -0.5s)"
  marginal values, and a "-> for you now: +0.2 Spellcasting" dimension delta computed
  by diffing rank r vs r+1 (snapshot double-count cancels in the diff). Cast-time/
  cost/cooldown ops honestly show NO dimension line until GRAPH-rotation-weights.
- Talent resolver: classic-API position (tab order/tier/column, 1-based) -> generated
  talent id, with displayed-name arbitration and name fallback; pure + selftest-covered.
- Needs-curation talents say so in the tooltip; every injection failure path degrades
  to "no injected lines", never an error (pcall-wrapped, guards law).
- `Impact.talentSummary` ops now carry `maxValue` (per-rank recompute without a second
  data walk); `presumedMark` promoted to the formula registry (`F.presumedMark`) so
  panel and tooltips tag presumed values identically.
- `/foresight verify` gains a "talent tooltip injection hook (S2)" checklist line.
- `HM.version` synced to the TOC (was stale at 0.1.0; collect journals this stamp).
- Selftest grows to 40 checks (resolver position/name/unknown, header tag, marginal
  values, maxed-rank, dimension fragment presence AND honest absence, curation line).

*Features:* UI-talent-tooltip, MODEL-talent-summary, DATA-formula-registry,
QA-verify-command, QA-selftest-harness, CORE-bootstrap

## 0.4.0 - 2026-10-10

Renamed: HelpMe -> **Foresight** (naming research before the public repo: "HelpMe"
collides with HelpMePlay on CurseForge - a quest-automation addon, exactly the
association a compliance-first project must avoid; Foresight captures both pillars -
see what a point does before you commit, see danger before it kills you - and fits
the ecosystem's one-word pattern: Pawn, Details, Recount).

- Renamed addon folder, TOC, SavedVariables global (ForesightDB), slash commands
  (/foresight, /fore; /helpme kept as a legacy alias), pipeline, docs, packager
  config; generated data regenerated with new headers.
- New TOC icon (Spell_Nature_FarSight) and Notes one-liner; version stamp 0.4.0.
- Live install migrated: AddOns folder replaced, WTF SavedVariables carried over
  (HelpMeDB -> ForesightDB) so pilot journals/probes survive.
- Historical entries below intentionally keep the HelpMe name.
- Character-frame toggle button relabeled "HM" -> "FS" (missed by the string sweep:
  it was a literal, not a name reference).
- HTML/CSS design replica of the full UI added at `mockups/foresight-ui.html`
  (panel as shipped + S2 tooltip-injection preview; repo-only, packager ignores it).

*Features:* CORE-bootstrap, QA-publish-train, UI-stats-panel

## 0.3.1 - 2026-10-10

Tamper/abuse hardening (threat model in DATAFLOW.md 4c; incident-to-gate applied).

- FIXED a real vulnerability: harvest.py executed SavedVariables Lua with os/io/python
  reachable - hostile crowd submissions could have run code on the harvesting machine.
  Now parsed in a neutered sandbox (os/io/require/load/package/debug/python nil,
  register_eval off, 20MB cap).
- GATE: `harvest.sandbox_selfcheck()` (5 hostile payloads must fail, benign must
  parse) wired into run_tests.py - a sandbox regression blocks the ship.
- Addon-side: SavedVariables load is now type-validated (`HM.initSavedVariables`);
  tampered/corrupted files degrade to defaults; collect store self-heals.
- Untrusted-input laws added to CLAUDE.md (data-only imports forever, k-of-n rule for
  crowd-sourced database changes). Selftest grows to 32 checks.
- Git repo created (root commit) with publishing scaffolding per DATAFLOW.md 4b:
  `.pkgmeta` (BigWigsMods packager; only HelpMe/ ships), `.gitignore` (DB2 cache and
  harvested account data stay local), README as the official-channels front door,
  `.gitattributes` line normalization. HelpMe.toc version stamp synced to the release
  (was stale at 0.1.0) and redeployed, gate green 32/32.

*Features:* QA-harvester, QA-selftest-harness, CORE-saveddb, QA-publish-train

## 0.3.0 - 2026-10-10

Crowd data-collection loop (pilot scale), copyable export, fancy panel skin, gated
deploys. First confirmed in-game run: 28/28 on a level-9 Shaman, and SavedVariables
persistence CONFIRMED on the live client (S3 item resolved).

- New `core/collect.lua`: session journal, PLAYER_LEVEL_UP stat journal, `/helpme
  verify` (automated S3 checklist: API shapes, live snapshot sanity, C_AssistedCombat,
  secret-values presence) and a talent tooltip probe capturing EVERY talent's in-game
  tooltip text - the authoritative data that settles the rank-scaling rule.
- New `ui/export.lua`: copyable scroll/EditBox window (`/helpme export`) - fixes
  "can't copy from the chat window"; `HM.serialize` for readable dumps.
- New `pipeline/harvest.py`: finds HelpMe SavedVariables across WoW installs, parses
  in a Lua VM, archives JSON to pipeline/collected/, prints verify summary, and runs
  rank-rule hypothesis voting (A: max-total vs B: per-rank) from probed tooltips.
- New `pipeline/deploy.py`: gate-then-copy deploy to the live install (release-train
  binding); verified: 20 files deployed to `_classic_beta_` AddOns.
- Stats panel reskinned: dark translucent card, class-color accents/title/top-strip,
  zebra rows, hover highlight, green/red colored what-if deltas - all code-drawn.
- Selftest grows to 30 checks (serialize, headless verify persistence).

*Features:* QA-collector, QA-verify-command, QA-harvester, QA-deploy, UI-export-window,
UI-stats-panel, CORE-bootstrap

## 0.2.0 - 2026-10-10

ECS-inspired stats panel + marginal stat conversions (UI pattern scan: Extended
Character Stats lineage - toggle button, collapsible-category side panel, per-character
state; mockup and mapping in DESIGN.md "UI map").

- New `ui/panel_model.lua` (pure, selftest-covered) + `ui/stats_panel.lua` (renderer):
  side panel docked to CharacterFrame with HM toggle button; sections Dimensions /
  Regen / Mechanics / What-if; collapse state persists per character; presumed-formula
  values marked `(p)`; secret/unavailable values render "-".
- What-if section is the differentiator vs ECS: live "+10 stat -> human terms" rows.
- Classic per-class primary-stat conversions added to the formula registry (AP per
  Str/Agi, Agi per crit%, Int per spell-crit%), applied as MARGINAL rates around the
  snapshot so game-reported AP/crit is never double-counted. Str/Agi/Int now move
  dimensions (Shaman demo: +10 Str = +6.45% melee DPS, +10 Sta = +5.56% tankability).
- Selftest grows to 28 checks.

*Features:* UI-stats-panel, DATA-formula-registry, MODEL-impact-diff, QA-selftest-harness

## 0.1.2 - 2026-10-10

- `/helpme talent` now accepts names (case-insensitive, partial match lists candidates)
  via new `HM.findTalents`; selftest grows to 21 checks.
- Shaman verified end-to-end in generated data (46 talents across 3 trees; Forever
  additions like Lava Burst present and mapped).
- Rank-scaling rule downgraded to `disputed-mixed-evidence`: classic-value comparison
  shows some talents store per-rank values, others max totals. Four named probe
  talents added to the S3 beta checklist.

*Features:* CORE-bootstrap, QA-selftest-harness, DATA-formula-registry

## 0.1.1 - 2026-10-10

Compliance audit + permanent gate (incident-to-gate: class = "a code change introduces
an automation call, protected-API use, or sandbox escape risking the account").

- Audited the full addon: zero automation/protected calls, zero sandbox escapes.
- New `pipeline/check_compliance.py`: static scan banning ~40 casting/targeting/
  movement/item-use/macro APIs and os/io/require/loadstring escapes; documented
  `-- compliance-allow:` mechanism for justified exceptions; TOC sanity checks.
- Wired into `run_tests.py` as the FIRST step of the ship gate (red blocks everything).
- Gate proven: planted CastSpellByName violation detected (exit 1), clean run green.
- Hardened gate output for BOM/cp1252 consoles (utf-8-sig reads, replace-errors stdout).

*Features:* QA-compliance-gate

## 0.1.0 - 2026-10-10

Foundation release: data pipeline, impact graph, character modelling, test harness.

- Data pipeline: fetch 14 Forever DB2 tables (build 1.60.1.70338) from wago.tools;
  generator computes talent->affected-spells via spell-family class masks (246/432
  talents auto-mapped, 186 flagged for curation) and emits Lua data tables
  (432 talents, 27 tabs, 3,448 player spells with cast/cost/tick/cooldown data).
- Discovered + encoded Forever client data layout: multi-rank talent values stored
  only on the rank-1 spell as max-rank totals; rank scaling shipped as
  "linearToMax-presumed" pending beta verification.
- Impact graph engine: typed modifier DAG (flat/pctAdd/pctMult/override), stacking
  groups, per-value breakdowns, cycle detection.
- Formula registry with confidence tags (classic regen formulas, swing time, armor
  mitigation, spell coefficients, talent rank rule).
- Loadout modelling: snapshot + what-if deltas (talents, stat changes), dimension
  scoring (7 lenses), diffing, and the "+2 Spirit -> human terms" explainer.
- Core addon: TOC (Interface 16001), secret-value guard layer, versioned SavedVariables,
  /helpme talent|stat|selftest commands.
- Headless test harness (lupa Lua VM): 19/19 selftest checks pass.

*Features:* DATA-pipeline-fetch, DATA-pipeline-generate, DATA-generated-tables,
DATA-formula-registry, DATA-overrides, GRAPH-impact-engine, GRAPH-dimensions,
MODEL-snapshot, MODEL-loadout-whatif, MODEL-impact-diff, MODEL-talent-summary,
CORE-bootstrap, CORE-guards, CORE-saveddb, QA-selftest-harness
