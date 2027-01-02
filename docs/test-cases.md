# Test Cases

The full inventory of every headless test case in this repo, grouped by the suite file it
lives in. The `## Totals` table below counts the cases that run: its **Total** is the
authoritative pass count, and the README test badge and any count quoted in the docs must equal
it. A declared skip is listed by name in its group and counted on the `Skipped` row, never in
Total.

**Generated — do not hand-edit.** Regenerate with `lua tests/run.lua --list > docs/test-cases.md`.

### test_loadorder.lua (6)

- loadorder: the runner loads exactly the TOC's files and the library XML's files
- loadorder: FONT_MONO resolved from the Media seam, not the fallback (MediaSetup before Constants)
- loadorder: NS.Print is reclaimed from AceConsole and is the same object as NS.Util.print
- toc: the dual-client shape (toc-file-§3): one Interface line with both numbers, no load gating
- clients: the client is read in core/Compat.lua alone (clients-§3)
- loadorder: the one MakeCloseButton wrapper is the only caller of the library factory

### test_schema.lua (7)

- schema: every row resolves against the defaults tree
- schema: every row carries a group, a label and a desc (options-ui-§13)
- schema: the Master controls come first, in the frameless set (options-ui-§15)
- schema: a write through the seam lands in the profile
- schema: the minimap row says SHOWN while LibDBIcon's stored key says hidden (launcher-§3)
- schema: the reset-all veto keeps the minimap row and every profile row out of the walk
- schema: Reset all settings refuses in combat on the press and on the accept, through the library

### test_pages.lua (3)

- pages: the panel lists the eight pages in order
- pages: each feature page draws its tabs, every row in one of them
- pages: General draws Master controls, Window and Skin, and no Keybindings tab

### test_settings.lua (31)

- settings_every_row_applies: each row of the six pages changes the next tooltip
- settings_every_row_offered: every default of the feature pages has its row
- settings_choices_drawn: each choice of a dropdown is one the tooltip knows
- settings_game_lines_offer: no switch where the client's changes cannot be reached
- settings_estimates_offer: Mark estimates with ~ is there only while a number can be one
- settings_pages_say: the pages draw with the block off, and a row that does nothing then is disabled
- settings_either_part: a row that serves item lines and the summary is grayed when both are off, not one
- settings_show_needs_table: Show is open for the table alone
- settings_source_off_grays: without a source there is no use effect to count and no figure to show
- settings_maps_listed: the list and the weights read as words in chat
- stats_edit_forks_list: an edit writes your own list whole, for that build alone
- stats_edit_applies: a stat set to Never leaves the next tooltip, and its row dims
- stats_reset_follows_class: the automatic list is the build's own again, after a question
- stats_other_build: a list for another build of your class leaves yours alone
- stats_defaults_ask: the Defaults of Stats and Upgrade figure ask first, and not in a fight
- stats_list_drawn: every stat has a row once the build is done, a drop moves one, and a render keeps the rows
- stats_drop_in_place: a drag that changes nothing paints the list again and writes none
- builds_gone_leave_page: a reset or a clear of the class-only build goes back to your own
- carry_over: a list and weights from before the first talent point serve the tree, until it has its own
- carry_over_undone: back to the automatic list and no weights are kept, though the class alone has some
- carry_over_forever_only: on Retail every build has its own
- weights_written_whole: a weight goes into a new table and moves the figure
- weights_import: a Pawn string fills the build shown, and the chat says what was left out
- weights_idle_attribute: on Retail a main attribute that is not yours is not kept from a Pawn string
- weights_offered: what your class can use, and anything already weighed
- weights_page: both tabs draw, and the sliders are off while Pawn or nothing gives the figure
- settings: the fonts and the skin picker's faces are loaded in the idle slot after login
- colors_page_rows: every stat of this client has its two colors side by side, and no other's
- colors_source_offer: Colored by and its button are there only while EllesmereUI colors, and follow it
- colors_grayed: a row that would do nothing is grayed
- colors_defaults: the page's Defaults brings every color and switch back, and a bright color leaves its dim one

### test_testmode.lua (5)

- testmode: every turn is announced once, with the new state
- testmode: it refuses to start in combat, on one line, and stays off
- testmode: the Master-controls row reads and writes the same mode, and stores nothing
- visibility: each of the four values answers in and out of combat
- visibility: nothing may show while the addon is off

### test_locale.lua (6)

- locale: the TOC loads one enUS file, locales/enUS.lua
- locale: every enUS key is written once
- locale: the scan finds routed literals in the addon's files
- locale: enUS carries every string routed through NS.L
- locale: every enUS key is still read by the addon's files
- locale: every character the addon can put on screen is one its fonts have

### test_database.lua (4)

- database: the defaults stamp 0 and the runner raises it to the code's target
- database: the runner is idempotent
- database: the store is the addon's own; nothing names another addon's SavedVariables
- database: a fresh profile wears the library's per-client default skin (skinning-§2)

