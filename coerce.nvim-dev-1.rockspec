rockspec_format = "3.0"
package = "coerce.nvim"
version = "dev-1"

source = {
	url = "git+https://github.com/gregorias/coerce.nvim",
}

description = {
	summary = "A Neovim plugin for changing keyword case.",
	homepage = "https://github.com/gregorias/coerce.nvim",
	license = "GPL-3.0",
}

dependencies = {
	"lua >= 5.1",
}

test_dependencies = {
	"busted",
	"luacov",
}

build = {
	-- No module list: LuaRocks picks up every module in lua/, and lazy.nvim treats
	-- a builtin build without modules as a plain Lua plugin that needs no build.
	type = "builtin",
}
