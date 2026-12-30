# Findings — Ka0s Rating Master, 2026-12-30

**Verdict: minor issues.** Nothing blocks a release. Two Medium and six Low findings.

**Scope:** `all`, the whole RatingMaster repo at `fa1ed47` (branch `feat/2026-12-30-review-audit`), both clients.
Vendored code (`libs/`, `tests/_kit/`) was compared with its source and not reviewed line by line.
Profile: `wow`, kind `addon`. The audit in `docs/audits/2026-12-30-2/` was written by another agent at the same time and is not
covered here.

## Measurement run

All of it was run today in this worktree, with output outside the repo. `B` is `/home/tushar/.claude/dev-copilot/bin/ka0s-bounded`.

| Suite | Result | Command |
|---|---|---|
| lint | pass, 0 warnings / 0 errors in 100 files | `B luacheck .` |
| tests, Retail | pass, 430 passed, 0 failed, 3 skipped, 433 total | `B lua5.1 tests/run.lua` |
| tests, WoW Forever | pass, 430 passed, 0 failed, 3 skipped, 433 total | `KA0S_KIT_CLIENT=forever B lua5.1 tests/run.lua` |
| offline perf, Retail | pass, 15 budget checks, 0 over | `B lua5.1 tests/perf.lua` |
| offline perf, WoW Forever | pass, 15 budget checks, 0 over | `KA0S_KIT_CLIENT=forever B lua5.1 tests/perf.lua` |
| complexity | pass, 1938 functions, average CCN 2.6, highest 15, 0 warnings | `B bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` |
| vendored library and kit | pass, no file differs from the LibKa0s tag `v1.149.0`; the only differences are icons and WoW Forever data left out | `git archive v1.149.0 LibKa0s testkit`, then `diff -rq` |
| mutation sample | 15 chosen changes tried on both clients, 14 not noticed (F-002) | done in a copy of the repo |
| fuzz | 7,200 random swaps (18 class and client pairs) through `Answer.Make` and `ItemTip.Build`: no error, no NaN or infinite number | done in a copy of the repo |

- The three skips: two vendor-sync cases (LibKa0s is not beside this worktree; the comparison above was made by hand instead)
  and one diagnostics case that does not apply. Beside LibKa0s the count is 432 passed and 1 skipped, as the README badge says.
- No in-game check was run.
- **No committed file disagrees with today's run.** `docs/test-cases.md` matches `--list`. The newest automated-test bundle measured
  `35e35e2`, three commits before this one.
