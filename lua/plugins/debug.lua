-- debug.lua
--
-- Shows how to use the DAP plugin to debug your code.
--
-- Primarily focused on configuring the debugger for Go, but can
-- be extended to other languages as well. That's why it's called
-- kickstart.nvim and not kitchen-sink.nvim ;)

return {
  -- NOTE: Yes, you can install new plugins here!
  'mfussenegger/nvim-dap',
  -- NOTE: And you can specify dependencies as well
  dependencies = {
    -- Modern single-window tabbed debugger UI for Neovim 0.11+
    {
      'igorlfs/nvim-dap-view',
      opts = {
        auto_toggle = true,
      },
    },

    -- Add your own debuggers here
    'mfussenegger/nvim-dap-python',
    { 'theHamsta/nvim-dap-virtual-text', opts = {} },
  },
  keys = {
    -- Basic debugging keymaps, feel free to change to your liking!
    {
      '<F5>',
      function()
        require('dap').continue()
      end,
      desc = 'Debug: Start/Continue',
    },
    {
      '<F1>',
      function()
        require('dap').step_into()
      end,
      desc = 'Debug: Step Into',
    },
    {
      '<F2>',
      function()
        require('dap').step_over()
      end,
      desc = 'Debug: Step Over',
    },
    {
      '<F3>',
      function()
        require('dap').step_out()
      end,
      desc = 'Debug: Step Out',
    },
    {
      '<leader>db',
      function()
        require('dap').toggle_breakpoint()
      end,
      desc = 'Debug: Toggle Breakpoint',
    },
    {
      '<leader>dB',
      function()
        require('dap').set_breakpoint(vim.fn.input 'Breakpoint condition: ')
      end,
      desc = 'Debug: Set Breakpoint',
    },
    {
      '<leader>dPt',
      function()
        require('dap-python').test_method()
      end,
      desc = 'Debug: Python Test Method',
      ft = 'python',
    },
    {
      '<leader>dPc',
      function()
        require('dap-python').test_class()
      end,
      desc = 'Debug: Python Test Class',
      ft = 'python',
    },
    {
      '<F7>',
      '<cmd>DapViewToggle<cr>',
      desc = 'Debug: Toggle DAP View',
    },
    {
      '<leader>du',
      '<cmd>DapViewToggle<cr>',
      desc = 'Debug: Toggle DAP View',
    },
  },
  config = function()
    local dap = require 'dap'
    local project = require 'core.project'

    for _, adapter in ipairs { 'pwa-node', 'pwa-chrome' } do
      dap.adapters[adapter] = {
        type = 'server',
        host = 'localhost',
        port = '${port}',
        executable = {
          command = 'js-debug-adapter',
          args = { '${port}' },
        },
      }
    end

    dap.adapters.node = function(callback, config)
      config.type = 'pwa-node'
      callback(dap.adapters['pwa-node'])
    end

    local js_filetypes = { 'javascript', 'javascriptreact', 'typescript', 'typescriptreact', 'vue' }
    local function typescript_runtime()
      local runtime = project.find_node_bin(0, 'tsx') or project.find_node_bin(0, 'ts-node')
      if runtime then
        return runtime
      end
      if vim.fn.executable 'bun' == 1 then
        return 'bun'
      end
      if vim.fn.executable 'node' == 1 then
        -- Node.js >= 22.6 supports native TypeScript stripping.
        return 'node'
      end
      error 'Install tsx, ts-node, bun, or Node.js before debugging TypeScript files'
    end
    for _, language in ipairs(js_filetypes) do
      dap.configurations[language] = {
        {
          type = 'pwa-node',
          request = 'launch',
          name = 'Launch file',
          program = '${file}',
          cwd = '${workspaceFolder}',
          console = 'integratedTerminal',
          sourceMaps = true,
          runtimeExecutable = language:find 'typescript' and typescript_runtime or nil,
          skipFiles = { '<node_internals>/**', 'node_modules/**' },
          resolveSourceMapLocations = { '${workspaceFolder}/**', '!**/node_modules/**' },
        },
        {
          type = 'pwa-node',
          request = 'attach',
          name = 'Attach process',
          processId = require('dap.utils').pick_process,
          cwd = '${workspaceFolder}',
          sourceMaps = true,
          skipFiles = { '<node_internals>/**', 'node_modules/**' },
        },
        {
          type = 'pwa-chrome',
          request = 'launch',
          name = 'Launch Chrome',
          url = function()
            return vim.fn.input('URL: ', 'http://localhost:3000')
          end,
          webRoot = '${workspaceFolder}',
          sourceMaps = true,
          skipFiles = { '<node_internals>/**', 'node_modules/**' },
        },
        {
          type = 'pwa-chrome',
          request = 'attach',
          name = 'Attach Chrome',
          port = 9222,
          webRoot = '${workspaceFolder}',
          sourceMaps = true,
          skipFiles = { '<node_internals>/**', 'node_modules/**' },
        },
      }
    end

    local function python_path()
      return project.python_path(0)
    end

    local function debugpy_adapter()
      if vim.fn.executable 'debugpy-adapter' == 1 then
        return 'debugpy-adapter'
      end

      local mason_python = vim.fn.stdpath 'data' .. '/mason/packages/debugpy/venv/bin/python'
      if vim.fn.executable(mason_python) == 1 then
        return mason_python
      end

      return python_path()
    end

    require('dap-python').setup(debugpy_adapter())

    dap.configurations.python = {
      {
        type = 'python',
        request = 'launch',
        name = 'Launch file',
        program = '${file}',
        cwd = function()
          return project.python_root(0) or vim.fn.getcwd()
        end,
        pythonPath = python_path,
        justMyCode = false,
      },
      {
        type = 'python',
        request = 'launch',
        name = 'Launch file with args',
        program = '${file}',
        cwd = function()
          return project.python_root(0) or vim.fn.getcwd()
        end,
        args = function()
          return vim.split(vim.fn.input 'Arguments: ', ' ', { trimempty = true })
        end,
        pythonPath = python_path,
        justMyCode = false,
      },
      {
        type = 'python',
        request = 'launch',
        name = 'Launch module',
        module = function()
          return vim.fn.input 'Module: '
        end,
        cwd = function()
          return project.python_root(0) or vim.fn.getcwd()
        end,
        pythonPath = python_path,
        justMyCode = false,
      },
      {
        type = 'python',
        request = 'launch',
        name = 'Pytest current file',
        module = 'pytest',
        args = function()
          return { vim.fn.expand '%' }
        end,
        cwd = function()
          return project.python_root(0) or vim.fn.getcwd()
        end,
        pythonPath = python_path,
        justMyCode = false,
      },
      {
        type = 'python',
        request = 'attach',
        name = 'Attach debugpy localhost:5678',
        connect = {
          host = '127.0.0.1',
          port = 5678,
        },
        cwd = function()
          return project.python_root(0) or vim.fn.getcwd()
        end,
        pythonPath = python_path,
        justMyCode = false,
      },
    }
  end,
}
