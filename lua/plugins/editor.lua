return {
  {
    'stevearc/oil.nvim',
    cmd = 'Oil',
    keys = {
      { '-', '<cmd>Oil<cr>', desc = 'Open Parent Directory (Oil)' },
    },
    opts = {
      default_file_explorer = false,
      delete_to_trash = true,
      skip_confirm_for_simple_edits = true,
      view_options = {
        show_hidden = true,
      },
      keymaps = {
        ['q'] = 'actions.close',
        ['<Esc>'] = 'actions.close',
      },
    },
    config = function(_, opts)
      require('oil').setup(opts)
      vim.api.nvim_create_autocmd('User', {
        pattern = 'OilActionsPost',
        group = vim.api.nvim_create_augroup('tsien-oil-rename', { clear = true }),
        callback = function(event)
          if event.data and event.data.actions then
            for _, action in ipairs(event.data.actions) do
              if action.type == 'move' and action.src_url and action.dest_url then
                Snacks.rename.on_rename_file(action.src_url, action.dest_url)
              end
            end
          end
        end,
      })
    end,
  },
  {
    'Wansmer/treesj',
    dependencies = { 'nvim-treesitter/nvim-treesitter' },
    keys = {
      {
        '<leader>j',
        function()
          require('treesj').toggle()
        end,
        desc = 'Split / [J]oin Code Block',
      },
    },
    opts = {
      use_default_keymaps = false,
      max_join_length = 160,
    },
  },
  {
    'rachartier/tiny-inline-diagnostic.nvim',
    event = 'LspAttach',
    priority = 1000,
    opts = {
      preset = 'modern',
      options = {
        show_source = {
          enabled = true,
          if_many = true,
        },
        multilines = {
          enabled = true,
        },
      },
    },
  },
  {
    'esmuellert/codediff.nvim',
    cmd = 'CodeDiff',
    keys = {
      { '<leader>gd', '<cmd>CodeDiff<cr>', desc = '[G]it [D]iff Workspace (CodeDiff)' },
    },
    opts = {},
  },
  {
    'stevearc/overseer.nvim',
    cmd = { 'OverseerRun', 'OverseerToggle', 'OverseerTaskAction', 'OverseerOpen', 'OverseerClose' },
    keys = {
      { '<leader>or', '<cmd>OverseerRun<cr>', desc = '[O]verseer [R]un Task' },
      { '<leader>ot', '<cmd>OverseerToggle<cr>', desc = '[O]verseer [T]oggle Tasks' },
      { '<leader>oa', '<cmd>OverseerTaskAction<cr>', desc = '[O]verseer Task [A]ction' },
    },
    opts = {},
  },
}