### test_bus.lua (4)

- bus: each message is declared once, PascalCase on the wire
- bus: every settings write is told once with its path, and a profile's reset without one
- bus: the catalog is strict, so a misspelled constant raises instead of going silent
- bus: a subscriber on its own target receives a published message

### test_slash.lua (8)

- slash: every entry is a positional triple
- slash: the reserved verbs are all present, `skin` directly after `config`
- slash: /rtm test flips test mode and says where it stands
- slash: a frameless addon ships no verb for a frame, a window or a simulator
- slash: the stub's one library string is pinned to the live major
- slash: on a library-absent load, /rtm enable still lands through writeThrough
- slash_rtm_registered: /rtm and /ratingmaster both reach the dispatcher
- slash_rm_not_registered: /rm is left to Ka0s Range Master

### test_compat.lua (9)

- compat: the client key matches the kit profile this run loads
- compat: ForClient reads a declaration for this client, and refuses an unknown one
- compat: the combat read answers a plain boolean, and the API's absence answers no
- compat: Call keeps every return in its place, whatever nils sit between them
- compat: the guard tells a secret from a plain value
- compat: a hidden value from the library's reads is no answer
- compat: an item's name and quality are plain or absent, and so is a quality's color
- compat_ellesmere_colors: EllesmereUI's Color Stats counts as on only when it says so itself
- compat: every member is named in docs/compat-layer.md

### test_catalog.lua (3)

- catalog: every row has a group, a format and a label, and no key is used twice
- catalog_clients: a stat is listed on the clients that have it and on no other
- catalog: Has answers for this client, and no for a key it does not know

### test_reader.lua (37)

- reader_vest: the design's vest reads as printed, with its set bonus not counted
- reader_no_double_count: a stat both sources give is counted once
- reader: two GetItemStats keys for one amount are one amount when the line says so
- reader: an enchant is counted once, whether or not GetItemStats includes it
- reader: an enchant adds to a stat whose own line is a percentage or in words of its own
- reader: a percentage that repeats a rating is dropped, and an enchant's own is not
- reader_uses_full_link: every client read gets the link whole, never the item id
- reader_pending: an item the client has not got yet answers pending, and reads once it has
- reader_use_effect_uncounted: use, proc and unknown effects are listed and never counted
- reader_use_effect_left_over: a second use effect and a grayed one are listed as not counted
- reader_gray_exactly: only a line in a dark gray is off, not one in a color near it
- reader_enchant_two_stats: an enchant that names two stats counts both, beside the item's own
- reader: an enchant's stat may stand before or after its amount, alone or with others
- reader: a gem that names two of Retail's stats counts both
- reader_retail_gems: a gem's two ratings, one amount for either attribute, and the primary stat
- reader: an enchant with a part nobody can name is listed whole and never half counted
- reader_ranged_hit_percent: the percentage lines for one kind of attack are read by the client's words
- reader_plain_hit_is_spell_hit_too: plain hit and crit count for spells, one kind of attack's do not
- reader: a ranged percentage stands beside a hit rating and repeats only a ranged one
- reader: a spell's words still on their way make a percentage line wait, but not for ever
- reader: a resistance GetItemStats names twice is counted once
- reader: attack power against one kind of enemy is listed and is no attack power
- reader: armor printed on two lines and given as one number is that number
- reader: a rating the item prints as a percentage does not answer for another line's number
- reader_pending: an item the client knows nothing of yet is pending, whatever it says of its stats
- reader: the client's words learned in steps are the ones learned at once, and a read halfway has them all
- reader_localized_strings: a German client reads the same item from its own words
- reader: words one language uses for two stats are not guessed between
- reader: a weapon's damage per second and speed, and none of its extra damage twice
- reader: healing and damage on one line, a loss, all resistances and a number in the sentence
- reader: Retail reads its own stats, and a grayed line of another specialization is not yours
- reader_idle_stat: a stat the client grays is not yours, though GetItemStats counts it
- reader_idle_stat: the same glaive for Devourer, whose main attribute is Intellect
- reader: a secret anywhere in the item stops the read without raising
- reader: an item made for other classes is barred, and one for yours is not
- reader: what is not gear, and a client without the reads, answer nothing
- reader: an effect whose words never come is listed as not counted in the end

### test_context.lua (15)

- context: the signature follows gear, level and talents, and nothing else
- context: a trainer teaches you to dual wield, and other spells change nothing
- context: asking twice reads the client once
- context: a character first read in a fight is read again after it, and old results with it
- context: a value a fight changes without hiding it is left as it was
- context: after a change of gear the numbers are provisional until they are read outside combat
- context: another unit's stats do not settle a change of gear, and one the game hides does
- context: a change of numbers walks neither the talents nor the gear
- context: a character first read in a fight reads only numbers again while it lasts
- context: standing up again reads the character afresh
- context: what your own weights are kept under: class and tree, class and specialization, or class alone
- context: Retail keeps its specialization and reads no talent table
- context: a change of gear does not walk the talents again, and any other change does
- context: another player's change of specialization changes nothing
- context: with the addon off, your build is read each time it is asked for

