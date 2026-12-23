local function check(condition, message)
  assert(condition, message)
end

local function loaded(name)
  local plugin = require('lazy.core.config').plugins[name]
  return plugin ~= nil and plugin._.loaded ~= nil
end

local function buffer(filetype, lines)
  local bufnr = vim.api.nvim_create_buf(true, false)
  vim.api.nvim_set_current_buf(bufnr)
  vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
  vim.bo[bufnr].filetype = filetype
  return bufnr
end

local function selection_width()
  local start = vim.fn.getpos 'v'
  local cursor = vim.api.nvim_win_get_cursor(0)
  check(start[2] == cursor[1], 'Selection should remain on the fixture line')
  return math.abs(start[3] - cursor[2] - 1) + 1
end

local function press(key)
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(key, true, false, true), 'xt', false)
end

local function run()
  -- Headless startup does not emit UIEnter/VeryLazy; exercise that phase explicitly.
  vim.api.nvim_exec_autocmds('User', { pattern = 'VeryLazy' })
  for _, name in ipairs {
    'mason.nvim',
    'SchemaStore.nvim',
    'plenary.nvim',
    'blink.cmp',
    'nvim-dap',
    'nvim-dap-python',
    'nvim-dap-view',
    'venv-selector.nvim',
    'neotest',
    'crates.nvim',
    'oil.nvim',
    'treesj',
    'codediff.nvim',
    'overseer.nvim',
  } do
    check(not loaded(name), name .. ' loaded before its first action')
  end
  check(vim.g.rustaceanvim.dap.autoload_configurations == false, 'Rust DAP autoload is enabled')
  check(vim.g.rustaceanvim.server.default_settings['rust-analyzer'].check.command == 'check', 'Rust must use routine cargo check')
  check(vim.fn.exists ':TSInstallConfigured' == 2, 'Configured parser installation command is missing')
  check(vim.fn.exists ':TsienSetup' == 2 and vim.fn.exists ':TsienCheck' == 2, 'Tsien environment commands are missing')
  check(type(Snacks.picker.files) == 'function' and type(Snacks.terminal.toggle) == 'function', 'Snacks picker/terminal are not ready')
  vim.api.nvim_exec_autocmds('BufReadPre', { buffer = vim.api.nvim_get_current_buf() })

  -- Mason, SchemaStore, and plenary must stay unloaded even after LSP config initializes on BufReadPre.
  check(not loaded 'mason.nvim', 'mason.nvim loaded eagerly on BufReadPre')
  check(not loaded 'SchemaStore.nvim', 'SchemaStore.nvim loaded eagerly on BufReadPre')
  check(not loaded 'plenary.nvim', 'plenary.nvim loaded eagerly on BufReadPre')
  local resolve_props = vim.lsp.config['*'].capabilities.textDocument.completion.completionItem.resolveSupport.properties
  check(
    vim.tbl_contains(resolve_props, 'detail') and vim.tbl_contains(resolve_props, 'data'),
    'Global LSP capabilities missing blink.cmp resolveSupport fields'
  )

  -- Frontend LSP regression checks: vtsls workspace TS compatibility and tailwindcss root/regex.
  local function write_fixture(path, content)
    vim.fn.mkdir(vim.fs.dirname(path), 'p')
    vim.fn.writefile(vim.split(content, '\n', { plain = true }), path)
  end

  local function find_vue_plugin(cfg)
    local plugins = cfg.settings and cfg.settings.vtsls and cfg.settings.vtsls.tsserver and cfg.settings.vtsls.tsserver.globalPlugins or {}
    for _, plugin in ipairs(plugins) do
      if plugin.name == '@vue/typescript-plugin' then
        return plugin
      end
    end
    return nil
  end

  local function resolve_root(server_name, bufnr)
    local resolved
    local fn = vim.lsp.config[server_name].root_dir
    check(type(fn) == 'function', server_name .. ' root_dir should be a function')
    fn(bufnr, function(dir)
      resolved = dir
    end)
    return resolved
  end

  local tmp_root = vim.fn.tempname()
  local ok_lsp, lsp_err = xpcall(function()
    local legacy_vue = tmp_root .. '/legacy-vue'
    vim.fn.mkdir(legacy_vue .. '/.git', 'p')
    write_fixture(legacy_vue .. '/package.json', '{"dependencies":{"vue":"~3.3"}}')
    write_fixture(legacy_vue .. '/node_modules/typescript/package.json', '{"version":"4.4.4"}')
    write_fixture(legacy_vue .. '/src/App.vue', '<template><div /></template>')

    local modern_vue = tmp_root .. '/modern-vue'
    vim.fn.mkdir(modern_vue .. '/.git', 'p')
    write_fixture(modern_vue .. '/package.json', '{"dependencies":{"vue":"^3.5.13","tailwindcss":"^3.4.17"}}')
    write_fixture(modern_vue .. '/node_modules/typescript/package.json', '{"version":"5.8.3"}')
    write_fixture(modern_vue .. '/tailwind.config.js', 'module.exports = {}')
    write_fixture(modern_vue .. '/src/App.vue', '<template><div /></template>')

    local tailwind_v4 = tmp_root .. '/tailwind-v4'
    vim.fn.mkdir(tailwind_v4 .. '/.git', 'p')
    write_fixture(tailwind_v4 .. '/package.json', '{"devDependencies":{"@tailwindcss/vite":"^4.0.0"}}')
    write_fixture(tailwind_v4 .. '/src/App.tsx', 'export const App = () => null')

    local legacy_react = tmp_root .. '/legacy-react'
    vim.fn.mkdir(legacy_react .. '/.git', 'p')
    write_fixture(legacy_react .. '/package.json', '{"dependencies":{"react":"^17.0.0"}}')
    write_fixture(legacy_react .. '/node_modules/typescript/package.json', '{"version":"4.9.5"}')
    write_fixture(legacy_react .. '/src/index.ts', 'export const x = 1')

    local vtsls_cfg = vim.lsp.config.vtsls
    check(type(vtsls_cfg.before_init) == 'function', 'vtsls should define before_init for workspace TypeScript compatibility')

    local cfg_legacy_vue = vim.deepcopy(vtsls_cfg)
    cfg_legacy_vue.root_dir = legacy_vue
    local legacy_vue_settings = cfg_legacy_vue.settings
    vtsls_cfg.before_init({}, cfg_legacy_vue)
    check(cfg_legacy_vue.settings == legacy_vue_settings, 'vtsls before_init must mutate config.settings in place so client.settings receives updates')
    check(legacy_vue_settings.vtsls.autoUseWorkspaceTsdk == false, 'Legacy Vue (< TS 5) must fall back to bundled TypeScript')
    check(find_vue_plugin(cfg_legacy_vue) ~= nil, 'Legacy Vue must keep @vue/typescript-plugin enabled')

    local cfg_modern_vue = vim.deepcopy(vtsls_cfg)
    cfg_modern_vue.root_dir = modern_vue
    vtsls_cfg.before_init({}, cfg_modern_vue)
    check(cfg_modern_vue.settings.vtsls.autoUseWorkspaceTsdk == true, 'Modern Vue (>= TS 5) should keep workspace TypeScript')
    local modern_vue_plugin = find_vue_plugin(cfg_modern_vue)
    check(
      modern_vue_plugin and modern_vue_plugin.enableForWorkspaceTypeScriptVersions == true,
      'Modern Vue must enable @vue/typescript-plugin for workspace TS'
    )

    local cfg_legacy_react = vim.deepcopy(vtsls_cfg)
    cfg_legacy_react.root_dir = legacy_react
    local legacy_react_settings = cfg_legacy_react.settings
    vtsls_cfg.before_init({}, cfg_legacy_react)
    check(cfg_legacy_react.settings == legacy_react_settings, 'vtsls before_init must mutate config.settings in place for non-Vue workspaces')
    check(legacy_react_settings.vtsls.autoUseWorkspaceTsdk == true, 'Non-Vue legacy TS project should keep workspace TypeScript')
    local react_vue_plugin = find_vue_plugin(cfg_legacy_react)
    check(
      not react_vue_plugin or react_vue_plugin.enableForWorkspaceTypeScriptVersions == false,
      'Non-Vue legacy TS project must not load @vue/typescript-plugin into TS < 5'
    )

    -- Tailwind CSS must not attach to non-Tailwind projects and must support v3 and v4.
    local legacy_vue_buf = vim.fn.bufadd(legacy_vue .. '/src/App.vue')
    check(resolve_root('tailwindcss', legacy_vue_buf) == nil, 'tailwindcss must not attach to non-Tailwind git repos')
    local modern_vue_buf = vim.fn.bufadd(modern_vue .. '/src/App.vue')
    check(resolve_root('tailwindcss', modern_vue_buf) == modern_vue, 'tailwindcss must attach to Tailwind v3 projects')
    local tw_v4_buf = vim.fn.bufadd(tailwind_v4 .. '/src/App.tsx')
    check(resolve_root('tailwindcss', tw_v4_buf) == tailwind_v4, 'tailwindcss must attach to Tailwind v4 projects')

    -- Tailwind custom classRegex entries must all be valid JavaScript regular expressions.
    local class_regex = vim.lsp.config.tailwindcss.settings.tailwindCSS.experimental.classRegex
    check(type(class_regex) == 'table' and #class_regex > 0, 'tailwindcss classRegex should be configured')
    for _, entry in ipairs(class_regex) do
      local patterns = type(entry) == 'table' and entry or { entry }
      for _, pattern in ipairs(patterns) do
        check(type(pattern) == 'string', 'classRegex pattern must be a string')
        if vim.fn.executable 'node' == 1 then
          local res = vim.system({ 'node', '-e', 'new RegExp(process.argv[1], "dg")', pattern }):wait()
          check(res.code == 0, 'Invalid JS RegExp in tailwindcss classRegex: ' .. pattern .. '\n' .. (res.stderr or ''))
        end
      end
    end
  end, debug.traceback)
  vim.fn.delete(tmp_root, 'rf')
  if not ok_lsp then
    error(lsp_err, 0)
  end

  local fixtures = {
    { 'typescript', { 'const total: number = 1 + 2;' } },
    { 'rust', { 'fn main() { let total = 1 + 2; }' } },
    { 'python', { 'def total():', '    return 1 + 2' } },
    { 'lua', { 'local total = 1 + 2' } },
  }
  for _, fixture in ipairs(fixtures) do
    local bufnr = buffer(fixture[1], fixture[2])
    check(
      vim.wait(1000, function()
        return vim.treesitter.highlighter.active[bufnr] ~= nil
      end),
      fixture[1] .. ' subsequent buffer has no Treesitter highlight'
    )
    if fixture[1] == 'python' or fixture[1] == 'rust' then
      check(vim.bo[bufnr].shiftwidth == 4, fixture[1] .. ' should default to 4-space indentation')
    end
  end

  vim.api.nvim_win_set_cursor(0, { 1, 14 })
  press '<C-Space>'
  check(vim.fn.mode() == 'v', 'Syntax node selection did not enter Visual mode')
  local first = selection_width()
  press '<C-Space>'
  local expanded = selection_width()
  check(expanded > first, 'Syntax node selection did not expand')
  press '<BS>'
  check(selection_width() < expanded, 'Syntax node selection did not shrink')
  press '<Esc>'

  local changed = buffer('python', { 'value = 1' })
  check(
    vim.wait(1000, function()
      return vim.treesitter.highlighter.active[changed] ~= nil
    end),
    'Python fixture did not highlight'
  )
  vim.bo[changed].filetype = 'typescript'
  check(
    vim.wait(1000, function()
      local highlighter = vim.treesitter.highlighter.active[changed]
      return highlighter and highlighter.tree:lang() == 'typescript'
    end),
    'Filetype change retained the previous parser'
  )

  local format = require('plugins.conform').opts.format_on_save
  local lua_buf = buffer('lua', { 'local total = 1 + 2' })
  check(format(lua_buf).timeout_ms == 300, 'Lua save budget is wrong')
  local rust_buf = buffer('rust', { 'fn main() {}' })
  check(format(rust_buf).timeout_ms == 500, 'Rust save budget is wrong')
  local big = buffer('bigfile', { 'plain text' })
  check(vim.b[big].completion == false and vim.b[big].snacks_scope == false, 'Big file helpers remain enabled')
  check(vim.bo[big].syntax == '' and not vim.treesitter.highlighter.active[big], 'Big file still has syntax highlighting')
  check(format(big) == nil, 'Big file save formatting is enabled')
  -- Unsaved growth also skips formatting before filetype is reclassified.
  local growing = buffer('text', { string.rep('x', require('core.buffer').bigfile_size + 1) })
  check(format(growing) == nil, 'Oversized normal buffer still formats on save')

  local fallback = buffer('tsien_missing_parser', { 'plain text' })
  vim.bo[fallback].syntax = 'sh'
  local removed = buffer('rust', { 'fn main() {}' })
  vim.api.nvim_buf_delete(removed, { force = true })
  vim.api.nvim_set_current_buf(fallback)
  vim.wait(100, function()
    return false
  end)
  check(not vim.treesitter.highlighter.active[fallback] and vim.bo[fallback].syntax == 'sh', 'Missing parser lost native syntax fallback')

  vim.api.nvim_exec_autocmds('InsertEnter', {})
  check(loaded 'blink.cmp', 'Completion did not load on InsertEnter')
  require('lazy').load { plugins = { 'nvim-dap' } }
  check(type(require('dap').adapters['pwa-node']) == 'table', 'DAP adapters did not configure on demand')
  io.stdout:write 'CONFIG_TESTS_OK\n'
end

vim.defer_fn(function()
  local ok, err = xpcall(run, debug.traceback)
  if not ok then
    io.stderr:write(err .. '\n')
    vim.cmd 'cquit 1'
  else
    vim.cmd 'qa!'
  end
end, 100)
