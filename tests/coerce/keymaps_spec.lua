local keymaps = require("coerce.keymaps")

describe("coerce.keymaps", function()
	describe("get_static_mode_case_plug_keymap_name", function()
		it("names the plug keymap after the mode and the case keymap.", function()
			assert.are.same(
				"<Plug>(coerce-visual-s)",
				keymaps.get_static_mode_case_plug_keymap_name("visual", "s")
			)
		end)
		it("keeps hyphens in the mode name.", function()
			assert.are.same(
				"<Plug>(coerce-normal-no-lsp-u)",
				keymaps.get_static_mode_case_plug_keymap_name("normal-no-lsp", "u")
			)
		end)
		it("keeps non-alphanumeric case keymaps.", function()
			assert.are.same(
				"<Plug>(coerce-motion- )",
				keymaps.get_static_mode_case_plug_keymap_name("motion", " ")
			)
			assert.are.same(
				"<Plug>(coerce-motion-/)",
				keymaps.get_static_mode_case_plug_keymap_name("motion", "/")
			)
		end)
	end)
end)