### test_converter.lua (23)

- convert_spell_hit_16_is_1_6: 16 spell hit rating is 1.6%
- convert_spell_crit_28_is_2: 28 spell crit rating is 2%, and says what it came from
- convert_int_13_mana_202_8: 13 Intellect with a talent worth 4% is 202.8 mana
- convert_first_20_stat_points: the first 20 give one each
- convert_dr_marginal_retail: a rating is worth what it adds on top of yours
- convert: a swap's two totals differ by exactly what changes
- convert_warrior_no_mana: a class without mana gets none, from any stat
- convert_shield_class_block_value: 1 for each 20 Strength you reach, for the shield classes
- convert_missing_api_drops_line: no function, no line, and nothing in its place
- convert_secret_uses_last_plain: in a fight the last plain values do the work
- convert_low_level: a level 1 character with nothing to divide by
- convert_client_answer_not_estimate: only a published formula carries the mark
- convert: Agility gives crit, dodge, armor and both attack powers on WoW Forever
- convert: Spirit's mana regen is its own result, and a talent sends part of it on while you cast
- convert: a talent that raises a whole result raises its parts with it
- convert_racial: a race's own percentage counts for that race alone, and with its talents
- convert: item armor is raised alone, and only for the class whose talent it is
- convert: a printed percentage needs no conversion and joins every result it is for
- convert: each kind of hit and crit is worth what its own rating index says
- convert: weapon skill counts for the weapon you hold, or the one you are looking at
- convert: points in several weapon skills are worth the best one, since each has its own weapon
- convert: Retail's own rules: the main attribute alone, mastery's factor, the health factor
- convert_main_unknown: without a specialization the class says which attribute counts

### test_comparer.lua (18)

- compare_single: against the item in that slot, stat by stat
- compare: a curve is read where the swap lands on it, not on top of both items
- compare_rings_two_columns: one column against each ring you wear
- compare_trinkets: the same for trinkets, and a free slot is the one it goes in
- compare_dual_wield: a one-hander has two places only if your off hand takes a weapon
- compare_twohand_vs_both: a two-hander is weighed against main hand and off hand together
- compare: with two weapons coming off, damage and speed are your main hand's, and a note says so
- compare_onehand_vs_twohand_note: either hand against a two-hander says which hand it empties
- compare: Titan's Grip makes a two-hander one of two
- compare: a bow is held in both hands on Retail and has its own slot on WoW Forever
- compare_empty: nothing comes off, so the change is the total
- compare_worn_item: an item you wear has totals and no change
- compare_unusable_nil: an item your class can never use, and nothing hidden that it can
- compare_unique_equipped: a unique item goes only where its twin is
- compare_broken_set_noted: a set bonus the swap takes away is listed, and only that one
- compare: a two-hander that takes off two pieces of a set counts both, once
- compare_best_needs_score: no figure, no recommendation
- compare: a slot whose item could not be read is pending, never empty

### test_score.lua (17)

- score_percent: new less old, over old
- score_zero_old_value: no percentage without something to take it of
- score_empty_slot: an empty slot has its own word, and only where a figure would be shown
- score_pawn_enchanted: Pawn's value counts the enchant and gems
- score: the Pawn scale is the one you show for your specialization or tree, your own first
- score_pawn_not_ready_nil: no figure while Pawn starts up or has not read an item, and it says to ask again
- score_pawn_no_stats_is_zero: to Pawn too, an item with nothing but a use or proc effect is worth nothing
- score: an error of Pawn's is no figure, and never ours
- score_auto_order: Pawn first, then your weights, then nothing
- score: every stat the reader knows can be weighed, each on its own
- score: a second weapon's damage and points in a second weapon skill are not added to your weights
- score_import_spell_power_and_hit: a Pawn string brings the stats LibKa0s's own reader drops
- score: a Pawn stat that is several weights here keeps its worth
- score_import_plain_hit_once: a scale with a plain and a spell weight values the same points once
- score: a string that is no scale says why, and Retail leaves out what it does not have
- score_main_attribute: a Retail gem read as every main attribute is weighed once, as yours
- score_for_pawn: points two of Pawn's parts share go over once, and what is left under its own name

### test_answer.lua (19)

