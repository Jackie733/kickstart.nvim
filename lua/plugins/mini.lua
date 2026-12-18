return {
  {
    'JoosepAlviste/nvim-ts-context-commentstring',
    lazy = true,
    opts = {
      enable_autocmd = false,
    },
    init = function()
      -- Integrate context-aware commentstring (Vue/JSX/TSX) with Neovim's built-in `gc`/`gcc`.
      local get_option = vim.filetype.get_option
      ---@diagnostic disable-next-line: duplicate-set-field
      vim.filetype.get_option = function(filetype, option)
        if option == 'commentstring' then
          local ok, internal = pcall(require, 'ts_context_commentstring.internal')
          if ok then
            local cs = internal.calculate_commentstring()
            if cs and cs ~= '' then
              return cs
            end
          end
        end
        return get_option(filetype, option)
      end
    end,
  },
  {
    'echasnovski/mini.nvim',
    event = 'VeryLazy',
    init = function()
      package.preload['nvim-web-devicons'] = function()
        require('lazy').load { plugins = { 'mini.nvim' } }
        require('mini.icons').mock_nvim_web_devicons()
        return package.loaded['nvim-web-devicons']
      end
    end,
    config = function()
      -- Icons (replaces standalone mini.icons + nvim-web-devicons)
      require('mini.icons').setup {
        file = {
          ['.keep'] = { glyph = '󰊢', hl = 'MiniIconsGrey' },
          ['devcontainer.json'] = { glyph = '', hl = 'MiniIconsAzure' },
        },
        filetype = {
          dotenv = { glyph = '', hl = 'MiniIconsYellow' },
        },
      }
      require('mini.icons').mock_nvim_web_devicons()

      -- Better Around/Inside textobjects with Treesitter captures
      local ai = require 'mini.ai'
      ai.setup {
        n_lines = 500,
        custom_textobjects = {
          o = ai.gen_spec.treesitter {
            a = { '@block.outer', '@conditional.outer', '@loop.outer' },
            i = { '@block.inner', '@conditional.inner', '@loop.inner' },
          },
          f = ai.gen_spec.treesitter { a = '@function.outer', i = '@function.inner' },
          c = ai.gen_spec.treesitter { a = '@class.outer', i = '@class.inner' },
          a = ai.gen_spec.treesitter { a = '@parameter.outer', i = '@parameter.inner' },
        },
      }

      -- Add/delete/replace surroundings (brackets, quotes, etc.)
      -- 使用 gz 前缀避免与 flash.nvim 的 s 键冲突
      require('mini.surround').setup {
        mappings = {
          add = 'gza',
          delete = 'gzd',
          find = 'gzf',
          find_left = 'gzF',
          highlight = 'gzh',
          replace = 'gzr',
          update_n_lines = 'gzn',
        },
      }

      -- Auto pairs
      require('mini.pairs').setup()

      -- Highlight TODO / FIXME / HACK / NOTE without loading plenary.nvim
      local hipatterns = require 'mini.hipatterns'
      hipatterns.setup {
        highlighters = {
          fixme = { pattern = '%f[%w]()FIXME()%f[%W]', group = 'MiniHipatternsFixme' },
          hack = { pattern = '%f[%w]()HACK()%f[%W]', group = 'MiniHipatternsHack' },
          todo = { pattern = '%f[%w]()TODO()%f[%W]', group = 'MiniHipatternsTodo' },
          note = { pattern = '%f[%w]()NOTE()%f[%W]', group = 'MiniHipatternsNote' },
        },
      }
    end,
  },
}
