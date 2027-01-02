# Stat colors Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Color stat names on item tooltips: bright for the item's own stats, dim for what Rating Master adds, and the same in its summary, with every color changeable.

**Architecture:** One palette table feeds the profile defaults, the settings rows and the page. A new pure module, `NS.StatColors`, turns a stat and a line into colored text; `TipLines` and `TipView` call it through functions handed in by `ItemTip`, so they stay free of settings. EllesmereUI is asked through `NS.Compat` alone, and a small window asks the player once who colors.

**Tech Stack:** Lua 5.1, WoW Retail and WoW Forever, LibKa0s (vendored), Ace3.

**Spec:** `docs/superpowers/specs/2027-01-02-stat-colors-design.md`. Read it with this plan: its color table, settings table and wording are not repeated here.

## Global Constraints

- Branch `feat/2027-01-02-stat-colors`. No push, merge, tag or version bump without the owner's word.
- Gate before every commit, all three: `~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua`, the same with `KA0S_KIT_CLIENT=forever` before it, and `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0). They are independent, so run them at the same time. Below, **Gate** means these.
- No authored `.lua` over 1500 lines, no function above CCN 15. Never edit `libs/` or `tests/_kit/`.
- Never open RatingBuster's or StatLogic's source.
- A secret value is never compared, joined, measured or indexed. A tooltip line's text comes from `Compat.LineOf` alone.
- Player-facing words go through `NS.L` and into `locales/enUS.lua`. No stat name of the client's is typed in code.
- A default is written in `defaults/` only. Every file that is added goes in `RatingMaster.toc` with its load-order comment, and in `tests/test_loadorder.lua` where that lists it.
- Each new test carries a `-- red under:` note and is seen failing first.
- Written files land with LF: after the commit, `rm` the new file and `git checkout -- <file>`, or the eol test fails.
- Rating Master never writes an EllesmereUI setting.
- Commit messages end with the session's two attribution trailers.

## Review Focus

Found in the spec's silence; each has its test in the task named.

1. A color picked while a tooltip's text is kept: the next hover must show it, not the old one (Task 4).
2. A stat's name inside another word, or twice in one sentence ("Increases your hit ... white"): only the whole word, once (Task 2).
3. A line the client colored itself (`|c` in its own text): left as it is, with the added text still after it (Task 3).
4. The question open when a fight starts, the profile is switched or the addon is turned off: it goes away and does not count as asked (Task 7).
5. EllesmereUI present but its private entry missing, renamed or raising: no error and no question, and its stored choice is kept (Task 4).

## Files

| File | | Holds |
|---|---|---|
| `defaults/StatPalette.lua` | new | The palette: families, their labels, and each key's bright and dim. Before `defaults/Profile.lua` in the TOC |
| `modules/StatColors.lua` | new | Stat and line to colored text. After `modules/TipText.lua`, before `modules/TipView.lua` |
| `modules/ColorQuestion.lua` | new | When the question is asked, and what an answer does |
| `modules/ColorWindow.lua` | new | The two-step window. After `ColorQuestion.lua` |
| `settings/ColorRows.lua` | new | The rows of the Stat colors page. Before `settings/Pages.lua` |
| `tests/test_stat_colors.lua`, `tests/test_color_question.lua` | new | Their suites |
| `modules/LineText.lua`, `modules/TipLines.lua`, `modules/TipView.lua`, `modules/ItemTip.lua`, `core/Compat.lua`, `core/SkinSetup.lua`, `core/RatingMaster.lua`, `settings/Schema.lua`, `settings/Pages.lua`, `defaults/Profile.lua` | change | As each task says |

---

### Task 1: The palette and its defaults

**Files:** Create `defaults/StatPalette.lua`, `tests/test_stat_colors.lua`. Modify `defaults/Profile.lua`, `settings/Schema.lua` (`NS.ReadLive`), `RatingMaster.toc`, `docs/ARCHITECTURE.md`.

**Interfaces (Produces):**
- `NS.StatPalette.FAMILIES`: ordered list of `{ label = string, { key, bright, dim }, ... }`, the colors as `"RRGGBB"`, in the spec's order.
- `NS.StatPalette.Defaults() -> bright, dim`: two new tables, `[key] = { r, g, b, 1 }`, each part 0 to 1. This is the shape `settings/OptionsSetup.lua`'s `colorEncode` stores.
- `NS.defaults.profile.colors = { own = true, gives = true, summary = true, source = "ratingmaster", amounts = "signed", asked = false, bright = {...}, dim = {...} }`. `source` is `"ratingmaster"` or `"ellesmere"`, `amounts` is `"signed"` or `"game"`.
- `NS.Live.colors` (the group) and `NS.Live.stamp` (a number, one higher after every `NS.ReadLive()`).

- [ ] **Step 1: Write the failing tests**

```lua
test("palette_whole: every result of the catalog has one place in the palette, and nothing else does", function()
    local count = {}
    for _, family in ipairs(NS.StatPalette.FAMILIES) do
        for _, one in ipairs(family) do count[one[1]] = (count[one[1]] or 0) + 1 end
    end
    for _, row in ipairs(NS.Catalog.ROWS) do assertEqual(count[row.key], 1, row.key) ; count[row.key] = nil end
    assertEqual(next(count), nil)
end)
test("palette_defaults: the profile starts with the spec's colors", function()
    local c = NS.defaults.profile.colors
    local function hex(v) return ("%02X%02X%02X"):format(v[1] * 255 + 0.5, v[2] * 255 + 0.5, v[3] * 255 + 0.5) end
    assertEqual(hex(c.bright.intellect), "69CCF0")
    assertEqual(hex(c.dim.mana), "569CBD")
    assertEqual(hex(c.bright.spellDamage), "C77DFF")
    assertEqual(c.source, "ratingmaster")
    assertEqual(c.amounts, "signed")
end)
test("live_stamp: every settings write moves the stamp", function()
    local before = NS.Live.stamp
    NS.ReadLive()
    assertEqual(NS.Live.stamp, before + 1)
    assertEqual(NS.Live.colors, NS.db.profile.colors)
end)
```

- [ ] **Step 2: Run the suite.** Expected: the three fail, on `StatPalette` and `stamp` being nil.
- [ ] **Step 3: Implement.** All 49 rows come from the spec's table, copied by script from that file, not typed. Check the script's output has 49 rows.
- [ ] **Step 4: Add the deviation.** One row in `docs/ARCHITECTURE.md`, *Documented deviations*, for skinning-§7 and §9, with the reason in the spec's *Deviation from the standard*, decided by the owner 2027-01-02. Re-check trigger: the standard gains a rule for colors that carry meaning.
- [ ] **Step 5: Gate, then commit:** `SC-01: the stat palette, its defaults and the recorded deviation`

### Task 2: A name's place in a line

**Files:** Modify `modules/LineText.lua`. Create `modules/StatColors.lua`. Test: `tests/test_stat_colors.lua`.

**Interfaces:**
- Consumes: Task 1's palette and `NS.Live.colors`.
- Produces:
  - `LineText.Names(key) -> { string, ... }`: the client's own names for a result or an input, in lower case, no empty ones, kept after the first call. They are the strings of the row's `stats`; for `"Hit (Spell)"` also the turned form `"spell hit"`; for a `main` row the words `learnMain` uses for "Primary Stat"; for `manaRegen` and `healthRegen` also those of `mana` and `health`, since their sentences say only "Mana" and "Health"; for an input, its own and then those of its `gives`.
  - `StatColors.Code(key, bright) -> "|cffrrggbb"` from `NS.Live.colors`.
  - `StatColors.Paint(key, bright, words) -> string`: `words` in that color; from the first `" ("` on they are left outside it.
  - `StatColors.Spans(text, line, primary) -> { { from, to, key }, ... }` or nil. `line` is a reader's line (`gives`), `primary` is `Context.Get().primary` (1 Strength, 2 Agility, 4 Intellect). Sorted, never overlapping.

How `Spans` decides, in this order:

1. An input in `gives` stands for the results it gives. The keys are then taken in catalog order.
2. A name belongs to the first key that has it. Two exceptions: a name that both `fireResist` and `arcaneResist` hold is `spellPenetration`'s; a name that more than one `main` key holds is the one `primary` means, or the first when it is nil.
3. Names are looked for longest first, in the lower-case text, as plain text. A match counts only where no ASCII letter touches it on the side where the name itself has one. First match only. A place taken is not taken again.
4. Nothing found, and the text starts with an amount (`^[+-]?%d`): the rest after the amount is the name, unless it holds a digit or `|`. The same two exceptions choose its key.

- [ ] **Step 1: Write the failing tests.** A helper `spans(text, gives, strings)` answers `"name=key|name=key"` from the original text. Assertions:

| Test | Text | Gives | Expect |
|---|---|---|---|
| `span_short` | `+13 Intellect` | intellect | `Intellect=intellect` |
| `span_armor` | `92 Armor` | armor | `Armor=armor` |
| `span_sentence` | `Equip: Increases attack power by 44.` | attackPower, rangedAttackPower | `attack power=attackPower` |
| `span_shared` | `+10 Hit` | spellHit, rangedHit, hit | `Hit=hit` |
| `span_percent` | `Equip: Improves your chance to hit by 1.6%.` | hitPercent | `hit=hit` |
| `span_turned` | `Equip: Increases your spell hit rating by 16.` | spellHit | `spell hit=spellHit` |
| `span_two` | `Stamina +4 and Armor +32` | stamina, armor | `Stamina=stamina\|Armor=armor` |
| `span_resist_all` | `+10 to All Resistances` | the five resistances | `to All Resistances=spellPenetration` |
| `span_regen` | `Equip: Restores 5 Mana per 5 sec.` | manaRegen | `Mana=manaRegen` |
| `span_whole_word` | `Equip: The white wolf improves your hit, and hit again, by 1%.` | hit | `hit=hit`, and its place is the word after "your" |
| `span_none` | `Equip: Increases damage and healing done by magical spells and effects by up to 27.` | spellDamage, healing | nil |
| `span_korean` (koKR strings) | `체력 +7` | stamina | `체력=stamina` |
| `span_primary` (Retail, `SPEC_FRAME_PRIMARY_STAT = "Primary Stat: %s"`) | `+32 Primary Stat` | strength, agility, intellect, with primary 2 | `Primary Stat=agility` |

  And `paint_qualifier`: `StatColors.Paint("manaRegenResting", false, "MP5 (not casting)")` is `"|cff76a8c0MP5|r (not casting)"`.

- [ ] **Step 2: Run the suite.** Expected: each fails on `StatColors` being nil.
- [ ] **Step 3: Implement.** `LineText.Names` stands beside `learnRow` and uses the file's `global` and `beforeColon`.
- [ ] **Step 4: Gate, then commit:** `SC-02: where a stat's name stands in a line, from the client's own strings`

### Task 3: Colors on the item's lines

**Files:** Modify `modules/TipLines.lua`, `modules/StatColors.lua`. Test: `tests/test_tip_lines.lua`, `tests/test_stat_colors.lua`.

**Interfaces:**
- Consumes: `StatColors.Spans`, `.Code`, `.Paint`.
- Produces:
  - `StatColors.Line(text, line, primary, amounts) -> string`: the line with its names bright. With `amounts == "signed"`, on a line that starts with an amount, each signed amount is `|cff1eff00` for plus or `|cffff2020` for minus, and an unsigned first one is `|cffffffff`. Answers `text` itself when it holds `|c`, when `line.set == "inactive"`, or when no name was found.
  - `TipLines.Build(answer, opts)`, three new fields in `opts`, all optional: `own = fn(text, line) -> text`, `name = fn(key, words) -> words`, `silent = true` (add nothing after a line). Without them it answers what it does today. A line whose text does not change is not in `texts`.

Rules to keep:
- The added text becomes closed pieces, never one color inside another: gray amount, painted name, gray `", "`. With no `name` it stays today's single gray piece.
- Names come from every `give` of a line, also those `pointsOf` leaves out (a weapon skill, a percentage).
- `withColors`: when `texts[plain]` still starts with `plain`, we did not color the line, so the other addon's colors stay and what we add follows. Otherwise our text replaces the line. When the result equals the text on the tooltip, it answers nil.

- [ ] **Step 1: Write the failing tests** in `tests/test_tip_lines.lua`. They call `TipLines.Build` with `own` and `name` given by the test, and use the file's `vest()` and `recolor`:

| Test | Asserts |
|---|---|
| `colors_short_line` | `+13 Intellect` becomes green `+13`, space, `\|cff69ccf0Intellect\|r`, space, then gray `+195 `, `\|cff569cbdMP\|r`, gray `, `, gray `+0.22% `, `\|cffc5ae5aspell crit\|r` |
| `colors_line_alone` | `92 Armor` is in `texts` with nothing added, its amount white |
| `colors_sentence` | in "Equip: Increases your spell hit rating by 16." only `spell hit` is colored, and the amount is as the game wrote it |
| `colors_minus` | `-5 Intellect` has a red amount |
| `colors_amounts_game` | with `"game"`, `+13` has no color code |
| `colors_inactive_set` | the gray "(3) Set" line gets its added text and no color of ours |
| `colors_over_other_addon` | over EllesmereUI's colors, Intellect is ours and `c79c6e` is gone |
| `colors_other_addon_kept` | with no `own`, the first 37 characters are EllesmereUI's, as `lines_recolored` has it today |
| `colors_client_colored` | a line whose own text holds `\|c` is unchanged in front, with the added text after it |
| `colors_silent` | with `silent`, names are colored and nothing is added |
| `colors_once` | `Write` a second time on the same tooltip changes no text and answers 0 |

- [ ] **Step 2: Run the suite.** Expected: the new ones fail; the old ones pass, since `ItemTip` passes none of the three yet.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Gate, then commit:** `SC-03: item lines with their names in color`

### Task 4: Who colors, the kept text and the switches

**Files:** Modify `core/Compat.lua`, `modules/StatColors.lua`, `modules/ItemTip.lua`, `settings/ColorRows.lua` (new, the six plain rows only), `settings/Schema.lua` (`VALID_PAGES.colors`), `RatingMaster.toc`. Test: `tests/test_compat.lua`, `tests/test_tip_lines.lua`, `tests/test_item_tip.lua`.

**Interfaces:**
- Consumes: Task 3.
- Produces:
  - `Compat.EllesmereColors() -> boolean`: true only when `EllesmereUI._SimplifiedStats.Get("colors")` answers exactly `true`. Each step is type-checked, the call goes through `Compat.Try`.
  - `StatColors.Ours() -> boolean`: `colors.own` is on, and not (`colors.source == "ellesmere"` and `Compat.EllesmereColors()`).
  - Schema rows for `colors.own`, `.gives`, `.summary`, `.source`, `.amounts` and `.asked`, page `"colors"`. `asked` has `skipRender`, like `skin.pickerSeen`.

Changes in `ItemTip`:
- `linesOf` passes `own` when `Ours()`, `name` when `colors.gives`, `silent` when `lines.enabled` is off. It answers false when the text is off and `Ours()` is false.
- `moved` also compares `NS.Live.stamp` and, only while the source is `"ellesmere"`, `Compat.EllesmereColors()`. The stamp covers the nested colors. `seen.colors`, which holds the client's quality colors, is renamed `seen.quality`.
- `wanted(profile)` is true for `colors.own` too. The words in `barred` name all three switches.

- [ ] **Step 1: Write the failing tests**

| Test | Asserts |
|---|---|
| `compat_ellesmere_colors` | false with no `EllesmereUI`, with one without the entry, with `Get` no function, with `Get` raising, and with it answering `1`; true for `true` |
| `own_settings` | a hover with defaults colors `Intellect` bright and `MP` dim |
| `own_off`, `gives_off` | each switch off removes its own colors only; with both off the line is exactly today's text |
| `lines_off_still_colored` | with `lines.enabled` off, `+13 Intellect` is colored and adds nothing |
| `all_off_untouched` | with the text, the summary and `colors.own` off, `Counters()` shows no write |
| `color_change_shows` | `SetByPath("colors.bright.intellect", { 1, 0, 0, 1 })`, then a hover of the same item shows `ff0000` |
| `color_reset_shows` | the page's `RestoreDefaults` brings `69ccf0` back at the next hover |
| `source_ellesmere` | its names and amounts stay, and `MP` is still dim |
| `source_ellesmere_turned_off` | Color Stats goes off with no message: the next hover has our colors |
| `source_ellesmere_gone` | with `EllesmereUI` nil our colors are used, and the stored source is still `"ellesmere"` |
| `comparison_tooltip_colored` | the worn item's tooltip beside it has the same colors |
| `repeat_hover_no_garbage` | the existing repeat-hover test still passes with colors on, and again over EllesmereUI's colors |

- [ ] **Step 2: Run the suite.** Expected: the new ones fail.
- [ ] **Step 3: Implement.** Older tests that compare exact color codes, or turn "both" switches off, change because the spec changes them (`lines:` "quiet gray", `lines_recolored`, `tip_disabled_writes_nothing`). Change what each expects and name it in the commit message. Any other old test that fails is a bug in the change.
- [ ] **Step 4: Gate, then commit:** `SC-04: the switches, EllesmereUI asked through Compat, and kept text dropped on a change`

### Task 5: The summary

**Files:** Modify `modules/StatColors.lua`, `modules/TipView.lua`, `modules/ItemTip.lua` (`blockOf`). Test: `tests/test_item_tip.lua`, `tests/test_preview.lua`.

**Interfaces:**
- Produces:
  - `StatColors.Printed(item, columns) -> { [key] = true }`: every result that `item`, or an item in a column's `off`, holds in `stats` with a value other than 0, or gives on one of its `lines` (an input counts as what it gives; a line with `set == "inactive"` does not count).
  - `TipView.Build` takes `opts.name = fn(key, words) -> words`. Without it names are as today. It is used in `label(key)`'s place in all four layouts, in `group` and in `useText`. `group` keeps measuring the plain word.

- [ ] **Step 1: Write the failing tests**

| Test | Asserts |
|---|---|
| `summary_bright_and_dim` | an item printing Intellect, Spirit and Armor: those three bright; Mana, Mana per 5s and Spell crit dim |
| `summary_off_item_bright` | a stat only on the item that would come off is bright |
| `summary_layouts` | table, bars, gain, totals of a worn item and two slots each have the colored name, and amounts keep their tokens |
| `summary_use_row` | the "On use" row's own stat is bright, the rest of the row is unchanged |
| `summary_gain_breaks` | the gain layout breaks its lines in the same places with colors as without |
| `summary_switch` | with `colors.summary` off the view equals today's |
| `summary_inactive_set` | a stat only on an inactive set line is dim |
| `preview_matches` | the live preview shows the same colors as a hover, and a changed color at once |

- [ ] **Step 2: Run the suite.** Expected: the new ones fail.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Gate, then commit:** `SC-05: the summary's names in the same colors`