- answer: a link comes back read, converted and compared
- answer_cached_until_signature: a repeat is the same table, until your gear changes
- answer: gear changed in a fight is worked out again after it, from the right totals
- answer: an item seen between a change of gear and the game's new totals is worked out again
- answer: a repeat hover makes no garbage
- answer: your weights and the figure's source take effect at once
- answer: an item or a worn item that is still loading is pending, and never kept
- answer: something hidden answers secret, whichever item hides it, and is asked again
- answer: an item your class can never use has results and no comparison
- answer: a figure Pawn still owes comes at a later hover, and is not asked for without end
- answer: with Pawn, a worn trinket without stats is the one to replace
- answer: closing Pawn's window lets go of figures its scales may have changed
- answer: turned off, it holds on to nothing; and it never grows without end
- answer_second_copy: another copy of what you wear is compared, and the one you wear is not
- answer_second_copy: a full store never puts a copy's answer in the worn one's place
- answer_second_copy: a ring goes against both of yours, a unique one against its twin
- answer_second_copy: the item tooltip's data stands in where the client has no such call
- answer: Pawn's window closing while the addon is off drops nothing
- answer: an item whose effect had no words is read anew after a while

### test_use_effects.lua (15)

- use_effect_read: the amount is the number that is neither the seconds nor the cooldown
- use_effect_read: an amount that is the same number as its length
- use_effect_read: any language, since no word of the line is read
- use_effect_read: a line that does not fit the data gives nothing
- use_effect_data: every row is well formed and names stats this client has
- use_effect_item: it is no stat of the item, and a part that depends is still listed
- use_effect_score: your weights count it spread over its cooldown, on both sides, by the switch
- use_effect_score: Pawn is asked what the average is worth, by its own names
- use_effect_score: points by Pawn's names, one name for what counts for every attack
- use_effect_tooltip: its line says what it gives while it is up, and the block how often
- summary_use_row: a use effect's own stat is bright on its row, and the row's other words are as they were
- use_effect_tooltip: the trinket of the first smoke round, by the data as it ships
- use_effect_tooltip: what comes off is a loss, by its slot when there are two
- use_effect_tooltip: a loss is said when there is nothing else to say
- use_effect_tooltip: the item you wear keeps its line, and one you show nothing of adds none

### test_stat_lists.lua (5)

- lists_at_most_eight_always: every class and build, on both clients
- lists: a list names every result the client has, once, and nothing else
- lists: a build sees what it is played for and nothing it cannot use
- lists: Retail follows the main attribute, and the class before a specialization is chosen
- lists: your own order and choice are used, with what it does not name added after it

### test_stat_colors.lua (14)

- palette_whole: every result of the catalog has one place in the palette, and nothing else does
- palette_defaults: the profile starts with the spec's colors
- live_stamp: every settings write moves the stamp, and the group is read by reference
- span_short, span_armor: the name after the amount
- span_sentence, span_turned, span_percent: the name inside a sentence, whatever its capitals
- span_shared: one name for several stats is the first's in the catalog, and a name of its own its own
- span_two: each stat of a line has its own name
- span_resist_all: All Resistances has Spell penetration's color, as EllesmereUI gives it
- span_regen: a sentence that restores mana names mana
- span_whole_word: a name inside another word is none, and one name is colored once
- span_none: a line that does not say the stat's name has none, and neither has a line with no stat
- span_korean: a name before its amount, in letters that are several bytes
- span_primary: Retail's Primary Stat is your own main attribute's
- paint_qualifier: the words in brackets stay out of the color

### test_color_question.lua (15)

- question_once: asked at the first login, with Rating Master picked, and not at the second
- question_not_due: nobody is asked without a reason
- question_after_picker: it waits until the skin picker of a first start is closed
- question_picker_escape: the Escape that closes the skin picker does not close the question too
- question_later_on: Color Stats turned on later is asked about at the next login
- question_combat: never in a fight, and back after it
- question_escape: closing it is an answer, and keeps Rating Master
- question_interface_hidden: hiding the whole interface is no answer
- question_ellesmere: choosing EllesmereUI ends there
- question_steps: Rating Master goes on to the steps, and the line follows EllesmereUI's setting
- question_profile_switch: another profile takes it down, and neither was asked
- question_stand_down: turning the addon off takes it down and leaves nothing running
- steps_from_settings: opened from the settings it changes none
- steps_over_question: the steps opened from the settings while it asks are its answer
- question_page_defaults: the page's Defaults does not ask again, a reset of the profile does

### test_item_tip.lua (49)

