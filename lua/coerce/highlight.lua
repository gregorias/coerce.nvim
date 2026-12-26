---A module for highlighting coerced text, like Neovim’s post-yank highlighting (`vim.hl.hl_op`).
local M = {}

---The highlight group of coerced text.
M.higroup = "CoerceChanged"

local ns = vim.api.nvim_create_namespace("coerce.highlight")

---Functions that clear the current highlights.
---
---@type fun()[]
local clears = {}

---Defines the highlight group unless the user or the colorscheme already has.
M.define_higroup = function()
	vim.api.nvim_set_hl(0, M.higroup, { link = "IncSearch", default = true })
end

---Highlights a single-line text that starts at the given position.
---
---Clears the previous highlights, except during a multicursor cascade, so that each cursor keeps
---its highlight.
---
---@param buffer integer
---@param row integer The zero-indexed row.
---@param col integer The zero-indexed byte column.
---@param text string The highlighted text.
---@param timeout integer How long the highlight lasts in milliseconds.
M.highlight = function(buffer, row, col, text, timeout)
	if not vim.v.cascading then
		for _, clear in ipairs(clears) do
			clear()
		end
		clears = {}
	end
	local _, clear = vim.hl.range(buffer, ns, M.higroup, { row, col }, { row, col + #text }, {
		timeout = timeout,
	})
	table.insert(clears, clear)
end

---Returns the highlights in the buffer.
---
---@param buffer integer
---@return table[]
M.get_highlights = function(buffer)
	return vim.api.nvim_buf_get_extmarks(buffer, ns, 0, -1, { details = true })
end

return M
