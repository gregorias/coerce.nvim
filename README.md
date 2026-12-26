<!-- markdownlint-disable MD013 MD033 MD041 -->

<div align="center">
  <p>
    <img src="assets/coerce-fist-name.png" align="center" alt="Coerce Logo"
         width="400" />
  </p>
  <p>
    A Neovim plugin for changing keyword case.
  </p>
</div>

Coerce is a Neovim plugin that enables you to quickly change a keyword’s case.
Coerce’s framework is also capable of any short-text, single-command text
manipulation, e.g., turning selected text into its numeronym.

## Example session

![tty](assets/coerce-session.gif)

## ⚡️ Requirements

- Neovim 0.13+ (If you use Neovim 0.11 or 0.12, use v5 with coop.nvim)
- Optional plugin dependencies:
  - [Which Key][which-key]

## 📦 Installation

Install the plugin with your preferred package manager, such as [Lazy]:

```lua
{
  "gregorias/coerce.nvim",
  tag = 'v7.1.0',
  config = function()
    -- Example configuration. For more options, see the configuration section.
    require("coerce").setup()
  end,
}
```

> [!TIP]
> I recommend using `event = 'VeryLazy'` for setup. This way, Coerce’s setup
> does not happen during the initial render.

### Abolish setup

This plugin effectively replaces [Abolish]’s coercion functionality.
If you wish to keep it for its other features, you can disable the coercion
feature like so:

```lua
{
  "tpope/vim-abolish",
  init = function()
    -- Disable coercion mappings. I use coerce.nvim for that.
    vim.g.abolish_no_mappings = true
  end,
}
```

## 🚀 Usage

You can use Coerce to coerce [words][iskeyword] into various **cases** using
**modes**.

- A **case** is a function that changes a word into another word, e.g., the
  word’s camel case version.
- A **mode** specifies how Coerce triggers, selects and transforms the word,
  e.g., select whatever is currently visually selected.

### Quick start

1. Put the cursor inside [a keyword][iskeyword].
2. Press `crX`, where `X` stands for your desired case.
   Which key, if present, will show you hints.

### Built-in cases

| Case              | Key       |
| :---------------- | :-------- |
| camelCase         | c         |
| dot.case          | d         |
| kebab-case        | k         |
| [n12e][Numeronym] | n         |
| PascalCase        | p         |
| snake_case        | s         |
| UPPER_CASE        | u         |
| path/case         | /         |
| space case        | `<space>` |

### Built-in modes

| Name            | Vim mode | Selector                  | Transformer      | Keymap |
| :-------------- | :------- | :------------------------ | :--------------- | :----- |
| `normal`        | Normal   | current [word][iskeyword] | LSP rename/local | `cr`   |
| `normal-no-lsp` | Normal   | current [word][iskeyword] | local            | `co`   |
| `motion`        | Normal   | motion selection          | local            | `gC`   |
| `visual`        | Visual   | visual selection          | local            | `gC`   |

