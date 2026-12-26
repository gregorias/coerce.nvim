-- A minimal Neovim config for recording Coerce’s demo GIF.
--
-- It loads Coerce from this repository and pinned versions of the colorscheme and Which Key.

local repo_root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h:h")
vim.opt.rtp:prepend(repo_root)
vim.pack.add({
	{ src = "https://github.com/catppuccin/nvim", name = "catppuccin", version = "v2.0.0" },
	{ src = "https://github.com/folke/which-key.nvim", version = "v3.17.0" },
}, { confirm = false })

vim.o.termguicolors = true
vim.o.number = true
vim.o.cursorline = true
vim.o.laststatus = 3
vim.o.showmode = false
vim.o.ruler = false
vim.o.showcmd = false
vim.o.swapfile = false
vim.cmd.colorscheme("catppuccin-mocha")

require("which-key").setup({ delay = 200, icons = { mappings = false } })
-- Lengthen the highlight so that it shows up in the GIF.
require("coerce").setup({ highlight = { timeout = 600 } })

-- Show typed keys in a float, like a keystroke overlay.
local buf = vim.api.nvim_create_buf(false, true)
local win = nil
local keys = ""
local timer = assert(vim.uv.new_timer())
local hide = function()
	keys = ""
	if win and vim.api.nvim_win_is_valid(win) then
		vim.api.nvim_win_close(win, true)
	end
	win = nil
end
local show = function()
	local text = " " .. keys .. " "
	vim.api.nvim_buf_set_lines(buf, 0, -1, true, { text })
	local config = {
		relative = "editor",
		anchor = "NE",
		row = 0,
		col = vim.o.columns - 2,
		width = vim.fn.strdisplaywidth(text),
		height = 1,
		style = "minimal",
		border = "rounded",
		focusable = false,
		zindex = 300,
	}
	if win and vim.api.nvim_win_is_valid(win) then
		vim.api.nvim_win_set_config(win, config)
	else
		win = vim.api.nvim_open_win(buf, false, config)
		vim.wo[win].winhighlight = "Normal:Search,FloatBorder:Search"
	end
end
vim.on_key(function(_, typed)
	if typed == nil or typed == "" then
		return
	end
	local key = vim.fn.keytrans(typed)
	vim.schedule(function()
		keys = keys .. key
		show()
		timer:stop()
		timer:start(900, 0, vim.schedule_wrap(hide))
	end)
end)
