return {
  {
    'nvim-neotest/neotest',
    dependencies = {
      'nvim-lua/plenary.nvim',
      'nvim-neotest/nvim-nio',
      'nvim-treesitter/nvim-treesitter',
      'nvim-neotest/neotest-python',
      'marilari88/neotest-vitest',
    },
    keys = {
      {
        '<leader>tn',
        function()
          require('neotest').run.run()
        end,
        desc = '[T]est [N]earest',
      },
      {
        '<leader>tf',
        function()
          require('neotest').run.run(vim.fn.expand '%')
        end,
        desc = '[T]est [F]ile',
      },
      {
        '<leader>ta',
        function()
          require('neotest').run.run(vim.uv.cwd())
        end,
        desc = '[T]est [A]ll',
      },
      {
        '<leader>td',
        function()
          require('neotest').run.run { strategy = 'dap' }
        end,
        desc = '[T]est [D]ebug Nearest',
      },
      {
        '<leader>tl',
        function()
          require('neotest').run.run_last()
        end,
        desc = '[T]est [L]ast',
      },
      {
        '<leader>to',
        function()
          require('neotest').output.open { enter = true, auto_close = true }
        end,
        desc = '[T]est [O]utput',
      },
      {
        '<leader>tO',
        function()
          require('neotest').output_panel.toggle()
        end,
        desc = '[T]est [O]utput Panel',
      },
      {
        '<leader>ts',
        function()
          require('neotest').summary.toggle()
        end,
        desc = '[T]est [S]ummary',
      },
      {
        '<leader>tx',
        function()
          require('neotest').run.stop()
        end,
        desc = '[T]est Stop',
      },
    },
    opts = function()
      local project = require 'core.project'
      local adapters = {
        require 'neotest-python' {
          dap = {
            justMyCode = false,
          },
          python = function()
            return project.python_path(0)
          end,
        },
        require 'neotest-vitest',
      }
      local ok, rust_adapter = pcall(require, 'rustaceanvim.neotest')
      if ok then
        table.insert(adapters, rust_adapter)
      end

      return {
        adapters = adapters,
      }
    end,
    config = function(_, opts)
      require('neotest').setup(opts)
    end,
  },
}