> [!TIP]
> I recommend `cr` as keymap for the normal mode.
> For the visual mode, I recommend `gC` and not `cr` in order to avoid a conflict
> with [the default `c`](https://neovim.io/doc/user/change.html#v_c).

### Keymaps

Setup maps each mode’s keymap followed by a case key, e.g., `crs` coerces the
current word to snake_case.

If you enable `keymaps.register_static_mode_case_plug_keymaps`, Coerce also
exposes each mode and case pair as `<Plug>(coerce-{mode}-{case key})`, e.g.,
`<Plug>(coerce-normal-s)`.

### Tips & tricks

#### Visually selecting a previously changed keyword

You may coerce a keyword in such a way that it stops being keyword, e.g., you
use the path case in most programming languages.
In that case, just running `cr` again won’t fully revert the case.
You’ll need to visually select the word to fix it.

To quickly select a changed keyword,
[you can configure a special keymap for doing that](https://vim.fandom.com/wiki/Selecting_your_pasted_text).
For example, here’s how I have it set up:

```lua
require"which-key".register({
  g = {
    p = {
      -- "p" makes sense, gv selects the last Visual selection, so this one
      -- selects the last pasted text.
      function()
          vim.api.nvim_feedkeys("`[" .. vim.fn.strpart(vim.fn.getregtype(), 0, 1) .. "`]", "n", false)
      end,
      "Switch to VISUAL using last paste/change",
    },
  },
})
```

With that, I can use `gp` to select whatever I have just coerced.

## ⚙️ Configuration

### Setup

The default configuration looks like so:

```lua
require"coerce".setup{
  -- If you don’t like the default cases, you can override this.
  cases = require"coerce".default_cases,
  -- If you don’t like the default modes, you can override this.
  modes = require"coerce".default_modes,
  -- Which keymaps to register.
  keymaps = {
    -- <Plug>(coerce-{mode}-{case key}), one for each mode and case.
    register_static_mode_case_plug_keymaps = false,
    -- Each mode’s keymap followed by a case key, e.g., `crs`.
    register_static_mode_case_keymaps = true,
    -- Which Key groups for the mode keymaps.
    register_which_key_groups = true,
  },
  -- Briefly highlight coerced text, like post-yank highlighting.
  highlight = {
    enabled = true,
    -- How long the highlight lasts in milliseconds.
    timeout = 150,
  },
}
```

You may freely modify the config parameters to your liking.

### Highlighting

Coerce briefly highlights coerced text with the `CoerceChanged` highlight
group, which links to `IncSearch` by default.
To change the highlight, set the group in your config:

```lua
vim.api.nvim_set_hl(0, "CoerceChanged", { link = "Visual" })
```

### Changing keymaps

To change a mode’s keymap, set its `keymap` field.
To leave a mode without a keymap, set its `keymap` to `nil`:

```lua
local modes = vim.deepcopy(require"coerce".default_modes)
modes.normal.keymap = "<leader>cr"
modes["normal-no-lsp"].keymap = nil
require"coerce".setup{ modes = modes }
```

If you’d rather map the keys yourself, switch to the `<Plug>` keymaps:

```lua
require"coerce".setup{
  keymaps = {
    register_static_mode_case_keymaps = false,
    register_static_mode_case_plug_keymaps = true,
  },
}
for _, case in ipairs(require"coerce".default_cases) do
  vim.keymap.set(
    "n",
    "cr" .. case.keymap,
    "<Plug>(coerce-normal-" .. case.keymap .. ")",
    { desc = case.description }
  )
end
```

### Register a new case

You can register a new case by passing it to setup along with the default cases:

```lua
local lowercase = {
  keymap = "l",
  case = function(str)
    return vim.fn.tolower(str)
  end,
  description = "lowercase",
}
local cases = vim.deepcopy(require"coerce".default_cases)
vim.list_extend(cases, { lowercase })
require"coerce".setup{ cases = cases }
```

### Register a new mode

You can register a new mode by passing it to setup along with the default modes:

```lua
local foo_mode = {
  name = "foo",
  vim_mode = "x",
  keymap = "<leader>cf",
  coerce_mode = {
    selector = function(cb)
      local s, e = -- Your function that finds start and end points.
                   -- For example, returning {0, 0}, {0, 5} selects the first 6
                   -- characters of the current buffer.
      local region_m = require"coerce.region"
      cb(region_m.region(region_m.modes.CHAR, s, e))
    end,
    transformer = require"coerce.transformer".transform_local,
  },
  description = "Coerce with foo mode",
}
local modes = vim.deepcopy(require"coerce".default_modes)
modes.foo = foo_mode
require"coerce".setup{ modes = modes }
```

## ✅ Comparison to similar tools

[Text-case][text-case] is more feature-rich than Coerce, but if you just need to
change case of the current keyword, Coerce is simpler.

| Feature                            | Coerce | [Text-case][text-case] | [Abolish][abolish] |
| :--------------------------------- | :----: | :--------------------: | :----------------: |
| Full Unicode support               |   ✅   |           ❌           |         ❌         |
| [Which Key][which-key] integration |   ✅   |           ✅           |         ❌         |
| [nvim-notify] integration          |   ✅   |           ❌           |         ❌         |
| Current keyword coerce             |   ✅   |           ❌           |         ✅         |
| Visual selection                   |   ✅   |           ✅           |         ❌         |
| Motion selection                   |   ✅   |           ✅           |         ❌         |
| LSP rename                         |   ✅   |           ✅           |         ❌         |
| Kebab case                         |   ✅   |           ✅           |         ✅         |
| [Numeronym] “case”                 |   ✅   |           ❌           |         ❌         |
| Dot repeat support                 |   ✅   |           ✅           |         ✅         |
| Post-coercion highlighting         |   ✅   |           ❌           |         ❌         |
| Custom case support                |   ✅   |           ❌           |         ❌         |
| Custom mode support                |   ✅   |           ❌           |         ❌         |

## 👥 What others are saying

- [“gregorias/coerce.nvim is the best Neovim plugin for changing keyword cases.” (Ben Du, 2026)](https://www.legendu.net/drafts/2025/04/tips-on-astronvim/)

## 🙏 Acknowledgments

This plugin was inspired by [Abolish][abolish]’s coercion feature.
I created this plugin to address Abolish’s shortcomings, which are:

- No integration with [Which Key][which-key] or [Legendary].
- Little configurability.
  I couldn’t extend the plugin with new cases.

I used [Text-case][text-case]’s source code to inform myself on how to do things
in Neovim.

The logo is based on
[a fist SVG from SVG Repo](https://www.svgrepo.com/svg/29542/fist).

## 🔗 See also

- [Toggle](https://github.com/gregorias/toggle.nvim) — My Neovim plugin for
  toggling options.

[abolish]: https://github.com/tpope/vim-abolish
[iskeyword]: https://neovim.io/doc/user/options.html#'iskeyword'
[nvim-notify]: https://github.com/rcarriga/nvim-notify
[text-case]: https://github.com/johmsalas/text-case.nvim
[which-key]: https://github.com/folke/which-key.nvim
[Legendary]: https://github.com/mrjones2014/legendary.nvim
[Lazy]: https://github.com/folke/lazy.nvim
[Numeronym]: https://en.wikipedia.org/wiki/Numeronym#Numerical_contractions
