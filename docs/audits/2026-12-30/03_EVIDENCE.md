# Evidence: Ka0s Rating Master, 2026-12-30

Lines are at `51cf25a`, before the fixes. `B` stands for `~/.claude/dev-copilot/bin/ka0s-bounded`.

## Mechanical checks

| Check | Command and scope | Result |
|---|---|---|
| Suite, Retail | `lua tests/run.lua` at `38ddcc0` | 389 passed, 0 failed, 3 skipped, 392 total |
| Suite, WoW Forever | `KA0S_KIT_CLIENT=forever lua tests/run.lua` at `38ddcc0` | the same |
| Lint | `B luacheck .` at `38ddcc0`; excludes `libs/`, `tests/_kit/`, the frozen bundles, `_dev/` | 0 warnings, 0 errors in 97 files |
| Frame budgets | `lua tests/perf.lua`, both profiles, at `38ddcc0` | 15 checks, 0 over, on each |
| Complexity | the vendored runner at `38ddcc0` | 0 warnings, max CCN 15, 12495 NLOC in 1806 functions, 0 blind files |
| Library payload | `diff -rq --strip-trailing-cr` of `git archive v1.149.0` against `libs/LibKa0s` | No differing file, nothing extra. Missing: the undeclared icons, the sounds and the ForeverDB files, as `CLAUDE.md` declares |
| Test kit | the same against `tests/_kit` | Empty |
| Icons | the `LibKa0s icons:` line against `libs/LibKa0s/media/icons` | 14 declared, 14 shipped |
| Quirks blocks | `diff` of each vendored block with `client-quirks.md` and `forever-quirks.md` at v2.152.0 | Both identical |
| Line endings | `git ls-files --eol` | 0 strays |
| LOC | `wc -l` over the authored `.lua` | Largest 582 |

The suite's two vendor cases skipped, since no LibKa0s checkout sits beside this worktree. The two `diff` rows above stand in for them.

## The findings

- **RTM-001.** `tests/perf.lua` names `testModeToggle`, `previewRedraw`, `previewValues`, `reportDiagnostics` and the hovers, and no settings page. The pages: `settings/StatsPage.lua:193` `function StatsPage.Render(ctx)`, `settings/WeightsPage.lua:174` `function WeightsPage.Render(ctx)`. Measured by the new scenarios: 25 widgets for the first draw of *Stats*; 78 on Retail and 122 on WoW Forever for a click onto *My weights* with a weight on every stat.
- **RTM-002.** `grep -n 'Fixed by design' docs/settings-panel.md`: no hit.
- **RTM-003.** `settings/OptionsSetup.lua:48` has `getLSM`, and `grep -nE 'fontPreload|skinPickerWarm'` over `settings core` has no hit. `libs/LibKa0s/Options.lua:441-445` says what happens without it: "the picker's show loads the faces itself".
- **RTM-004.** `git grep -n assertDisplayGlyphs -- tests ':!tests/_kit'`: no hit. The guard's hits once called: `modules/LineText.lua:33` (U+202F), `modules/LineText.lua:323` (U+FF0C and U+3001), `modules/TipLines.lua:115` (U+3002). All are compared with the client's text and never set on a font string.
- **RTM-005.** `docs/ARCHITECTURE.md:175`: "The roster (`standards/ADDONS.md` in WowAddonStandards lists every addon of the collection)" in the Rule column.
- **RTM-006.** `modules/Probe.lua:132` `local function store(list, record)` is the only writer of `global.probe`; `docs/schema.md:36` names the file alone.
- **RTM-007.** `git grep -n -i hud -- docs` outside the vendored quirks blocks: no hit. `git grep -n 'CreateFrame(' core modules settings` finds the preview's frames and the drag list's host, none on `UIParent`.
- **RTM-008.** `git grep -n OpenTimer -- core modules settings` finds only the library-absent stub, `core/DebugLogSetup.lua:74`.
- **RTM-009.** `README.md:8` links `docs/automated-tests/RESULTS.md`; `docs/automated-tests/` held `README.md` alone.
- **RTM-010.** `docs/smoke-tests.md` PREV-1 to PREV-6: the title bar is dragged in PREV-4 and read in none.
- **RTM-011.** `core/RatingMaster.lua:210` `NS.MaybeShowSkinPicker()`, the last act of `addon:OnEnable`. The same call stands in `../BetterWho/core/BetterWho.lua:243` and `../SearchMaster/core/SearchMaster.lua:233`.

## Blizzard code behind the hooks

Read at `live` 1b7e7107d1 and `forever` 2b3f09328b of `Gethe/wow-ui-source`. The lines are the same on both.

- `Interface/AddOns/Blizzard_SharedXMLGame/Tooltip/TooltipComparisonManager.lua:219`: `function TooltipComparisonManager:SetItemTooltip(isPrimaryTooltip)`, called at 171 and 172, before `AnchorShoppingTooltips` at 173 sizes the tooltips. `core/CompatCompare.lua` post-hooks it.
- `Interface/AddOns/Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua:241`: `function TooltipDataHandlerMixin:ProcessInfo(info)`, which every `Set...` call ends in. `core/CompatTooltip.lua` post-hooks it on `GameTooltip` and `ItemRefTooltip`.