- tip_table_rows: each stat has its total and its change, in your list's order
- tip: the figures shown, the heading, the badge and unchanged stats follow the settings
- tip: the badge says the figure, and stays when the heading is off
- tip_badge_room: with the heading off, the first row keeps the badge's room free at its right
- tip_badge_fits: the badge is Search Master's size, and its color ends where its words do
- tip: an empty slot, an item you wear and an item of no use
- tip_bars_scaled_per_stat: a bar is a share of its own stat, left for less and right for more
- tip: a layout with fewer parts leaves none of the last one's on show
- tip_gain_lose: what you gain and what you lose are sentences
- tip_gain_lose_one_side: a list of gains alone, or of losses alone, does not end in No change
- tip: with unchanged stats hidden, a copy of what you wear has no change, not no stats
- tip_two_columns_any_layout: two rings are always one table of two changes
- tip: with a figure for each, the better swap is named
- tip_badge_same_figure: two places with one figure share a badge
- tip: a two-hander is against both hands
- tip_vs_equipped: the worn item's name is in its quality's color, after words in the values' own
- tip_vs_name_missing: a name or a quality the client has not got is words that are true, or a plain name
- tip_vs_long_names: names that do not fit go on rows of their own, clear of the badge
- tip_shift_adds: the key brings the rest of your list, under the same heads and with no line under a stat
- tip: what is not counted is listed in full detail, and can be switched off
- tip_estimate_footnote_only_when_shown: the mark and its footnote come together
- tip_item_not_loaded: no block, then one of its own accord once the item is there
- tip: an item that never loads is given up, and a tooltip that moved on is left alone
- tip: a link opened again is asked for afresh, however often it was asked for before
- tip_gear_change_drops_cache: the next fill is against what you wear now
- tip: your list edited, or the skin changed, shows on the next fill
- tip: the client's quality colors changed show on the next fill, on an item seen before
- tip: the same fill twice writes one block, and a repeat hover makes no garbage of ours
- tip_reentry_guard: a tooltip filled while the answer is worked out gets nothing and breaks nothing
- tip_forbidden_untouched: a forbidden tooltip, another addon's and a worn-item one are left alone
- tip: a link the game hides is left alone
- tip_disabled_writes_nothing: with the block off, the addon off or both on again
- tip_visibility: General visibility decides on the hover, in a fight and out of one
- tip: the key refills a tooltip nobody else refills, out of combat alone
- tip: the key leaves a tooltip alone when its owner wrote on it after the game, or we have nothing to say
- tip: the key works under another addon's lines, and on a block that came late
- tip: the client's words are made ready before the first hover
- tip: a hover does not ask the skin for the same colors again, and a change of looks shows on the next one
- tip: standing down stops the learning of the client's words, and standing up goes on with it
- tip: on Retail the block shows Retail's stats
- tip_ratingbuster_line: with RatingBuster on, chat says once a session why each stat is explained twice
- tip: turned off before the idle moment, nothing is learned until it is on again
- tip: a setting changed in any way counts for the next hover
- tip: the key asks nothing of a tooltip whose owner may not be read
- summary_bright_and_dim, summary_off_item_bright: bright for what either item prints, dim for what comes of it
- summary_layouts: every layout has the names in color, and its figures as they were
- summary_gain_breaks: the lists break where they did without colors
- summary_switch: with the switch off every name is as it was
- summary_printed: lines, inputs and use effects count as printed, a bonus you do not have does not

### test_tip_lines.lua (38)

- lines_vest: each stat says what it gives, and the rest of the vest is as the game wrote it
- lines: without the stats' colors the text is in the skin's quiet gray, and the line keeps its own color
- lines_recolored: a line another addon colored first still says what it gives, in that addon's colors
- lines_core_first: the results set to Always in short names, and those set to With Shift with the key
- lines_your_list: your own order and choices are followed, and Never is never said
- lines_only_with_key: a line that gives nothing you set to Always is as the game wrote it until the key
- lines_key: the setting's key counts, on a worn item's tooltip too, and full detail may be on for good
- lines_key_refill: with the block off the key still brings a tooltip's lines, if it changes any
- lines_idempotent: a line is written once, however often the tooltip is told of
- lines_unknown_left_alone: words of no client string, use effects and grayed lines
- lines: a number is only taken for the game's when no other line could mean it
- lines: what a line prints itself is not said again
- lines: plain hit is a caster's spell hit, on the line and in the block, and a melee-only rating is not
- lines: the item's own line and its enchant's share the stat between them
- lines: a line of two stats adds up both, and names a percentage
- lines: a figure from a published formula has its mark, unless you switched the marks off
- lines_secret_skipped: a line whose text the game hides is not touched, and the others are
- lines_german_strings: a German client's lines are known by its own words
- lines: a worn-item tooltip gets the text and no block, another addon's gets nothing
- lines: the block and the lines have a switch each
- lines: an item still loading gets its text later, all of it
- lines: a repeat hover makes no garbage of ours
- colors_short_line, colors_line_alone: bright names, dim ones after them, and a line with nothing to add
- colors_sentence, colors_inactive_set: in a sentence the name alone, and a grayed bonus stays gray
- colors_minus, colors_amounts_game: a loss is red, and the amounts can be left alone
- colors_client_colored: a line the game colors itself keeps its words as they are
- colors_silent: names alone, with nothing after them
- colors_over_other_addon, colors_other_addon_kept: our names replace its colors, and without ours they stay
- colors_once: a line with our colors alone is not written a second time
- own_settings: a hover has the names in color out of the box
- own_off, gives_off: each switch takes off its own colors alone
- lines_off_still_colored: without the text on item lines the names keep their colors
- all_off_untouched: with the text, the block and the item's own colors off nothing is written
- color_change_shows, color_reset_shows: a color is there on the next hover of the same item
- source_ratingmaster: over EllesmereUI's colors ours are the ones on the line
- source_ellesmere, source_ellesmere_turned_off, source_ellesmere_gone: its colors stay for as long as it gives any
- comparison_tooltip_colored: the worn item's tooltip has the same colors
- colors: a repeat hover makes no garbage over EllesmereUI's colors, whoever colors

