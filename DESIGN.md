# Purpose

TsienVim is a personal Neovim configuration for JavaScript/TypeScript, Vue, Rust, and Python development. It favors explicit language ownership and predictable loading over distribution-style abstraction.

# System model

- `core.project` detects project roots, local executables, Python environments, and frontend toolchains.
- Native Neovim LSP owns navigation and code intelligence.
- Conform owns formatting. Language-server formatting is disabled where Conform has an explicit formatter.
- Code diagnostics come from language servers, rendered cleanly with `tiny-inline-diagnostic.nvim`.
- Mason integrations install tools, but project-local executables and Rust project toolchains take precedence at runtime.

# Invariants

1. LSP attachment must not load completion, debugger UI, Mason, or SchemaStore. `mason.nvim` loads on `:Mason` or `:TsienSetup`; `SchemaStore.nvim` loads only when `jsonls`/`yamlls` initialize; Blink loads on `InsertEnter`/`CmdlineEnter` using native `vim.snippet` (no LuaSnip). Rust does not automatically build debugger targets. Python environments are discovered by `core.project`; the environment picker loads on demand.
2. A frontend buffer uses Oxlint when its project opts into OXC tooling; otherwise ESLint may attach when an ESLint configuration exists. They must not attach together.
3. Oxfmt formats projects that opt into it. Other frontend projects use Prettierd or Prettier. Oxlint does not run as a formatter.
4. Python uses Basedpyright for types and Ruff for linting. Ruff hover is disabled, and save-time formatting does not apply broad Ruff fixes.
5. Rust Analyzer follows `rust-toolchain.toml` or the user's rustup default; the editor never forces the stable toolchain.
6. `core.environment` (`:TsienSetup` / `:TsienCheck`) owns Mason tool installation directly through `mason-registry`, and `stdpath('data')/mason/bin` is added to `PATH` early so Mason itself stays lazy-loaded.
7. Treesitter is registered at startup and starts highlighting on `FileType`, including files opened after startup. Missing parsers retain native syntax. Parser installation and non-LSP tool installation are explicit commands.
8. Snacks owns document reference highlighting. No second CursorHold handler sends duplicate LSP requests.
9. Files classified by Snacks as big files have no syntax parsing, automatic completion, indent/scope rendering, or save-time formatting. This includes files over 1.5 MiB and files with excessively long average lines.

# Key decisions

- Keep the existing plugin stack. Optimize loading dependencies instead of removing useful development features.
- Register Treesitter and rustaceanvim eagerly because their current versions rely on runtime paths and filetype plugins. Their expensive language work remains buffer-specific.
- Use `cargo check` for routine Rust diagnostics, retaining build-script and procedural-macro analysis. `<leader>cC` runs full workspace Clippy explicitly in a terminal; `<leader>dr` loads debugger targets on demand.
- Keep formatting synchronous before save so the file on disk is formatted. Budget 300 ms for Lua, 750 ms for Markdown/SQL, and 500 ms otherwise. Slow formatting remains available through the asynchronous manual command. Formatter failures are visible.
- Big files use plain text rendering rather than falling back to expensive legacy syntax. Snacks quickfile is disabled so it cannot independently start another highlighter.
- Treesitter query compilation is scheduled after file opening, and context loads at `VeryLazy`. This allows an initial frame before expensive first-language query compilation. Existing native highlighters are reused.
- Treesitter owns Vue colors. Native semantic tokens are disabled for Vue buffers with Neovim 0.12's supported buffer filter; TypeScript/JavaScript buffers keep their semantic tokens.

# Interfaces and data flow

- `core.project.eslint_root()` and `core.project.oxlint_root()` are mutually exclusive inputs to LSP root selection.
- `core.project.tailwindcss_root()` opts `tailwindcss` in only when a project has a `tailwind.config.*` or Tailwind package dependency (`tailwindcss` or `@tailwindcss/*`), avoiding `.git`-fallback attachment in non-Tailwind projects.
- `core.project.workspace_typescript_version()`, `core.project.supports_vue_typescript_plugin()`, and `core.project.has_vue_workspace()` guard `vtsls`: Vue workspaces pinned to TypeScript `< 5.0` fall back to `vtsls`'s bundled TypeScript so `@vue/typescript-plugin` (`@vue/language-core` 3.x) does not crash `tsserver`, while non-Vue `< 5.0` workspaces keep their workspace TypeScript with `@vue/typescript-plugin` disabled.
- `core.project.oxfmt_root()` selects the frontend Conform formatter.
- `:Typecheck` runs the nearest package `typecheck` script, or falls back to project-local `tsc --noEmit`. TypeScript diagnostics are written to quickfix.
- Python interpreter discovery prefers active environments, then project virtual environments, then the system interpreter.