### Task 6: The Stat colors page

**Files:** Modify `settings/ColorRows.lua`, `settings/Pages.lua`, `locales/enUS.lua`. Test: `tests/test_pages.lua`, `tests/test_settings.lua`, `tests/perf_settings.lua`.

**Interfaces:**
- Consumes: `NS.StatPalette.FAMILIES`, `Compat.EllesmereColors`.
- Produces: page `{ key = "colors", name = L["Stat colors"], ... }` right after `lines` in `NS.FEATURE_PAGES`; `page.pair`, passed on as `H.RenderTabbedSchema(c, page.key, page.after, page.pair)`.

Rows, all in the group General: the switches as in the spec's settings table, then for each family a `subgroup` with a bright and a dim `color` row for each stat, next to each other, `hasAlpha = false`. Labels: the stat's catalog label, and `L["%s, softer"]` of it. Color rows have `offered` from `Catalog.Has(key)`.

`disabledIf`: `colors.gives` while the text and the summary are both off; `colors.summary` while the summary is off; `colors.amounts` while `StatColors.Ours()` is false. `colors.source` has `offered = Compat.EllesmereColors`, and `page.pair["colors.source"]` draws the button `L["How to turn EllesmereUI's off"]`, which calls `NS.ColorWindow.Show(2)` (Task 7; until then a click does nothing). The page is drawn again on show when `EllesmereColors()` is not what it was drawn with.

