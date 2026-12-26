local M = {}

local case_m = require("coerce.case")
local mode_m = require("coerce.mode")

--------------------------------------------------------------------------------
--- Configuration
--------------------------------------------------------------------------------

---The default cases to use.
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

---A complete mode configuration.
---
---@class coerce.ModeKeymap
---@field name string @The name of this mode, as in `<Plug>(coerce-{name}-{case key})`.
---@field description string @The description of this mode.
---@field keymap string? @The mode's lhs/prefix.
---@field vim_mode coerce.VimMode|coerce.VimMode[] @The Neovim mode(s) in which the keymap works.
---@field coerce_mode coerce.Mode @The Coerce mode to run.

---The default modes to use.
---
---@type table<string, coerce.ModeKeymap>
M.default_modes = {
	["normal"] = {
		name = "normal",
		vim_mode = "n",
		keymap = "cr",
		coerce_mode = mode_m.normal_mode,
		description = "Coerce word",
	},
	["normal-no-lsp"] = {
		name = "normal-no-lsp",
		vim_mode = "n",
		keymap = "co",
		coerce_mode = mode_m.normal_no_lsp_mode,
		description = "Coerce word (no LSP)",
	},
	["motion"] = {
		name = "motion",
		vim_mode = "n",
		keymap = "gC",
		coerce_mode = mode_m.motion_mode,
		description = "Coerce motion",
	},
	["visual"] = {
		name = "visual",
		vim_mode = "x",
		keymap = "gC",
		coerce_mode = mode_m.visual_mode,
		description = "Coerce selection",
	},
}

---@class coerce.KeymapsConfig
---@field register_static_mode_case_plug_keymaps boolean
---@field register_static_mode_case_keymaps boolean
---@field register_which_key_groups boolean

---@class coerce.KeymapsConfigUser
---@field register_static_mode_case_plug_keymaps? boolean
---@field register_static_mode_case_keymaps? boolean
---@field register_which_key_groups? boolean

---@class coerce.HighlightConfig
---@field enabled boolean @Whether to briefly highlight coerced text.
---@field timeout integer @How long the highlight lasts in milliseconds.

---@class coerce.HighlightConfigUser
---@field enabled? boolean
---@field timeout? integer

---The complete configuration for Coerce.
---
---@class coerce.Config
---@field cases coerce.Case[]
---@field modes coerce.ModeKeymap[]
---@field keymaps coerce.KeymapsConfig
---@field highlight coerce.HighlightConfig

---The user-provided configuration table.
---
---@class coerce.ConfigUser
---@field cases? coerce.Case[]
---@field modes? coerce.ModeKeymap[]
---@field keymaps? coerce.KeymapsConfigUser
---@field highlight? coerce.HighlightConfigUser

---@return coerce.Config
M.get_default_config = function()
	return {
		cases = M.default_cases,
		modes = M.default_modes,
		keymaps = {
			register_static_mode_case_plug_keymaps = false,
			register_static_mode_case_keymaps = true,
			register_which_key_groups = true,
		},
		highlight = {
			enabled = true,
			timeout = 500,
		},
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
	if user_config.keymaps then
		effective_config.keymaps =
			vim.tbl_extend("force", effective_config.keymaps, user_config.keymaps)
	end
	if user_config.highlight then
		effective_config.highlight =
			vim.tbl_extend("force", effective_config.highlight, user_config.highlight)
	end
	return effective_config
end

local effective_config = nil

---Sets up the plugin.
---
---@param config? coerce.ConfigUser
M.setup = function(config)
	effective_config = M.get_effective_config(config or {})
	---@type coerce.CoerceOpts
	local coerce_opts = { highlight = effective_config.highlight }
	if effective_config.highlight.enabled then
		local highlight_m = require("coerce.highlight")
		highlight_m.define_higroup()
		-- `:colorscheme` clears highlight groups, so define the group again.
		vim.api.nvim_create_autocmd("ColorScheme", {
			group = vim.api.nvim_create_augroup("coerce", { clear = true }),
			callback = highlight_m.define_higroup,
		})
	end
	if effective_config.keymaps.register_static_mode_case_plug_keymaps then
		require("coerce.keymaps").register_plug_keymaps(
			vim.tbl_values(effective_config.modes),
			effective_config.cases,
			coerce_opts
		)
	end
	---@type coerce.StaticModeKeymap[]
	local static_mode_keymaps = vim.iter(vim.tbl_values(effective_config.modes))
		:filter(function(mode)
			return mode.keymap ~= nil
		end)
		:map(function(mode)
			return {
				keymap = mode.keymap,
				description = mode.description,
				vim_mode = mode.vim_mode,
				coerce_mode = mode.coerce_mode,
			}
		end)
		:totable()
	if effective_config.keymaps.register_static_mode_case_keymaps then
		require("coerce.keymaps").set_static_mode_case_keymaps(
			static_mode_keymaps,
			effective_config.cases,
			coerce_opts
		)
	end
	if effective_config.keymaps.register_which_key_groups then
		local ok, wk = pcall(require, "which-key")
		if ok then
			require("coerce.keymaps").add_static_which_key_groups(static_mode_keymaps, wk)
		end
	end
end

---Tears down the plugin.
M.teardown = function()
	require("coerce.keymaps").unregister_keymaps()
	pcall(vim.api.nvim_del_augroup_by_name, "coerce")
	effective_config = nil
end

return M
