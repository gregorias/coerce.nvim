--- A standalone module health checks.
local M = {}

--- Checks Coerce's health.
---
---@return nil
M.check = function()
	vim.health.start("Coerce")
	if vim.fn.has("nvim-0.13") == 1 then
		vim.health.ok("Neovim 0.13+ found.")
	else
		vim.health.error(
			"Neovim 0.13+ not found.",
			"Coerce requires Neovim 0.13+, because it uses vim.async. Upgrade Neovim or downgrade Coerce."
		)
	end
	local which_key_status = pcall(require, "which-key")
	if which_key_status then
		vim.health.ok("Which Key found.")
	else
		vim.health.warn(
			"Which Key not found.",
			"Coerce can use Which Key to show hints. Consider adding Which Key."
		)
	end
end

return M
