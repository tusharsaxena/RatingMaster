# Common tasks — Ka0s Rating Master

## Add a setting

- Add its default to `defaults/Profile.lua`.
- Register its row in the page file (`settings/General.lua`, or `settings/PageRows.lua` for the feature pages)
  with a `group`, a `label` and a `desc`. The `desc` says the default, and the row it needs if it can be idle.
- Give it an `onChange` if something must react, and add the reaction to the module it belongs to.
- For a feature page, add the value and the hover that show it to `CASES` in `tests/test_settings.lua`.
- Run `lua tests/run.lua`: `test_schema` holds every row to the defaults tree, `test_settings` to a change in the tooltip.

## Add a slash verb

- Add `{verb, L["..."], handler}` to `NS.COMMANDS` in `settings/Slash.lua`.
- Add the description to `locales/enUS.lua` (`test_locale` fails until you do).
- If it is a feature verb, `test_disabled` checks it refuses on one line while disabled.
- Add the row to `docs/slash-dispatch.md`.

## Add a message

- Add it to `NS.MSG` in `core/Bus.lua` as `Ka0s_RatingMaster_<PascalCase>`.
- Subscribe from a module's own bus target (`NS.NewBusTarget()`), never the addon object.

## Add a locale string

- Route it through `L["..."]`, the key being the English text, and add `L["..."] = true` to
  `locales/enUS.lua` in key order.

## Add or refresh a WoW Forever talent

- Look the talent up in the client's data at wago.tools: `SpellEffect` for what it does, `TraitDefinitionEffectPoints`
  and `CurvePoint` for the percentage at each rank. No source, no row: list it in `docs/known-limitations.md`.
- Add a `raises` or `turns` line to `defaults/Talents_Forever.lua`, and move `BUILD` when every row was read again.

## Read another percentage line

- Find a spell with those words in `Spell` at wago.tools, and look its translations up too: when they differ, name one
  spell for each wording. Add a `percentInput` line to `defaults/Catalog.lua` with the results it is for.

## Refresh the use effects

- At wago.tools, for each client's build, take the spells `ItemEffect` starts with a use (`TriggerType` 0), and their rows in
  `SpellEffect`, `SpellMisc`, `SpellDuration` and `SpellCooldowns`. The item's own cooldown in `ItemEffect` comes first, then its
  category's, then the spell's.
- Keep one that raises stats of the catalog by one amount for two minutes at most. Leave out what stacks, fades, is random or is for
  others. Name other numbers its description prints after `not`, and add `more` when it promises more under a condition.
- Try each row on the description in the other languages: with the seconds and the named numbers taken out, one amount has to be
  left. Move the two builds in the header of `defaults/UseEffects.lua`.

## Refresh which class can use what

- Read `SkillRaceClassInfo` for each client's build at wago.tools. A class counts when any row of the skill has its bit,
  whatever the row's level or availability. Edit `defaults/Proficiency.lua` and move the build in its two links.

## Add a perf bucket

- Declare it in `core/PerfSetup.lua`, bracket the code in the gated shape (performance-§2), and add a
  case to `tests/test_perf.lua` that reaches it.
