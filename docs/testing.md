# Testing — Ka0s Rating Master

## The headless suite

```sh
lua tests/run.lua                               # the Retail profile (the default)
KA0S_KIT_CLIENT=forever lua tests/run.lua       # the WoW Forever profile
lua tests/run.lua --list                        # the case inventory, written to docs/test-cases.md
```

Rating Master ships on Retail and WoW Forever, so **both profiles are the commit gate** (clients-§6):
each run must end with 0 failed. Long runs go through the bounded runner,
`~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua`.

The harness is the vendored LibKa0s testkit in `tests/_kit/` (from LibKa0s v1.149.0; never edited: a
kit problem is fixed upstream and re-vendored). `tests/run.lua` loads `libs/LibKa0s/LibKa0s.xml`'s
files and the TOC's files into one shared mocked environment (over `tests/wow_mock.lua`, a thin
extender of the kit's base mock), runs `OnInitialize`, and declares every suite: the addon's own under
`tests/` and the kit's (`test_diagnostics_contract`, `test_eol`, `test_prose`, `test_layout_cap`,
`test_lizard_sighted`, `test_skin_values`, `test_skin_switch`, `test_client_globals`,
`test_toc_paths`, `test_foreverdb_loads`) by directory. `test_prose`'s per-file, per-word waivers live
in `tests/prose_waivers.lua`, each with its reason.

Two `test_vendor_sync` cases need the LibKa0s checkout beside this one (`../LibKa0s`). Without it, as in a git worktree
elsewhere, they are skipped and the run passes two cases fewer than `docs/test-cases.md` counts.

A case that needs its own addon (its own slash tables, a reset profile) builds one
through `T.newAddon`, `T.bootAddon` or `T.enableAddon`, each over a fresh mock.

| Suite | Covers |
|---|---|
| `test_loadorder` | the runner's load lists, the TOC's dual-client shape, the client read in Compat alone |
| `test_schema` | the frameless Master controls, every row against the defaults tree, the write seam, the minimap inversion, Reset all in combat |
| `test_pages` | the eight pages in order, each tab drawn, every row in one of them |
| `test_settings` | each row of the feature pages changes the next tooltip, the list of stats and your weights, the questions before something you made is lost |
| `test_testmode` | test mode's one switch and its message, General visibility in and out of combat |
| `test_locale` | enUS carries every routed key and nothing else |
| `test_database` | the migration runner, the store's own name, the per-client default skin |
| `test_bus` | the message catalog |
| `test_slash` | `NS.COMMANDS`, the reserved verbs, `slash_rtm_registered`, `slash_rm_not_registered` |
| `test_compat` | the client key per profile, the combat read, the secret guard |
| `test_catalog` | every catalog row whole, `catalog_clients` |
| `test_reader` | an item's stats, each once, and what is not counted, over the client strings in `fixture_item_strings.lua` and items off the Forever probe |
| `test_context` | when your character is read again, combat, and what the signature follows (character in `character.lua`) |
| `test_converter` | every conversion on both clients, the probe's rating figures, racial traits, missing functions, secrets, level 1 |
| `test_comparer` | every slot rule, both hands, unique items, broken set bonuses, the better of two (character in `character.lua`) |
| `test_score` | the figure from Pawn and from your weights, which one is used, a Pawn string read in (`fake_pawn.lua`) |
| `test_answer` | a link through the whole pipeline, and when a kept answer is let go |
| `test_use_effects` | "Use:" effects: reading the amount in several languages, the data's shape, the figure with each source, the tooltip's lines |
| `test_stat_lists` | what each class and build sees by default, eight always at most, and an edited list |
| `test_item_tip` | the block end to end on a stand-in tooltip (`mock_tooltip.lua`): layouts, full detail, when it is drawn and when not |
| `test_tip_lines` | the text after a stat on an item's own lines: which lines, how many results, never twice, secret lines, German strings |
| `test_stat_colors` | the palette whole, a name's place in a line in several languages, amounts, and what an item prints |
| `test_color_question` | who colors the stats: when it is asked and when not, each way out of it, and the steps' live line |
| `test_tip_compare` | the game's own changes taken off a worn item's tooltip, those lines alone, and left there when they do not read as expected |
| `test_debug_lines` | what the debug log tells of the core flow, a line for each tag and only when it changes; nothing built with logging off; no hidden value shown |
| `test_preview` | the live preview: where and when it shows, what it follows, a sample for every state and class, and that none reaches the client |
| `test_talents` | every talent and racial row whole and sourced |
| `test_launcher` | the logo files, the broker object and its two-entry menu |
| `test_probe` | `/rtm probe` and its two other forms: what is saved, what is refused, no secret stored |
| `test_skinsetup` | the skin owner, the picker's preview, `/rtm skin` |
| `test_perf` | the harness is wired and no bucket is declared without a case that reaches it |
| `test_surface_parity` | every degradation stub against the live surface (testing-§8) |
| `test_vendor_sync` | `libs/LibKa0s/` and `tests/_kit/` byte-identical to the tag (testing-§11) |
| `test_disabled` | slash-commands-§7's ten steps |
| `test_diagnostics` | this addon's report sections |

## Offline performance

`lua tests/perf.lua`, and again with `KA0S_KIT_CLIENT=forever`, outside the gate. It exits 1 on a breach. The scenarios and
their figures: [performance.md](performance.md).

## Lint

```sh
~/.claude/dev-copilot/bin/ka0s-bounded luacheck .
```

0 warnings and 0 errors is the gate. `.luacheckrc` names every global the addon reads or writes.

## In the game

[smoke-tests.md](smoke-tests.md) is the owner's list, most important checks first.
[forever-probes.md](forever-probes.md) and [retail-probes.md](retail-probes.md) ask the client what its functions answer.

## The automated-test record

`tests/_kit/run-automated-tests.sh` runs lint, tests, perf and complexity and writes a bundle under
`docs/automated-tests/`. See [automated-tests/README.md](automated-tests/README.md).