### test_tip_compare.lua (11)

- hide_only_delta_lines: the game's changes go, and the worn item and other addons' lines stay
- hide_recolored: changes another addon colored first go all the same
- hide: the second worn ring loses its own lines, and one the game says nothing under is left alone
- hide_swap_hint: the key hint and the name of the second item go with them
- hide_off_untouched: the switch, the block's switch, General visibility and disable each leave them
- hide: another addon's tooltip and a forbidden one keep theirs, a chat link's does not
- hide: anything that is not as expected leaves every line
- hide: the name of the second item counts as one only after a blank line
- hide: a hidden value anywhere leaves every line and is never compared
- hide: a tooltip filled again asks the client nothing new, until its numbers move
- hide: the manager and its tables are only read

### test_debug_lines.lua (9)

- debug_tip: why a tooltip has no block, once until it changes
- debug_tip_loading: an item still loading, that came, or was given up
- debug_char: who you are, once until it changes
- debug_score: which source the figure took, once until it changes
- debug_compare: the game's changes were found and left, and why
- debug_init: Pawn and RatingBuster, there or not, held until logging is turned on
- debug_compat: a caught error has one line, whichever file caught it
- debug_off: with logging off nothing is written and nothing is built
- debug_secret: a hidden value is named and never shown, joined or compared

### test_preview.lua (22)

- preview: test mode opens the settings with the preview beside them
- preview_closes_with_settings: closing the settings ends test mode, hiding the interface does not
- preview: turning test mode off takes the preview down and leaves the settings open
- preview_refused_in_combat: it does not start in a fight, and a fight ends it
- preview: it stays on a page of ours that is open, and says so when the settings cannot open
- preview: the test strip says so under the title bar, and ends the mode
- preview: a companion window has a close mark and no other
- preview: it docks at the right, and at the left where the right has no room
- preview: the skin picker's opening leaves test mode and the settings alone, its eye starts it
- preview_follows_setting: a changed option shows at once, on every row that writes to the tooltip
- preview: it follows your list of stats, your weights, a reset and another profile
- preview: several settings changed at once draw it once
- preview: the view buttons are Normal and your key, and go when full detail is all there is
- preview: a new specialization or level redraws it
- preview_follows_values: your new numbers redraw it a frame after the game says them, once
- preview_samples_show_every_state: up, down, the same, two rings, an empty slot, worn, for every class
- preview: the badge's figure is the scorer's, and an example says it is one
- preview_samples_never_reach_client: no client function is given a sample, and Pawn is not asked
- preview: your worn gear and your kept answers are untouched by it
- preview: another player's change of specialization does not draw it again
- preview: closed with the settings gone, it is not half faded when they come back
- preview_matches: the preview has the names in the same colors, and a changed one at once

### test_talents.lua (2)

- talents: every row has its two links, its ranks and one thing it does
- talents: no talent does the same thing twice

### test_probe.lua (21)

- probe_records_all_sections: one run saves every section of the design's list
- probe: a ring compared one to one is asked against every worn ring, a two-hander once
- probe: the read-out is a console report with one pointer, and leaves logging off
- probe_missing_api_is_absent: a client with none of it still saves a whole record
- probe: a function that raises is saved as its error, and the rest still run
- probe_secret_never_stored: a secret becomes the word, wherever it sits
- probe: a number the saved file cannot hold is written as a word, and no function gets in
- probe_refused_in_combat: every form refuses on one line and saves nothing
- probe: an unknown word answers the usage line
- probe: only the newest five runs are kept
- probe combat: one fight is read twice, as kinds only, and it disarms
- probe combat: a fight that ends too soon says so and waits for the next
- probe combat: a read that raises is saved as its error, and the rest is kept
- probe combat: a part that cannot run at all still leaves the other parts
- probe shift: two presses record whether the open tooltip was filled again
- probe shift: a press on the wrong kind of item says so and is not counted
- probe shift: an item the client will not name is still recorded, as unknown and with no secret
- probe shift: another key, a release and a tooltip that is not an item are ignored
- probe shift: a client with no tooltip callback says so and saves that answer
- probe: turning the addon off drops an armed check
- probe: without LibKa0s it still saves, and the read-out goes to chat

### test_launcher.lua (5)

- launcher: the object is the brand, the 128 px logo, registered once OnEnable runs
- launcher: the logo files are the ones the paths name (layout-§4)
- launcher: left-click opens the settings panel through the same opener as /rtm config
- launcher: the menu is Enabled and Test mode (launcher-§2)
- launcher: each entry runs the verb's own handler and reads its state

### test_skinsetup.lua (6)

