# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog][kac], and this project adheres to
[Semantic Versioning][semver].

## Unreleased

### Added

### Changed

### Deprecated

### Removed

### Fixed

### Security

### Chores

## 7.1.0 — 2026-12-26

### Added

- Added highlighting of coerced text, like post-yank highlighting.
  Configure it with the `highlight` setup option and the `CoerceChanged`
  highlight group.

### Chores

- Added `just record-demo`, which records the demo GIF.

## 7.0.0 — 2026-12-26

To update your config, see [the migration guide](MIGRATION.md#from-v6-to-v7).

### Added

- Added the `modes` setup option for registering custom modes.
- Added `<Plug>(coerce-{mode}-{case key})` keymaps for each mode and case pair,
  e.g., `<Plug>(coerce-normal-s)`.
- Added the `keymaps` setup option for choosing whether to register plug keymaps.
- Added static keymaps: setup maps each mode’s `keymap` followed by a case key,
  e.g., `crs`, straight to the coercion.
  Disable them with `keymaps.register_static_mode_case_keymaps = false`.
- Added Which Key groups for the static keymaps.
  Disable them with `keymaps.register_which_key_groups = false`.

### Changed

- **Breaking:** Setup now maps `cr`, `co`, and `gC` followed by a case key by
  default.
  These keymaps shadow your own `cr`, `co`, or `gC` keymaps to `<Plug>`
  keymaps.
  Delete your keymaps, or disable the static keymaps.
- **Breaking:** `require("coerce").default_modes` is now a table keyed by mode
  name instead of a list.

### Removed

- **Breaking:** Removed the `<Plug>(coerce-{mode})` keymaps, which waited for a
  case key, e.g., `<Plug>(coerce-normal)`.
  Use the static keymaps, e.g., `crs`, or `<Plug>(coerce-{mode}-{case key})`
  instead.
- **Breaking:** Removed `require("coerce.input")`.
- **Breaking:** Removed `require("coerce.keymaps").which_key_expand`.
  Which Key runs expanded entries itself, so they work only at the primary
  cursor of Neovim’s multicursor.
  Use the `<Plug>` keymaps instead.
- **Breaking:** Removed `require("coerce").register_case`.
  Nobody at GitHub uses post-setup registration.
  It makes support of static keymaps difficult.
- **Breaking:** Removed `require("coerce.keymaps").action`.
  Pass custom modes to setup instead.
  Post-setup registration makes support of static keymaps difficult.

### Fixed

- `require("coerce").teardown()` now removes Coerce’s keymaps.

### Chores

- `jj check` now checks the working copy once and lints only the current commit
  message, instead of checking out every unpushed change.

## 6.0.1 — 2026-12-13

### Fixed

- Fixed installation with Lazy failing on a stale rockspec module list.

## 6.0.0 — 2026-12-13

### Added

### Changed

- **Breaking:** Coerce now requires Neovim 0.13+. It uses Neovim’s built-in
  `vim.async` instead of Coop.

### Deprecated

### Removed

- Removed the dependency on [Coop](https://github.com/gregorias/coop.nvim).

### Fixed

### Security

### Chores

## 5.1.1 — 2026-10-11

### Chores

- Fixed bump script overwriting changes.

## 5.1.0 — 2026-10-11

### Added

- Added built-in no-LSP, current word rename mode.

## 5.0.2 — 2026-10-11

### Chores

- Updated release scripts to Jujutsu.

## 5.0.1 — 2026-10-11

### Added

### Changed

### Deprecated

### Removed

### Fixed

- Fixed `v:NULL` appearing after processing keywords with extra separators.

### Security

## 5.0.0 — 2026-05-19

### Added

- Added a vimdoc.
- Added `<Plug>` keymaps and Which Key expand bindings.

### Changed

- Decoupled the mode type from its keymap (`coerce.Mode`) and moved to its own
  module.
- Moved case registry into a global module.

### Deprecated

### Removed

- Removed keymap setting.
  The user is now responsible for configuring their keymaps, which is a best
  practice.
- Removed keymap registry

### Fixed

### Security

## 4.3.0 — 2026-05-13

### Added

- Added a health check.

### Changed

### Deprecated

### Removed

### Fixed

### Security

## 4.2.1 — 2026-04-20

### Added

- Started a changelog.

### Changed

### Deprecated

### Removed

### Fixed

### Security

[semver]: https://semver.org/spec/v2.0.0.html
[kac]: https://keepachangelog.com/en/1.1.0/
