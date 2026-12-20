---A module with final keymaps and their utilities.
---
---"Static" refers to keymaps that come with each case preregistered in Neovim’s keymap table.
local M = {}

---Coerces text with the given mode and case.
---
---@param mode coerce.Mode
---@param case coerce.Case
local coerce = function(mode, case)
	local notify = require("coerce.vim.notify").notify
	require("coerce.conversion").spawn_coerce(mode, case.case, notify)
end

---@alias coerce.VimMode 'n'|'v'|'x'|'o'|'i'|'c'

---The keymaps that this module has set, so that teardown can delete them.
---
---@type { vim_mode: coerce.VimMode|coerce.VimMode[], lhs: string }[]
local set_keymaps = {}

---Sets a keymap and remembers it for `unregister_keymaps`.
---
---@param vim_mode coerce.VimMode|coerce.VimMode[]
---@param lhs string
---@param rhs function
---@param opts table
local set_keymap = function(vim_mode, lhs, rhs, opts)
	vim.keymap.set(vim_mode, lhs, rhs, opts)
	table.insert(set_keymaps, { vim_mode = vim_mode, lhs = lhs })
end

---Deletes all keymaps that this module has set.
M.unregister_keymaps = function()
	for _, keymap in ipairs(set_keymaps) do
		-- The user might have already deleted the keymap.
		pcall(vim.keymap.del, keymap.vim_mode, keymap.lhs)
	end
	set_keymaps = {}
end

---Returns the name of the plug keymap.
---
---@param mode_name string
---@param case_keymap string
---@return string plug_keymap_name
M.get_static_mode_case_plug_keymap_name = function(mode_name, case_keymap)
	return "<Plug>(coerce-" .. mode_name .. "-" .. case_keymap .. ")"
end

---Metadata for a static keymap of a Coerce mode.
---
---@class coerce.StaticModeKeymap
---@field keymap string @Keymap’s lhs/prefix
---@field description string @Description of this mode.
---@field vim_mode coerce.VimMode|coerce.VimMode[] @The Neovim mode(s) in which the keymap works.
---@field coerce_mode coerce.Mode @Coerce mode.

---Registers a `<Plug>(coerce-{mode}-{case key})` keymap for each mode-case pair.
---
---@param modes coerce.ModeKeymap[]
---@param cases coerce.Case[]
M.register_plug_keymaps = function(modes, cases)
	for _, mode in ipairs(modes) do
		for _, case in ipairs(cases) do
			set_keymap(
				mode.vim_mode,
				M.get_static_mode_case_plug_keymap_name(mode.name, case.keymap),
				function()
					coerce(mode.coerce_mode, case)
				end,
				{ desc = case.description, silent = true }
			)
		end
	end
end

---Sets keymaps for each combination of keymap mode and registered case.
---
---@param mode_keymaps table<coerce.StaticModeKeymap>
M.set_static_mode_case_keymaps = function(mode_keymaps)
	local cases = require("coerce.cases").cases
	for _, mode_keymap in pairs(mode_keymaps) do
		for _, case in pairs(cases) do
			set_keymap(mode_keymap.vim_mode, mode_keymap.keymap .. case.keymap, function()
				coerce(mode_keymap.coerce_mode, case)
			end, { desc = case.description, silent = true })
		end
	end
end

---Creates Which Key expand function for case selection.
---
---@param mode coerce.Mode
---@return fun(): wk.Spec[]
local create_wk_expand = function(mode)
	return function()
		---@type wk.Spec[]
		local ret = {}
		for i, c in ipairs(require("coerce.cases").cases) do
			ret[i] = {
				[1] = c.keymap,
				[2] = function()
					local notify = require("coerce.vim.notify").notify
					return require("coerce.conversion").spawn_coerce(mode, c.case, notify)
				end,
				desc = c.description,
			}
		end
		return ret
	end
end

M.which_key_expand = {
	normal_mode = create_wk_expand(require("coerce.mode").normal_mode),
	normal_no_lsp_mode = create_wk_expand(require("coerce.mode").normal_no_lsp_mode),
	motion_mode = create_wk_expand(require("coerce.mode").motion_mode),
	visual_mode = create_wk_expand(require("coerce.mode").visual_mode),
}

return M