- **Cross-addon:** the 22 roster addons plus this one. No slash root is used twice (`rtm` and `ratingmaster` are this addon's alone), no
  `SLASH_*` global is set by hand, all 23 carry the same LibKa0s minors (WoW Forever data files left out), and every shared library file is byte-identical. One other addon
  names v1.150.0 in its `CLAUDE.md` where the rest, this one too, name v1.149.0.
- **Standards cross-check** of every proposed fix: done, against the Ka0s WoW Addon Standard v2.153.1 (sibling checkout, clean and at
  `origin/master`, `2a41941`). It is not a compliance audit.
- Blizzard's `TooltipComparisonManager` was read for both clients. What `core/CompatCompare.lua` assumes about it holds.

## Medium

### F-001 A party or raid member's change of specialization throws away what is known about you `[correctness]` `[perf]`

- **Where:** `modules/Context.lua:258` `function NS.addon:OnCharacterChanged(event)`, and `modules/Preview.lua:277`
  `function NS.addon:OnPreviewCharacter() draw() end`.
- **Problem:** `PLAYER_SPECIALIZATION_CHANGED` names a unit and also comes for others in your group. Neither handler looks at it,
  though `UNIT_STATS` is filtered by `Context.MayBeYou` a few lines on.
- **Impact:** every kept answer is dropped, your talents are walked again, and your numbers count as provisional until your own next
  stat event, which drops the answers a second time. With the live preview open it is redrawn too. The numbers shown stay right.
- **Shown by:** firing the event for `party2` changed `Context.Signature()` on both clients (it now ends in `settling`) and cost one
  talent walk on WoW Forever. `tests/test_context.lua` covers another unit's `UNIT_STATS` alone.
- **Reachability:** any player in a group, on default settings, each time somebody else in it changes specialization. That the client sends
  it for group members is from its documented unit argument; it was not seen in the game here.

### F-002 The suite does not notice when several things players rely on are broken `[tests]`

- **Problem:** each change below was made in a copy, one at a time, and all tests stayed green on both clients.
- **Impact:** a later edit can break any of these unseen. The first is a setting on the General page.
- **Reachability:** the test suite only. The shipped code is correct in every row. Medium is the cap for that.

| # | Where | Change nobody noticed |
|---|---|---|
| a | `modules/ItemTip.lua:167` `return NS.MayShow() and wanted(...)` | General visibility ignored: the text is drawn with Never, or in a fight with Out of combat |
| b | `modules/TipView.lua:207` `if not (gains[1] or losses[1] or others[1])` | Gain and lose: "No change" printed under a list that has only gains, or only losses |
| c | `modules/TipView.lua:385` `if not run.view.title and run.view.badge` | No room kept for the badge when the heading is off |
| d | `modules/TipText.lua:180` `a.kind == b.kind and a.percent == b.percent` | Two places with the same figure: no badge |
| e | `modules/Reader.lua:105` `if read.use or line.gray then return false end` | A second or a grayed "Use:" line vanishes and is not listed as not counted |
| f | `settings/PageRows.lua:20` `blockOff() and linesOff()` | A row that needs either part is grayed when one is off |
| g | `settings/PageRows.lua:59` `get("summary.layout") ~= "table"` | Show is grayed for Table and open for the other two |
| h | `settings/PageRows.lua:111` `get("upgrade.source") == "off"` | Count use effects is grayed the wrong way round |
| i | `settings/StatsPage.lua:161` `if not StatsPage.Move(shown, from, to) then paint() end` | A drag that changes nothing leaves the list as it was dropped |
| j | `modules/TipCompare.lua:60` `if textOf(tip, header + 1) == BLANK and ...` | The blank line before the second item's name is not checked before lines are emptied |
| k | `core/CompatStats.lua:185` and `:192` | Colors that are not quite gray, or not quite red, pass for it |
| l | `core/CompatPawn.lua:32` `if not ok or Compat.IsSecret(got)` | A hidden value from the library's reads is passed on |

Row b is two of the fourteen changes, and so is row k.

## Low

### F-003 With the addon off, the settings pages show the build you had before `[correctness]`

- **Where:** `modules/Context.lua:242` `function Context.Get()`, read by `settings/Builds.lua:43` and `settings/Pages.lua:61`
  `if mine.build and mine.build ~= NS.Context.Get().build then H.RefreshPanel(ctx, true) end`.
- **Problem:** while the addon stands down it hears no event, so nothing marks the character as changed and `Context.Get` keeps answering
  the old one.
- **Impact:** the Stats and Upgrade figure pages offer your old specialization as yours, so a list or weights changed there land on
  the wrong build. `/rtm diagnostics` names the old build too. Turning the addon on again puts it right.
- **Shown by:** `MAGE:64`, addon off, specialization changed to 63: `Context.Get().build` still answers `MAGE:64`; `MAGE:63` once it is on.
- **Reachability:** a player who hovered an item or opened one of those pages, turned the addon off, changed specialization or talent
  tree in the same session, and then opens one of them.

### F-004 An effect whose words never arrive hides the whole item `[error-handling]`

- **Where:** `modules/Reader.lua:124` `if rest == "" then read.pending = true end`, and `modules/Reader.lua:272`
  `if read.pending or awaited(read, missing) then return nil, "pending" end`.
- **Problem:** a line of "Equip:" and nothing after it makes the item pending each time it is read, with no limit. The other wait, for a
  percentage's words, gives up after ten and lists the line as not counted.
- **Impact:** such an item never gets a block or any text, and nothing says why.
- **Shown by:** a vest with +7 Stamina and an empty "Equip:" line was still pending after 200 reads.
- **Reachability:** anyone hovering an item whose effect the client has no description for. **Unverified** that such an item exists today.

### F-005 Pawn is given the same points twice when two use effects overlap in part `[correctness]`

- **Where:** `modules/Score.lua:210` `local function whole(left, row)` and `modules/Score.lua:231`
  `if pawnName[key] then out[pawnName[key]] = n end`.
- **Problem:** Pawn's name for several of our stats is used only when all their amounts are equal. Otherwise each goes over
  whole, though Pawn's `Ap` and `HitRating` already count for the others.
- **Impact:** the figure is off for that swap. 10 attack power and 15 ranged attack power go over as `Ap=10 Rap=15`, 25 points for a hunter
  instead of 15. 10 spell damage and 25 healing go over as `SpellDamage=10 Healing=25`, which a scale with only a `SpellPower` weight
  values at nothing.
- **Shown by:** `Score.ForPawn` called with those points.
- **Reachability:** a Pawn user hovering a two-hander while wearing a main-hand and an off-hand item that both have a counted use effect,
  one of them for part of the stats. Rare: every single effect gives one amount. No such pair was looked for.

### F-006 The owner of a tooltip is read without protection `[error-handling]`

- **Where:** `core/CompatTooltip.lua:75` `return ok and type(owner) == "table" and type(owner.UpdateTooltip) == "function"`.
- **Problem:** `GetOwner` is called under `pcall`, but the field is read outside it, and reading a field of a forbidden frame raises.
  `modules/ItemTip.lua:202` asks this before it checks whether the tooltip shows an item at all.
- **Impact:** a Lua error on each press and release of the full-detail key.
- **Shown by:** an owner whose fields raise made `Compat.RefillsItself` raise.
- **Reachability:** a player pressing Shift, out of combat, while the ordinary `GameTooltip` is owned by a forbidden frame.
  **Unverified** that the client ever does that; the tooltip itself is checked for it.

### F-007 The disabled test counts the settings window it says it leaves out `[tests]`

- **Where:** `tests/test_disabled.lua:24` `if f ~= M.SettingsPanel and parent == nil or parent == M.UIParent then out[f] = true end`.
- **Problem:** `and` binds first, so the exception never applies: the settings window's parent is `UIParent`.
- **Impact:** step 5 passes only because an earlier suite left that window open. With it closed first, the case fails with "a frame survived
  the stand-down". Then the check "the picker is on screen" (line 116) could also pass on the settings window alone.
- **Reachability:** the test suite only; the shipped code is correct.

### F-008 Two exported functions have no caller `[dead-code]`

- **Where:** `settings/Schema.lua:236` `NS.ResolvePath        = SchemaLib.Read` and `core/SkinSetup.lua:58` `function NS.SkinPanelIgnored()`.
- **Problem:** `git grep -n` for each name over the tracked files, `docs/audits` and `docs/automated-tests` left out, finds the definition alone.
- **Impact:** none at run time; they read as if something used them.
- **Reachability:** no runtime effect.

## Upstream

None.

## Looked at and dropped

- A bar keeping the old skin's texture: LibKa0s records each `BarTexture` call and paints it again when the skin changes.
- A width in a client format string ("%5.1f") taken for an argument's number: no client string that this addon reads is known to have one.
- Ten tries for a late Pawn figure, and ten for a spell's words: both are written down as limits.
