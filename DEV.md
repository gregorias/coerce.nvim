# 🛠️ Developer documentation

This is a documentation file for developers.

## Dev environment setup

This project requires the following tools:

- [Commitlint]
- [Just]
- [Lefthook]
- [LuaRocks]
- [Lychee]
- [Stylua]

Run the initialization script:

```shell
just init
```

## Ops

### Testing

To generate and open a test coverage report:

```shell
rm luacov.stats.out && just test && just generate-test-coverage-report && open luacov-html/index.html
```

### Demo GIF

To re-record the demo GIF, `assets/coerce-session.gif`:

```shell
just record-demo
```

The recording requires [VHS] and ttyd.
`scripts/demo/session.tape` types the session into Neovim, which runs with
the isolated config in `scripts/demo/config.lua`.

### Version release & distribution

1. Cut off a version in `CHANGELOG.md` by moving the content of “Unreleased” to
   “TBR — \<date\>”. Commit with `chore: cut off changelog`
1. Bump the version with a commit & tag:
   `just bump`.
1. Release the version commit & tag:
   `just push-current-version`.

## Test setup

This section explains how the testing harness works.
The whole setup uses Busted as the test runner and DSL for tests.

`busted` is configured by `.busted`.
It effectively launches `tests/nvim-shim BUSTED_RUNNER`.

`nvim-shim` sets up and exports configuration variables that isolate Neovim’s
configuration to one in `.tests/xdg`.
It also uses `tests/init.lua` for the setup.

Within that Neovim/Lua environment `BUSTED_RUNNER` runs `*_spec.lua` scripts.

Some spec files go a bit further and launch a remote-controlled Neovim to run
test code in isolation.
That remote-controlled Neovim inherits the config variables.
Assertions are still done in the `nvim-shim` environment though.

```mermaid
graph TD
    User["User / CI"] -- "Executes" --> Busted["Busted (.busted)"]
    Busted -- "Invokes" --> NvimShim["tests/nvim-shim"]

    subgraph Isolation["Neovim Test Environment"]
        NvimShim -- "Sets" --> XDG["XDG_* Env Vars"]
        NvimShim -- "Loads" --> InitLua["$XDG_CONFIG_HOME/nvim/init.lua"]
        NvimShim -- "Launches" --> BustedProcess["Busted Runner"]
        BustedProcess -- "Runs" --> E2eSpecFiles["*_e2e_spec.lua"]
        E2eSpecFiles -- "Spawns" --> RemoteNvim["Remote Neovim"]

        BustedProcess -- "Runs" --> SpecFiles["*_spec.lua"]
        XDG -- "Redirects to" --> TestXDG[".tests/xdg"]
        RemoteNvim -- "Inherits" --> XDG

        subgraph Remote["Remote Neovim Test Environment"]
            RemoteNvim -- "Executes" --> IsolatedCode["Isolated Test Code"]
        end

        RemoteNvim -- "Loads" --> InitLua["$XDG_CONFIG_HOME/nvim/init.lua"]

        SpecFiles -- "Validates" --> Assertions["Assertions & Results"]
        E2eSpecFiles -- "Validates" --> Assertions["Assertions & Results"]
    end
```

### Coverage

We initialize Luacov in Neovim’s init.lua.
Initializing Luacov in the most outer layer, Busted, didn’t work — Luacov wasn’t
accurately capturing tested code.

## Architecture

```mermaid
---
title: Coerce.nvim module structure
---
graph LR
  coerce[coerce.lua]

  subgraph "coerce/"
    health

    subgraph "Logic"
      case
      mode
      keymaps
      highlight
      transformer
      conversion ---> mode
      conversion --> highlight
      mode --> selector
      mode --> transformer
      keymaps ---> conversion
    end

    subgraph "Utils"
      region
      string
    end

    subgraph "Neovim Utils"
      operator
      visual
    end

    subgraph "vim" [vim/]
      vim-api[vim.api]
      vim-fn[vim.fn]
      vim-lsp[vim.lsp]
    end

    case --> string
    transformer --> region
    selector --> region
    operator --> region
    visual --> region

    selector --> operator
    selector --> visual

    keymaps --> vim
    transformer --> vim
    operator --> vim
    visual --> vim
  end

  coerce --> case
  coerce --> mode
  coerce --> keymaps

  vim-api --> region
```

### Module Breakdown

- **Entry point**:
  `coerce.lua` initializes the plugin and orchestrates the different components.
- **Logic**:
  Contains the core transformation logic, including case conversion rules and
  application strategies (local vs. LSP rename).
- **vim/**:
  Utilities for Neovim API.

## ADRs

### Using LuaRocks

I set up this plugin as a Lua package using LuaRocks.
Neovim plugins are effectively Lua packages that just use Neovim as the
interpreter.
Using LuaRocks lets me easily install and use Busted or LuaCov for tests.

### Default keymaps

- I am neither using nor recommending `gc` prefix, because it is taken by the
  built-in commenting operator.
- I use `co` and `cr` in the normal mode, because it is safe:
  `o` and `r` are not motions that would conflict with the change command.

### Defining keymaps

This plugin allows for final keymap definition to the user that only provides
`<Plug>` and Which Key bindings.

This avoids adding yet another flawed DSL for setting up keymaps.

We still provide a default that sets keymaps for the user for ergonomics.

### Static keymaps

Setup registers a keymap for each mode and case pair, e.g., `crs`, instead of
one keymap per mode that waits for a case key.

Key hints need to see every case.
Which Key’s `expand` used to provide that for the waiting keymaps, but Which
Key runs the expanded entries itself, so they work only at the primary cursor
of Neovim’s multicursor.
Preregistering all cases makes them regular keymaps, which Which Key lists and
Neovim runs at every cursor.

The many keymaps are cheap: one costs about 3 µs to register.

### No dynamic mode/case registration

This plugin only allows registering cases and modes in setup.
Nobody seems to need dynamic registration and setup registration makes coding
easier.

### Lazy initialization

I did not optimize initial loading times of this plugin.
It’s short anyway (1–2 ms) and running setup on `VeryLazy` seems good enough.

Using `VeryLazy` is necessary anyway for this plugin to have ≈0
impact[^lazy-impact] on the initial render.

[Commitlint]: https://github.com/conventional-changelog/commitlint
[Lefthook]: https://github.com/evilmartians/lefthook
[LuaRocks]: https://luarocks.org/
[Lychee]: https://github.com/lycheeverse/lychee
[Just]: https://just.systems/
[Stylua]: https://github.com/JohnnyMorganz/StyLua
[VHS]: https://github.com/charmbracelet/vhs

[^lazy-impact]:

Just having the plugin spec adds <1 ms to startup times.
