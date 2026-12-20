local yd = require("yo-dawg")
local c = require("coerce")
local test_helpers = require("tests.helpers")

describe("coerce", function()
	local nvim

	before_each(function()
		nvim = yd.start()
	end)

	after_each(function()
		yd.stop(nvim)
	end)

	describe("register", function()
		it("registers a new case", function()
			local buf = test_helpers.create_buf({ "myCase" })
			local initials = {
				keymap = "i",
				case = function(str)
					return str:sub(1, 1)
				end,
				description = "initials",
			}
			local cases = vim.deepcopy(c.default_cases)
			vim.list_extend(cases, { initials })
			c.setup({ cases = cases })
			vim.api.nvim_feedkeys("cri", "x", false)

			local lines = vim.api.nvim_buf_get_lines(buf, 0, 1, true)
			assert.are.same({ "m" }, lines)

			c.teardown()
		end)

		it("registers a new mode", function()
			local buf = test_helpers.create_buf({ "myCase yourCase" })
			local first_six = {
				name = "first-six",
				vim_mode = "n",
				keymap = "cf",
				coerce_mode = {
					selector = function(cb)
						local region_m = require("coerce.region")
						cb(region_m.region(region_m.modes.CHAR, { 0, 0 }, { 0, 5 }))
					end,
					transformer = require("coerce.transformer").transform_local,
				},
				description = "Coerce the first six characters",
			}
			local modes = vim.deepcopy(c.default_modes)
			modes["first-six"] = first_six
			c.setup({ modes = modes })
			test_helpers.execute_keys("cfu", "x")

			local lines = vim.api.nvim_buf_get_lines(buf, 0, 1, true)
			assert.are.same({ "MY_CASE yourCase" }, lines)

			c.teardown()
		end)
	end)

	describe("static plug keymaps", function()
		it("coerces with every default case", function()
			-- The static `cr{case}` keymaps would shadow the `cr` plug keymap below.
			c.setup({
				keymaps = {
					register_static_mode_case_plug_keymaps = true,
					register_static_mode_case_keymaps = false,
				},
			})
			local expected = {
				c = "myCase",
				d = "my.case",
				k = "my-case",
				n = "m4e",
				p = "MyCase",
				s = "my_case",
				u = "MY_CASE",
				["/"] = "my/case",
				[" "] = "my case",
			}
			for _, case in ipairs(c.default_cases) do
				local buf = test_helpers.create_buf({ "myCase" })
				vim.keymap.set("n", "cr", "<Plug>(coerce-normal-no-lsp-" .. case.keymap .. ")")
				test_helpers.execute_keys("cr", "x")

				local lines = vim.api.nvim_buf_get_lines(buf, 0, 1, true)
				assert.are.same({ expected[case.keymap] }, lines)
			end

			c.teardown()
		end)
	end)

	describe("setup", function()
		describe("keymaps config", function()
			---Returns whether the plug keymaps exist after setup.
			---
			---Uses a remote Neovim, because plug keymaps persist after teardown.
			local get_registered = function(keymaps)
				return nvim:exec_lua(
					[[
					require("coerce").setup({ keymaps = ... })
					return vim.fn.maparg("<Plug>(coerce-normal-u)", "n") ~= ""]],
					{ keymaps }
				)
			end

			it("doesn’t register plug keymaps by default", function()
				assert.is_false(get_registered(nil))
			end)

			it("can enable plug keymaps", function()
				assert.is_true(get_registered({ register_static_mode_case_plug_keymaps = true }))
			end)
		end)
	end)

	describe("teardown", function()
		it("unregisters keymaps", function()
			c.setup({})
			assert.are_not.same("", vim.fn.maparg("cru", "n"))
			c.teardown()
			assert.are.same("", vim.fn.maparg("cru", "n"))
		end)
	end)

	it("works in visual mode", function()
		local buf = test_helpers.create_buf({ "myCase" })
		c.setup({})
		-- `ve` selects the keyword
		-- `gCu` runs upper case coercion
		test_helpers.execute_keys("vegCu", "x")

		local lines = vim.api.nvim_buf_get_lines(buf, 0, 1, true)
		assert.are.same({ "MY_CASE" }, lines)

		-- Visual-mode commands should end up in the normal mode:
		-- https://github.com/gregorias/coerce.nvim/issues/11
		assert.are.same("n", vim.api.nvim_get_mode().mode)

		c.teardown()
	end)

	it("works with motion selection", function()
		local buf = test_helpers.create_buf({ "myCase" })
		c.setup({})
		-- `gCu` starts the operator pending mode with upper case coercion
		-- `e` select the keyword
		test_helpers.execute_keys("gCue", "x")

		local lines = vim.api.nvim_buf_get_lines(buf, 0, 1, true)
		assert.are.same({ "MY_CASE" }, lines)

		c.teardown()
	end)

	it("supports dot repeats", function()
		local buf = test_helpers.create_buf({ "myCase", "yourCase" })
		c.setup({})
		-- `gCu` starts the operator pending mode with upper case coercion
		-- `e` select the keyword
		-- `j` goes down a line
		-- `.` repeats the last action
		test_helpers.execute_keys("gCuej.", "x")

		local lines = vim.api.nvim_buf_get_lines(buf, 0, 2, true)
		assert.are.same({ "MY_CASE", "YOUR_CASE" }, lines)

		c.teardown()
	end)

	it("uses LSP’s rename method when available", function()
		local lines = nvim:exec_lua(
			[[
			local c = require("coerce")
		  local test_helpers = require("tests.helpers")
			local fake_lsp_server_m = require("tests.fake_lsp_server")

			local buf = test_helpers.create_buf({ "myCase", "local myCase" })
			-- LSP rename only works on named buffers.
			vim.api.nvim_buf_set_name(buf, "test.lua")
			local fake_lsp_server = fake_lsp_server_m.server()
			fake_lsp_server.stub_rename("myCase", {
				{ line = 0, character = 0 },
				{ line = 1, character = 6 },
			})
			local client_id = vim.lsp.start({
				name = "fake-lsp-server",
				cmd = function(dispatchers)
					return fake_lsp_server(dispatchers)
				end,
			}, { bufnr = buf })

			c.setup({})
			-- `cru` runs upper case coercion
			test_helpers.execute_keys("cru", "x")

			local lines = vim.api.nvim_buf_get_lines(buf, 0, 2, true)

			vim.lsp.get_client_by_id(client_id):stop(true)
			vim.api.nvim_buf_delete(buf, { force = true })

			c.teardown()

			return lines]],
			{}
		)
		assert.are.same({ "MY_CASE", "local MY_CASE" }, lines)
	end)

	it("coerces current word without LSP using normal_no_lsp_mode", function()
		local lines = nvim:exec_lua(
			[[
			local c = require("coerce")
			local test_helpers = require("tests.helpers")
			local fake_lsp_server_m = require("tests.fake_lsp_server")

			local buf = test_helpers.create_buf({ "myCase", "local myCase" })
			vim.api.nvim_buf_set_name(buf, "test.lua")
			local fake_lsp_server = fake_lsp_server_m.server()
			fake_lsp_server.stub_rename("myCase", {
				{ line = 0, character = 0 },
				{ line = 1, character = 6 },
			})
			local client_id = vim.lsp.start({
				name = "fake-lsp-server",
				cmd = function(dispatchers)
					return fake_lsp_server(dispatchers)
				end,
			}, { bufnr = buf })

			c.setup({})
			test_helpers.execute_keys("cou", "x")

			local lines = vim.api.nvim_buf_get_lines(buf, 0, 2, true)

			vim.lsp.get_client_by_id(client_id):stop(true)
			vim.api.nvim_buf_delete(buf, { force = true })

			c.teardown()

			return lines]],
			{}
		)
		assert.are.same({ "MY_CASE", "local myCase" }, lines)
	end)

	it("works with motion selection even with a user-defined g@ keymap", function()
		local buf = test_helpers.create_buf({ "myCase" })
		vim.keymap.set("n", "g@", '<cmd>echo "Pressed g@"<cr>')
		c.setup({})
		-- `gCu` starts the operator pending mode with upper case coercion
		-- `e` select the keyword
		test_helpers.execute_keys("gCue", "x")

		local lines = vim.api.nvim_buf_get_lines(buf, 0, 1, true)
		assert.are.same({ "MY_CASE" }, lines)
		c.teardown()
	end)

	it("displays an error for a multiline selection in visual mode", function()
		local buf = test_helpers.create_buf({ "myCase", "yourCase" })
		local notification = nil

		c.setup({})
		require("coerce.vim.notify").notify = function(message, level)
			notification = { message = message, level = level }
		end
		-- `Vj` selects 2 lines
		-- `gCu` runs the upper case coersion
		test_helpers.execute_keys("VjgCu", "x")

		local lines = vim.api.nvim_buf_get_lines(buf, 0, 2, true)
		-- Nothing has changed.
		assert.are.same({ "myCase", "yourCase" }, lines)
		-- A notification has been displayed.
		assert.are.same({
			message = "2 lines selected. Coerce supports only single-line visual selections.",
			level = "error",
		}, notification)

		c.teardown()
	end)

	it("coerces current word even with conflicting keymaps", function()
		local buf = test_helpers.create_buf({ "myCase" })
		vim.keymap.set("o", "i", '<cmd>echo "Pressed i"<cr>')
		vim.keymap.set("o", "w", '<cmd>echo "Pressed w"<cr>')
		c.setup({})
		-- `cru` runs upper case coercion
		test_helpers.execute_keys("cru", "x")

		local lines = vim.api.nvim_buf_get_lines(buf, 0, 1, true)
		assert.are.same({ "MY_CASE" }, lines)

		c.teardown()
	end)
end)
