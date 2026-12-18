return {
  {
    'linux-cultist/venv-selector.nvim',
    cmd = {
      'VenvSelect',
    },
    dependencies = {
      'neovim/nvim-lspconfig',
    },
    keys = {
      { '<leader>cv', '<cmd>VenvSelect<cr>', desc = '[C]ode Select Python VirtualEnv', ft = 'python' },
    },
    opts = {
      options = {
        notify_user_on_venv_activation = true,
        override_notify = false,
        picker = 'snacks',
      },
    },
  },
}
