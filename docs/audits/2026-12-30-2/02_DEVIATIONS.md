# Deviations: Ka0s Rating Master, second audit of 2026-12-30

Measured against standard v2.153.0. The grade says what can go wrong for a player, not how strong the rule is, so a MUST
can be Low.

| | High | Medium | Low | Info | Total |
|---|---|---|---|---|---|
| Roots (the headline) | 0 | 0 | 11 | 4 | **15** |
| Roots and dependents | 0 | 0 | 11 | 4 | **15** |

No finding depends on another, so both counts agree. **13 of the 15 fail a MUST** (10 Low, 3 Info); RTM-020 and RTM-024 do not.
RTM-011 recurs. RTM-012 to RTM-025 are new; RTM-023 is the only one that needs a write on GitHub.

## Low

**RTM-011. At a first login the skin picker is built in the login frame.** `performance-§13` (MUST). Recurring.
`addon:OnEnable` calls `NS.MaybeShowSkinPicker()` directly. Fix: queue it with `Stepper.WhenIdle`.

**RTM-012. The debug log does not tell what the addon does.** `debug-logging-§8` (MUST).
No feature module logs why a tooltip got no block, an item still loading, your character being read again, whether Pawn
and RatingBuster are there, or an error caught by a `pcall`. `docs/debug.md` names no flow left out on purpose.
Fix: lines that are written only when something changed, and a *Not traced on purpose* table.

**RTM-013. Settings are walked out of the profile at every tooltip fill.** `options-ui-§29` (MUST), anti-pattern #143.
Six places on the hover path do it, and `General visibility` goes through the schema's path lookup each time. The hover budgets pass, so no
player sees it. Fix: one table of live settings, refilled on a write and on a profile change.

**RTM-014. The hook on Pawn's window does its work while the addon is off.** `slash-commands-§7` (MUST).
It empties a cache in memory; nothing is written or shown. Fix: ask the latch first.

**RTM-015. The disabled-state suite skips parts of its steps.** `slash-commands-§7` (MUST).
Steps 1 and 4 use planted timers, not the addon's own. Step 6 fires no one-way hook, and step 9 does not check what the
stand-up applied. Step 8 clicks no grayed entry. Other suites cover part of this. Fix: add the missing assertions.

**RTM-016. The live preview is hidden with a bare `Hide` on one path.** `standalone-windows`, *Fading in and out* (MUST), anti-pattern #134.
It happens when the settings are already closed. Fix: hide through the fader, then finish the fade at once.

**RTM-017. The live preview is built as a companion window but does not pass the companion test.** `standalone-windows`, *Title-bar controls* (MUST), anti-patterns #124 and #133.
A companion is never the addon's only window and never opened by a launcher entry; this one is both. So a settings mark
and a minimize mark are owed, or a register row. A settings mark beside the settings would do nothing.
Fix: a register row, for the owner to confirm.

**RTM-018. Pawn is not declared.** `library-stack-§6` (b) and `documentation-§7` (MUST).
The addon calls Pawn when it is there, but neither `## OptionalDeps` nor `DEPENDENCIES.md` names it. Fix: name it in both.

**RTM-019. `.pkgmeta` does not ignore `_dev`.** `packaging` (MUST).
The folder does not exist, so nothing ships today. Fix: one line.

**RTM-020. Two smoke-test ids are used twice.** The rule is the file's own ("a retired number is never reused"), which `releasing-§2` relies on: it cites a check by its id.
TIP-11 and TIP-12 each open two checks. A result under one id could be read as the other's, and the two newer checks are
in no row of the summary table. Fix: renumber the newer two TIP-15 and TIP-16 and add them to the summary.

**RTM-021. `docs/compat-layer.md` leaves out a member.** `documentation-§5` (MUST).
`Compat.UseSpell` is missing, and the hub counts 49 members where there are 50. Fix: add the row, correct the count.

## Info

**RTM-022. A sentence in the hub goes stale with this very pass.** `documentation-§5` (MUST).
"On 2026-12-30 the first and the third exist" stops being true once `docs/reviews/` exists. Fix: drop the sentence.

**RTM-023. Two closed issues are still labeled `state:untriaged`.** `audit-review-history` (MUST).
Issues #1 and #2 are built and closed. Fix: swap the label for `state:done`.

**RTM-024. The learning of the client's strings starts on a timer of its own.** `performance-§13` (SHOULD).
It starts 3 seconds after the login, in small steps and out of combat, where the standard asks for the library's idle
queue. Fix: use the queue for the first start of a session.

**RTM-025. The two vendored quirks blocks carry the stamp v2.152.0.** `client-quirks-§1` (MUST).
Their text is the same as v2.153.0's. Fix: `/dev-copilot:wow-revendor-standards` at the next standards update.

## Looked at and not filed

- **The register's three rows** cover the missing roster row (`clients-§2`), no HUD (`skinning-§6`) and the picker leaving
  the preview closed (`skinning-§10`). The last still says "for the owner to confirm".
- **RTM-008's remainder**, the long-frame watch: the standard describes it and does not ask for it. Closed.
- **No settings bundle** (`options-ui-§35`): none has run, which the standard counts as a coverage item. `docs/settings-panel.md:78` says so.
- **The nine declared icons the host never asks for**: the library draws them on the picker, the lists and the headers.
- **A private copy of library art, or a word in place of a mark**: none found.
- **Fading the preview when the addon is turned off**: allowed by the standard.
