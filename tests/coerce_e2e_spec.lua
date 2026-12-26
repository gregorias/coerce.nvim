local yd = require("yo-dawg")

describe("coerce", function()
	local nvim

	before_each(function()
		nvim = yd.start()
	end)

	after_each(function()
		yd.stop(nvim)
	end)

	it("coerces at each multicursor", function()
		nvim:exec_lua(
			[[
			require("tests.helpers").create_buf({ "foo_bar", "bazXyx" })
			require("coerce").setup({})]],
			{}
		)

		-- Multicursor replays only typed keys, not `nvim_feedkeys`.
		-- `Q` places a multicursor at the first line’s start.
		-- `j` moves the primary cursor to the second line’s start.
		-- `cou` coerces the word at each cursor into UPPER_CASE.
		nvim:input("Qjcou")

		local expected = { "FOO_BAR", "BAZ_XYX" }
		local lines
		vim.wait(1000, function()
			lines = nvim:buf_get_lines(0, 0, -1, true)
			return vim.deep_equal(lines, expected)
		end)
		assert.are.same(expected, lines)

		local highlights = nvim:exec_lua(
			[[
			return vim.iter(require("coerce.highlight").get_highlights(0))
				:map(function(mark)
					return { mark[2], mark[3], mark[4].end_col }
				end)
				:totable()]],
			{}
		)
		assert.are.same({ { 0, 0, 7 }, { 1, 0, 7 } }, highlights)
	end)
end)