- skin: this addon is a registered owner wearing its stored choice
- skin: writing the skin row applies it through the owner
- skin: the picker's preview is the test mode (skinning-§10)
- skin: /rtm skin opens the library's picker
- skin: Ignore settings panel defaults to on, Ignore fonts to off (skinning-§3)
- skin picker: the first login's waits for the idle moment, and one closed or opened since is left alone

### test_perf.lua (2)

- perf: the perf window's title is the short brand
- perf: itemTip and itemAnswer are reached by a hover, gameLines by a comparison, while a capture is on, and by none while it is off

### test_surface_parity.lua (10)

- parity: the Core stub publishes every NS member core/CoreSetup.lua publishes live
- parity: the DebugLog stub carries the whole live surface
- parity: the Options stub carries every helper the degraded build can reach
- parity: the Slash stub carries every dispatcher member the addon calls
- parity: the Launcher stub carries the whole live surface
- parity: the Lifecycle stub carries the whole live surface
- parity: the Bus stub carries the library's whole surface
- parity: the Schema stub carries the library's lib-level surface, and its instance a live one's
- parity: the Perf stub carries every member the addon reaches
- parity: the degraded load completes: options, slash and launcher answer, and test mode says why it cannot start

### test_vendor_sync.lua (3)

- libs/LibKa0s is the LibKa0s release CLAUDE.md says this addon bundles
- tests/_kit is the test kit that shipped with that release
- the automated-test runner is recorded executable (100755)

### test_disabled.lua (16)

- disabled 1: the enabled addon has registrations, one-way hooks and timers to stand down from
- disabled 2-3: writing `enabled` through the seam leaves NOTHING registered
- disabled 4: none of the addon's timers is left armed
- disabled 4a: the idle moment coming while it is off learns nothing, offers nothing and arms nothing
- disabled 4b: a raising stand-down step still leaves nothing registered or armed
- disabled 5: what was running is taken down: test mode, the skin picker, the tooltip text's yes
- disabled 5b: what the block hung on an open tooltip goes with the disable
- disabled 6: firing every baseline event writes nothing, says nothing, shows nothing
- disabled 6b: the hooks that cannot be taken off write nothing, say nothing and show nothing
- disabled 7: every live verb answers, and each feature verb refuses on one line
- disabled 7b: under the perf hold alone every feature verb refuses on the capture line and writes nothing
- disabled 8: the launcher's clicks while disabled
- disabled 8b: under the perf hold alone the menu's skin selector opens nothing and says why
- disabled 9: re-enabling restores the registration set from current state
- disabled 9b: after the second start a hover draws the block again, from what holds now
- disabled 10: releasing ONE hold does not resurrect an addon the other holds down

### test_diagnostics.lua (6)

- diagnostics: the console's title is the short brand, the report's markers the full one
- diagnostics: the report carries this addon's sections and raises in none
- diagnostics: stood down, the state section says so and reads nothing else
- diagnostics: the integrations section names the client and the launcher
- diagnostics: the timing section says how long the live preview took to open
- diagnostics: the tooltip section says who colors the stats, and what is colored

### test_diagnostics_contract.lua (9)

- diagnostics contract: both forms run the report
- diagnostics contract: the debug word is matched in any case
- diagnostics contract: both markers carry the brand and the end counts the report
- diagnostics contract: the report appends after what the console already holds
- diagnostics contract: the report lands with logging off and turns it on for the session
- diagnostics contract: an addon that opts out lands the report and leaves logging off (skipped: this addon keeps the default (Kit.diagnostics.enablesLogging is not false), so its report turns logging on; the case above holds it)
- diagnostics contract: with logging already on, the report writes no second enable line
- diagnostics contract: both forms run while the addon is disabled
- diagnostics contract: no other name runs the report

### test_eol.lua (2)

- eol: every tracked file carries the terminator .gitattributes declares for it
- eol: .gitattributes is line-endings-§5's canonical body for this repo kind

### test_prose.lua (16)

- prose: no authored file carries a British spelling from localization-§5's published list
- prose: the gate carries localization-§5's two lists whole, and nothing of its own
- prose self-test: the carve-out suppresses the named generated folder, and only it
- prose self-test: a path the carve-out does not name is not covered by one that looks like it
- prose self-test: a carve-out that is not a set of path strings is a failure, not a silence
- prose self-test: a TOC's file lines are read as paths, and its directives and comments are not
- prose self-test: a .pkgmeta's ignore block is read, and the keys around it are not
- prose self-test: an ignore entry covers a path exactly, by folder, and by wildcard
- prose self-test: the carve-out admits a generated dump and refuses a file the TOC loads
- prose self-test: a waiver-file exclusion meets the same two refusals as the carve-out
- prose self-test: each list is refused on the matching rule its own scan uses
- prose self-test: the scan and the refusals read the added exclusions through one reader
- prose self-test: a narrowing is refused by what it suppresses, not by how it is written
- prose self-test: the disclosure names what each entry suppressed, and says when it is bounded
- prose self-test: the seed-research, test-sim and settings-rework bundles are skipped, docs/testing.md is not
- prose self-test: a malformed waived is a failure, not a silence

