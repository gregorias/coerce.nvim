# Migration guide

This guide explains how to update your config for breaking changes.
For the full list of changes, see [the changelog](CHANGELOG.md).

## From v6 to v7

### Delete your keymaps

Setup now maps each mode’s keymap followed by a case key, e.g., `crs`, by
default.
Delete your `<Plug>(coerce-{mode})` keymaps and Which Key `expand` specs:

```lua
-- v6
require"coerce".setup{}
vim.keymap.set("n", "cr", "<Plug>(coerce-normal)", { desc = "Coerce word" })
vim.keymap.set("n", "co", "<Plug>(coerce-normal-no-lsp)", { desc = "Coerce word (no LSP)" })
vim.keymap.set("n", "gcr", "<Plug>(coerce-motion)", { desc = "Coerce motion" })
vim.keymap.set("x", "gcr", "<Plug>(coerce-visual)", { desc = "Coerce visual" })

-- v7
require"coerce".setup{}
```

Setup also adds Which Key groups for these keymaps.

The default keymaps are:

| Mode            | Vim mode | Keymap |
| :-------------- | :------- | :----- |
| `normal`        | Normal   | `cr`   |
| `normal-no-lsp` | Normal   | `co`   |
| `motion`        | Normal   | `gC`   |
| `visual`        | Visual   | `gC`   |

To keep other keymaps, e.g., `gcr`, set the modes’ `keymap` fields:

```lua
local modes = vim.deepcopy(require"coerce".default_modes)
modes.motion.keymap = "gcr"
modes.visual.keymap = "gcr"
require"coerce".setup{ modes = modes }
```

To map the keys yourself, use the `<Plug>(coerce-{mode}-{case key})` keymaps.
See [Changing keymaps](README.md#changing-keymaps).

### Pass new cases to setup

`require("coerce").register_case` is gone.
Pass your cases to setup instead:

```lua
-- v6
require"coerce".setup{}
require"coerce".register_case(lowercase)

-- v7
local cases = vim.deepcopy(require"coerce".default_cases)
vim.list_extend(cases, { lowercase })
require"coerce".setup{ cases = cases }
```

### Pass new modes to setup

`require("coerce.keymaps").action` is gone.
Wrap your mode in a mode keymap and pass it to setup instead:

```lua
-- v6
vim.keymap.set("x", "<leader>cf", function()
  require"coerce.keymaps".action(foo_mode)
end, { desc = "Coerce with foo mode" })

-- v7
local modes = vim.deepcopy(require"coerce".default_modes)
modes.foo = {
  name = "foo",
  vim_mode = "x",
  keymap = "<leader>cf",
  coerce_mode = foo_mode,
  description = "Coerce with foo mode",
}
require"coerce".setup{ modes = modes }
```

`default_modes` is now a table keyed by mode name instead of a list, so use
`pairs` instead of `ipairs` to iterate over it.

### Stop using `coerce.input`

`require("coerce.input")` is gone.
It has no replacement.
