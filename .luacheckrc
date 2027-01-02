std = "lua51"
max_line_length = false
codes = true

-- Only vendored and frozen trees are out of scope; the test tree is linted (lint).
exclude_files = { "libs/", "docs/audits/", "docs/reviews/", "docs/revendor/", "_dev/", "tests/_kit/" }

globals = {
  "RatingMasterDB",              -- the SavedVariables write target
  "RatingMasterPerfDB",          -- the perf capture ring (core/PerfSetup.lua, performance-§5)
  "StaticPopupDialogs",          -- the reset confirmation (settings/General.lua)
}

read_globals = {
  "_G", "LibStub",
  "InCombatLockdown", "C_AddOns", "issecretvalue",
  "Settings", "StaticPopup_Show", "YES", "NO", "GetTime",
  -- the client questions' library-absent stubs (core/Compat.lua, clients-§3)
  "WOW_PROJECT_ID", "WOW_PROJECT_MAINLINE", "WOW_PROJECT_CAMELOT",
  -- the tooltip reads (core/CompatTooltip.lua) and the block (modules/TipBlock.lua, modules/ItemTip.lua)
  "C_Item", "IsShiftKeyDown", "IsControlKeyDown", "IsAltKeyDown", "BreakUpLargeNumbers",
  "SettingsPanel", "UIParent",   -- the live preview is docked to the settings window (modules/Preview.lua)
  "GameTooltip", "ItemRefTooltip", "GameTooltipText", "EllesmereUI", "UISpecialFrames", "ITEM_QUALITY_COLORS", "CreateFont", "debugprofilestop",
  "CreateFrame",                 -- the drag list's host (settings/StatsPage.lua) and the live preview
  -- the game's own comparison (core/CompatCompare.lua)
  "TooltipComparisonManager", "C_TooltipComparison", "hooksecurefunc",
  "ITEM_DELTA_DESCRIPTION", "ITEM_DELTA_MULTIPLE_COMPARISON_DESCRIPTION",
}

-- The harness global is declared here, not in read_globals, so addon source cannot reach it (lint).
files["tests/"] = {
  globals = { "_G.RTM_TEST", "_G.RatingMasterDB", "_G.RatingMasterPerfDB" },
}

-- Receivers a calling convention forces, ignored per file and never at the top level (lint):
-- NS:InitDB and NS:RunMigrations are colon methods with self unused, and the AceAddon callbacks
-- (addon:OnInitialize, addon:OnEnable) and the combat event method (addon:OnEnterCombat) are
-- called with self by AceAddon and AceEvent.
files["core/Database.lua"] = { ignore = { "212/self" } }
files["core/RatingMaster.lua"] = { ignore = { "212/self" } }
files["modules/Context.lua"] = { ignore = { "212/self" } }    -- its two AceEvent methods
files["modules/ItemTip.lua"] = { ignore = { "212/self" } }    -- its AceEvent method
files["modules/Preview.lua"] = { ignore = { "212/self" } }    -- its AceEvent method
files["modules/Probe.lua"] = { ignore = { "212/self" } }      -- its two AceEvent methods