# Failure behavior

- Missing optional project tools do not start duplicate fallbacks. Commands report a direct error instead.
- `sqls` is enabled only when an existing binary is available or Go can build the Mason package.
- Failed typechecks open parsed TypeScript diagnostics in quickfix; unparseable command failures are reported verbatim.

# Validation strategy

- Load the configuration headlessly and run plugin health checks.
- Verify Blink and Telescope remain unloaded before their first user action.
- Test ESLint and OXC fixture projects to confirm exclusive LSP ownership.
- Test a Python virtual environment and a Rust project with a toolchain override.
- Compare repeated warm `--startuptime` medians rather than single-run or plugin marketing figures.
- Verify initial and subsequent TypeScript/Rust buffers have active highlighters, and the native node-selection shortcuts expand/shrink selections.
- Verify a 1.8 MiB file opens with a UI, skips parsing/rendering helpers, and skips automatic formatting.
- Run `tests/config.lua` inside the normal configuration for loading and formatting invariants. Measure the previous workspace snapshot and current configuration under the same UI client and cache conditions.

# Theme ownership

- `core.config.colorscheme` selects the default. `core.theme` resolves `auto` from the detected terminal background, applies one theme after Lazy has configured eager theme plugins, and swaps Tsien themes when `'background'` changes at runtime. Third-party specs only configure their themes, so they cannot compete to select the default.
- Background detection relies on Neovim's OSC 11 query; `$COLORFGBG` is consulted only when Neovim did not set `'background'`. Unknown detection falls back to dark. Auto mode swaps only between the configured `background_themes` pair; a manually selected third-party theme is left alone until auto mode loads a Tsien theme again. A pinned Tsien theme restores its own `'background'` if the terminal changes, keeping background-dependent plugin defaults consistent. Terminal-driven colorscheme reloads are marked with `g:tsien_background_reload` so a theme does not force its old background back before the matching theme is selected.
- Tsien Dark is a native local colorscheme (`colors/tsien-dark.lua`) with no third-party runtime dependencies. Its initial baseline exactly reproduces default gruber-darker.nvim at `35cb97959ef01f7193c94c404c13ddb3d4346654`. The upstream plugin is removed from the configured dependencies; a separate checkout can be supplied for optional comparison tests.
- Tsien Light (`colors/tsien-light.lua`) uses Alabaster-matched neutral light surfaces (`#f7f7f7`) with Catppuccin Latte text and One Light inspired syntax accents. It reuses `theme.highlights` with `theme.palette-light` and `theme.highlights-light` overrides for statusline, float titles, diff surfaces, severity colors, icons, and rainbow delimiters that assume a dark background. Both native themes set `'background'` when loaded directly and clear `g:colors_name` before changing it so switching cannot recursively reload the previous colorscheme.
- `theme.palette` preserves the upstream palette names and values. `theme.highlights` contains upstream definitions and local adjustments as plain tables, including upstream highlight names and links. Upstream MIT attribution is retained in `lua/theme/LICENSE.gruber-darker`.
- Loading and lifecycle match upstream: clear highlights when a theme is already active, enable true color, apply definitions, append cursor styling, set all ANSI and foreground/background terminal colors, register help/quickfix window mappings, and clear LSP semantic highlight styles on ColorScheme. Semantic tokens themselves remain enabled according to existing LSP policy. Theme autocmds are removed on ColorSchemePre.
- Palette and highlight modules are reloaded so edits can be reapplied without restarting. Each native theme has its own colorscheme name and autocmd group; shared `GruberDarker*` highlight names preserve the inherited definitions. Tsien Light reuses the shared highlight module and clears it on load so shared edits apply to both themes.
- The initial baseline introduced no extra plugin integrations, color adjustments, syntax reset, or forced background mode. Current local adjustments are documented below. New terminal jobs pick up the palette; existing jobs may retain previous colors.
- `tests/theme.lua` checks reload and switching consistency without external dependencies. With `TSIEN_THEME_REFERENCE` set, it also compares every highlight definition and resolved appearance, terminal colors, cursor and background mode against the pinned upstream reference. It also checks sidebar behavior, reload and switching lifecycle. `tests/theme-light.lua` checks the light theme independently: background mode, terminal palette, sidebars, reload, switching to and from Tsien Dark, and at least 4.5:1 contrast for comments, line numbers, statusline, search, selections, matching brackets, diff text, inline diagnostics, and completion labels/metadata, plus 3:1 completion borders. `tests/theme-auto.lua` runs after VimEnter and checks dark/light swapping on runtime `'background'` changes, third-party theme precedence, manual theme loading, and fixed-theme behavior. Once intentional customization begins, document differences and adjust parity assertions accordingly. Visual review remains necessary for terminal and plugin rendering.