- [ ] **Step 1: Write the failing tests:** the page order is `General|Item lines|Stat colors|Summary|Stats|Comparison|Upgrade figure|Profiles`; every color row is on the page once per client, Spirit not on Retail and Mastery not on Forever; each stat's bright and dim stand in one row; *Colored by* is there only while Color Stats is on, and comes and goes when the page is shown again; Defaults resets a changed color and the switches; changing a bright color leaves its dim one.
- [ ] **Step 2: Run the suite.** Expected: the new ones fail.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Measure.** Add `colorsOpen` and `colorsRedraw` to `tests/perf_settings.lua` and run `~/.claude/dev-copilot/bin/ka0s-bounded lua tests/perf.lua` on both clients. About 90 swatches are drawn at once. If opening is over its time budget, draw the families a few a frame, as the Stats page does with its rows. Do not raise a time budget.
- [ ] **Step 5: Gate, then commit:** `SC-06: the Stat colors page`

### Task 7: The first-time question

**Files:** Create `modules/ColorQuestion.lua`, `modules/ColorWindow.lua`, `tests/test_color_question.lua`. Modify `core/SkinSetup.lua` (`pickerSpec().onClose`, `NS.OfferSkinPicker`), `core/RatingMaster.lua` (`OnEnable`, `reloadProfile`), `core/Constants.lua` (the window's sizes and its `DIALOG` layer), `locales/enUS.lua`, `RatingMaster.toc`.

**Interfaces:**
- Consumes: `Compat.EllesmereColors`, `NS.SetByPath`, `NS.FadeShow/FadeHide/Fader`.
- Produces:
  - `NS.ColorQuestion.Login()`: once per login. Notes whether the question is due, and asks in the idle moment after it (`Stepper.WhenIdle("RatingMaster:statColors", ...)`, or a 2 second timer without the library).
  - `NS.ColorQuestion.PickerClosed()`: called from the picker's `onClose` after it marks itself seen. Asks when it was due at this login.
  - `NS.ColorQuestion.Answer(source)`: writes `colors.source` and `colors.asked = true`.
  - `NS.ColorWindow.Show(step)`, `.Hide(quiet)`, `.Frame()`.

Due means: standing up, `colors.own` on, `colors.asked` false, `EllesmereColors()` true. It waits while `skin.pickerSeen` is false, and in combat until `PLAYER_REGEN_ENABLED`. A quiet hide (combat starting, stand-down, profile change) is not an answer. After a fight the question comes back; after a profile change it is asked at the next login.

The window follows `modules/Preview.lua`'s title bar, close mark and skin calls, and `TradeCraft/modules/ProfessionChooser.lua` for a standalone one: `DIALOG`, toplevel, clamped, movable, in `UISpecialFrames`. Step 1 has two choices with Rating Master picked, each with a sample line in its own colors, and *Continue*, which calls `Answer` with the choice and closes the window or goes to step 2. Step 2 has the spec's three steps, the live line and *Done*. Closing at step 1 is `Answer("ratingmaster")`. The live line is read every 0.5 seconds by a repeating timer that runs only while step 2 is shown. Opened from the settings page at step 2, it writes nothing.

- [ ] **Step 1: Write the failing tests**

| Test | Asserts |
|---|---|
| `question_once` | asked at the first login, not at the second |
| `question_not_due` | not asked with Color Stats off, with `colors.own` off, without EllesmereUI, or while disabled |
| `question_after_picker` | with `pickerSeen` false the window comes only after the picker closes |
| `question_later_on` | Color Stats turned on during the session asks nothing until the next login, also when the skin picker is opened and closed |
| `question_combat` | due in combat: shown after `PLAYER_REGEN_ENABLED`. Open when a fight starts: hidden, `asked` still false, back afterwards |
| `question_escape` | Hide from outside counts as asked and keeps `"ratingmaster"` |
| `question_ellesmere` | choosing it stores `"ellesmere"` and closes without step 2 |
| `question_steps` | Rating Master goes to step 2; the live line changes when Color Stats goes off; *Done* works with it still on |
| `question_profile_switch` | open during a switch: hidden, and neither profile is marked asked |
| `question_stand_down` | `/rtm disable` hides it, and no timer is left running |
| `steps_from_settings` | opened from the page, closing it changes no setting |

- [ ] **Step 2: Run the suite.** Expected: the new ones fail.
- [ ] **Step 3: Implement.** Set `colors.asked = true` where `tests/run.lua`, `tests/perf.lua` and `tests/test_launcher.lua` set `skin.pickerSeen`, if a suite needs it.
- [ ] **Step 4: Gate, then commit:** `SC-07: who colors the stats, asked once`

### Task 8: Documents, measurements and the last check

**Files:** `docs/settings-panel.md`, `schema.md`, `data-flow.md`, `compat-layer.md`, `known-limitations.md`, `module-map.md`, `performance.md`, `smoke-tests.md`, `test-cases.md`, `ARCHITECTURE.md`, `DEPENDENCIES.md`, `README.md`, `modules/Diagnostics.lua` with `tests/test_diagnostics.lua`.

- [ ] **Step 1: The report.** A failing test, then one line in the diagnostics report: the source, whether Color Stats is on, and the three switches.
- [ ] **Step 2: Documents.** The spec's limits go in `known-limitations.md`, plus three found while planning: EllesmereUI's line merging, like its shortening, leaves lines we do not understand; the live preview never shows EllesmereUI's colors; a name such as "Mana Regeneration" that the sentence words differently is colored only on the part found. The module headers of `TipLines.lua` and `TipView.lua` name the new options. The README gets a short part on the colors and the EllesmereUI question.
- [ ] **Step 3: Smoke rows** `COLOR-1` to `COLOR-8` in `docs/smoke-tests.md`, in the file's format, with blank results: the mockup's cloak with Color Stats on and off; a bag item held for ten seconds with no flicker; the question with each choice; closing it with Esc; a color changed and seen at the next hover; a Retail item with Mastery; the summary's four layouts; *Colored by* and its button.
- [ ] **Step 4: Measure** `lua tests/perf.lua` on both clients. An explained byte or API ceiling may be pinned again and is reported to the owner. A time budget that is over is fixed, not raised.
- [ ] **Step 5: Gate,** and `/dev-copilot:wow-automated-tests trial` for functions above CCN 15.
- [ ] **Step 6: Commit:** `SC-08: documents, smoke rows and measurements`. Then give the owner the smoke rows. Push and merge only on their word.
