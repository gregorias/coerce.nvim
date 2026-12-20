local M = {}

local case_m = require("coerce.case")
local mode_m = require("coerce.mode")

--------------------------------------------------------------------------------
--- Configuration
--------------------------------------------------------------------------------

--- The default cases to use.
M.default_cases = {
	{ keymap = "c", case = case_m.to_camel_case, description = "camelCase" },
	{ keymap = "d", case = case_m.to_dot_case, description = "dot.case" },
	{ keymap = "k", case = case_m.to_kebab_case, description = "kebab-case" },
	{ keymap = "n", case = case_m.to_numerical_contraction, description = "numeronym (n7m)" },
	{ keymap = "p", case = case_m.to_pascal_case, description = "PascalCase" },
	{ keymap = "s", case = case_m.to_snake_case, description = "snake_case" },
	{ keymap = "u", case = case_m.to_upper_case, description = "UPPER_CASE" },
	{ keymap = "/", case = case_m.to_path_case, description = "path/case" },
	{ keymap = " ", case = case_m.to_space_case, description = "space case" },
}

--- The default modes to use.
---
---@type coerce.ModeKeymap[]
M.default_modes = {
	{
		name = "normal",
		vim_mode = "n",
		coerce_mode = mode_m.normal_mode,
		description = "Coerce word",
	},
	{
		name = "normal-no-lsp",
		vim_mode = "n",
		coerce_mode = mode_m.normal_no_lsp_mode,
		description = "Coerce word (no LSP)",
	},
	{
		name = "motion",
		vim_mode = "n",
		coerce_mode = mode_m.motion_mode,
		description = "Coerce motion",
	},
	{
		name = "visual",
		vim_mode = "x",
		coerce_mode = mode_m.visual_mode,
		description = "Coerce selection",
	},
}

---The complete configuration for Coerce.
---
---@class coerce.Config
---@field cases table
---@field modes coerce.ModeKeymap[]

---The user-provided configuration table.
---
---@class coerce.ConfigUser
---@field cases? table
---@field modes? coerce.ModeKeymap[]

---@return coerce.Config
M.get_default_config = function()
	return {
		cases = M.default_cases,
		modes = M.default_modes,
	}
end

---@param user_config coerce.ConfigUser
---@return coerce.Config
M.get_effective_config = function(user_config)
	local effective_config = M.get_default_config()

	if user_config.cases then
		effective_config.cases = user_config.cases
	end
	if user_config.modes then
		effective_config.modes = user_config.modes
	end
	return effective_config
end

local effective_config = nil

--- Sets up the plugin.
---
---@param config? coerce.ConfigUser
M.setup = function(config)
	effective_config = M.get_effective_config(config or {})
	for _, case in ipairs(effective_config.cases) do
		require("coerce.cases").register_case(case)
	end
	require("coerce.keymaps").register_plug_keymaps(effective_config.modes)
end

---Tears down the plugin.
M.teardown = function()
	require("coerce.keymaps").unregister_keymaps()
	require("coerce.cases").unregister_all_cases()
	effective_config = nil
end

return M
