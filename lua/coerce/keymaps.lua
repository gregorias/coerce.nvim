---A module with final keymaps and their utilities.
local M = {}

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

---A Coerce mode with the metadata necessary to expose it as a keymap.
---
---@class coerce.ModeKeymap
---@field name string @The name of this mode. The mode is exposed as `<Plug>(coerce-{name})`.
---@field vim_mode coerce.VimMode|coerce.VimMode[] @The Neovim mode(s) in which the keymap works.
---@field coerce_mode coerce.Mode @The Coerce mode to run.
---@field description string @The description of this mode.

---Waits for a case character and coerces text with the matching case.
---
---@param mode coerce.Mode
local coerce = function(mode)
	local notify = require("coerce.vim.notify").notify
	local case_char = require("coerce.input").get_char()
	if case_char == nil then
		return
	end
	for _, case in ipairs(require("coerce.cases").cases) do
		if case_char == case.keymap then
			require("coerce.conversion").spawn_coerce(mode, case.case, notify)
			return
		end
	end
end

---Registers a `<Plug>` keymap for each mode.
---
---@param modes coerce.ModeKeymap[]
M.register_plug_keymaps = function(modes)
	for _, mode in ipairs(modes) do
		set_keymap(mode.vim_mode, "<Plug>(coerce-" .. mode.name .. ")", function()
			coerce(mode.coerce_mode)
		end, { desc = mode.description, silent = true })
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