## Readability adjustments

- Preserve theme lifecycle behavior. Yellow is slightly darker (`#ffdd33` → `#e6c72e`) and green is slightly darker (`#73d936` → `#68c431`); these changes also apply to their terminal colors. Other inherited palette values retain the baseline. Property and modern member captures use `niagara` rather than the dim `niagara-1`.
- Search matches use yellow text on a dark warm background (`#403a20`); the current/incremental match uses a yellow background and dark text. Visual selections explicitly use the body foreground to preserve readability over all syntax colors. Identifiers use body text rather than the brighter `fg+1`. Strings are upright while comments retain italics.
- Separate UI roles avoid changing inherited syntax colors: ordinary line numbers use `ui-muted` (`#8a817c`), floating and completion borders use `border` (`#78716c`), and completion descriptions/details/kinds use `menu-muted` (`#b2a9a3`). Blink gets explicit theme groups for labels, yellow matched letters, muted metadata, and borders. Its selection group defines only a background so the selected row does not overwrite matched letters or metadata foregrounds.
- Inline diagnostic messages use non-bold text: red errors, brown warnings, quartz information, and wisteria hints. Gutter signs and floating diagnostics retain severity colors. Message content and LSP diagnostic display settings remain unchanged.
- MatchParen and ErrorMsg use black text on their colored backgrounds. Folded text uses the normal foreground for readability. Diff lines have the existing raised background; DiffText uses the selection background, bold text and underline to distinguish changed characters.
- Tests enforce at least 4.5:1 text contrast for changed reading roles, search, selections, line numbers, and completion labels/metadata on both normal and selected backgrounds. Completion borders maintain at least 3:1 contrast. Quieter inline warnings, preserved warning-sign emphasis, and distinct diff character emphasis remain checked. Optional upstream comparison excludes only the documented changed definitions and their inherited appearance; all other definitions and terminal behavior remain checked after applying the documented yellow/green substitutions.
- Tsien Light uses Alabaster-matched neutral base (`#f7f7f7`), text (`#4c4f69`), and neutral layered surfaces (`#eeeeee`, `#e4e4e4`, `#d6d6d6`, `#c4c4c4`) while keeping One Light inspired syntax and ANSI accents. Muted text, red errors and gold warnings are darkened for contrast on the light surfaces. Statusline and float titles use body text instead of white, search uses a yellow background with dark text and a darker gold current match, and selections use a uniform readable foreground. Diff lines use tinted light surfaces with distinct darker foregrounds; changed characters use a separate gold background, bold text, and underline. Inline diagnostics are non-bold: red errors, orange warnings, and dark cyan information/hints, with gold, red, green, and cyan gutter signs.

- Native Vue syntax gives the whole script region the `javaScript` group, which upstream links to yellow Special. Tsien Dark links that region to Identifier for readable fallback text. Parser installation remains explicit on each machine; Treesitter startup failures for configured languages show the underlying error and `:TSInstallConfigured` recovery command.

- The nvim-web-devicons compatibility entry explicitly loads mini.icons through Lazy before creating the mock, ensuring setup options and ColorScheme callbacks are registered. Tsien Dark defines all nine MiniIcons color groups directly from its palette so icon colors do not inherit unrelated diagnostic or syntax roles.
