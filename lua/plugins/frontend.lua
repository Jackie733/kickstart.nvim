return {
  {
    'windwp/nvim-ts-autotag',
    ft = { 'html', 'javascriptreact', 'typescriptreact', 'vue' },
    opts = {
      opts = {
        enable_close = true,
        enable_rename = true,
        enable_close_on_slash = false,
      },
    },
  },
  {
    'brenoprata10/nvim-highlight-colors',
    ft = {
      'css',
      'scss',
      'html',
      'javascriptreact',
      'typescriptreact',
      'vue',
    },
    opts = {
      render = 'virtual',
      virtual_symbol = '■',
      virtual_symbol_position = 'inline',
      enable_hex = true,
      enable_short_hex = true,
      enable_rgb = true,
      enable_hsl = true,
      enable_hsl_without_function = true,
      enable_var_usage = true,
      enable_tailwind = true,
      exclude_buftypes = { 'nofile', 'terminal', 'prompt' },
    },
  },
  {
    'dmmulroy/ts-error-translator.nvim',
    ft = { 'typescript', 'typescriptreact', 'javascript', 'javascriptreact', 'vue' },
    opts = {},
  },
}