### test_layout_cap.lua (13)

- layoutcap: every authored file over the 1500-line cap is named in the census
- layoutcap: no census row outlives the breach it records
- layoutcap: every over-cap census row carries one of layout-§1's three terminal states
- layoutcap: the census and the exempt set agree about which paths were exempted
- layoutcap: an empty census is written as a result rather than left standing empty
- layoutcap self-test: the parser reads the census nested under the register, and stops there
- layoutcap self-test: a census outside its register, or at the wrong level, is not read
- layoutcap self-test: an over-cap file missing from the census is reported, and an exempt one is not
- layoutcap self-test: a census row that outlives its breach is reported
- layoutcap self-test: an over-cap row that names no terminal state is reported
- layoutcap self-test: the census and the exempt set are held to naming the same paths
- layoutcap self-test: a census that states nothing is told apart from one that states none
- layoutcap self-test: the exempt set takes folders as well as paths

### test_lizard_sighted.lua (9)

- lizard sighted: every hazard lizard loses a function over is neutralized
- lizard sighted: fields, strings, comments and look-alike names come through unchanged
- lizard sighted: a method definition is rewritten to its dot form with self
- lizard sighted: no line is added or removed, CRLF included
- lizard sighted: a multi-line loop header keeps its line count
- lizard sighted: countFunctions counts the keyword, not strings, comments or longer names
- lizard sighted: listedCounts reads the per-file table, once per file
- lizard sighted: parity names every file whose counts differ, and only those
- lizard sighted: lizard lists every function of a hazard fixture once it is sanitized

### test_skin_values.lua (3)

- skin values: every host row carries its file, substring, why and a cause id or kit row category
- skin values: no typed value outside the kit's categories and the host's rows
- skin values: the check is falsifiable, a planted value of each shape is reported

### test_skin_switch.lua (8)

- skin switch: the check is falsifiable, a surface that redraws a literal is reported
- skin switch: the check is falsifiable, a bar whose texture never moves is reported
- skin switch: the debug console changes
- skin switch: the debug console changes with the Scope ignored
- skin switch: the live preview changes
- skin switch: the live preview changes with the Scope ignored
- skin switch: who colors the stats changes
- skin switch: who colors the stats changes with the Scope ignored

### test_client_globals.lua (3)

- client globals: no call of a global a client lacks
- client globals: every allowlist row has a reason and a finding to excuse
- client globals: the check is falsifiable, a planted bare call is flagged for both clients

### test_toc_paths.lua (2)

- toc paths: every core/modules/settings path a TOC comment names exists
- toc paths: the check is falsifiable, a planted stale path fails and a live one passes

### test_foreverdb_loads.lua (3)

- foreverdb loads: no addon code loads ForeverDB, ForeverDB_Full or ForeverDB_Locales itself
- foreverdb loads: every allowlist row has a path, a reason and a load to excuse
- foreverdb loads: the check is falsifiable, a planted load is flagged and a comment is not

## Totals

| Suite | Cases |
|-------|------:|
| test_loadorder.lua | 6 |
| test_schema.lua | 7 |
| test_pages.lua | 3 |
| test_settings.lua | 31 |
| test_testmode.lua | 5 |
| test_locale.lua | 6 |
| test_database.lua | 4 |
| test_bus.lua | 4 |
| test_slash.lua | 8 |
| test_compat.lua | 9 |
| test_catalog.lua | 3 |
| test_reader.lua | 37 |
| test_context.lua | 15 |
| test_converter.lua | 23 |
| test_comparer.lua | 18 |
| test_score.lua | 17 |
| test_answer.lua | 19 |
| test_use_effects.lua | 15 |
| test_stat_lists.lua | 5 |
| test_stat_colors.lua | 14 |
| test_color_question.lua | 15 |
| test_item_tip.lua | 49 |
| test_tip_lines.lua | 38 |
| test_tip_compare.lua | 11 |
| test_debug_lines.lua | 9 |
| test_preview.lua | 22 |
| test_talents.lua | 2 |
| test_probe.lua | 21 |
| test_launcher.lua | 5 |
| test_skinsetup.lua | 6 |
| test_perf.lua | 2 |
| test_surface_parity.lua | 10 |
| test_vendor_sync.lua | 3 |
| test_disabled.lua | 16 |
| test_diagnostics.lua | 6 |
| test_diagnostics_contract.lua | 8 |
| test_eol.lua | 2 |
| test_prose.lua | 16 |
| test_layout_cap.lua | 13 |
| test_lizard_sighted.lua | 9 |
| test_skin_values.lua | 3 |
| test_skin_switch.lua | 8 |
| test_client_globals.lua | 3 |
| test_toc_paths.lua | 2 |
| test_foreverdb_loads.lua | 3 |
| Skipped | 1 |
| **Total** | **531** |
