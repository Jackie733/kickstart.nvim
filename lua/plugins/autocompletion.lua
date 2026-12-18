-- Autocompletion
return {
  'saghen/blink.cmp',
  event = { 'InsertEnter', 'CmdlineEnter' },
  version = '1.*',
  dependencies = {
    'rafamadriz/friendly-snippets',
    'folke/lazydev.nvim',
  },
  --- @module 'blink.cmp'
  --- @type blink.cmp.Config
  opts = {
    keymap = {
      preset = 'default',
      ['<CR>'] = { 'accept', 'fallback' },
      ['<Tab>'] = { 'select_next', 'snippet_forward', 'fallback' },
      ['<S-Tab>'] = { 'select_prev', 'snippet_backward', 'fallback' },
    },

    appearance = {
      nerd_font_variant = 'mono',
    },

    completion = {
      list = {
        selection = {
          preselect = true,
          auto_insert = false,
        },
      },
      documentation = {
        auto_show = true,
        auto_show_delay_ms = 200,
        update_delay_ms = 120,
        -- Keep completion floats from parsing documentation while typing.
        treesitter_highlighting = false,
        window = {
          max_height = 12,
          border = 'rounded',
          scrollbar = false,
        },
      },
      menu = {
        max_height = 8,
        border = 'rounded',
        scrollbar = false,
        draw = {
          columns = { { 'kind_icon' }, { 'label', 'label_description', gap = 1 } },
          components = {
            kind_icon = {
              text = function(ctx)
                local icon = ctx.kind_icon
                if ctx.item.source_name == 'LSP' and package.loaded['nvim-highlight-colors'] then
                  local color_item = require('nvim-highlight-colors').format(ctx.item.documentation, { kind = ctx.kind })
                  if color_item and color_item.abbr ~= '' then
                    icon = color_item.abbr
                  end
                end
                return icon .. ctx.icon_gap
              end,
              highlight = function(ctx)
                local highlight = 'BlinkCmpKind' .. ctx.kind
                if ctx.item.source_name == 'LSP' and package.loaded['nvim-highlight-colors'] then
                  local color_item = require('nvim-highlight-colors').format(ctx.item.documentation, { kind = ctx.kind })
                  if color_item and color_item.abbr_hl_group then
                    highlight = color_item.abbr_hl_group
                  end
                end
                return highlight
              end,
            },
            label = {
              width = { fill = true, max = 36 },
            },
            label_description = {
              width = { max = 20 },
            },
          },
        },
      },
    },

    cmdline = {
      enabled = true,
    },

    sources = {
      default = { 'lsp', 'path', 'snippets', 'lazydev', 'buffer' },
      providers = {
        lsp = { score_offset = 100 },
        lazydev = { module = 'lazydev.integrations.blink', score_offset = 90 },
        path = { score_offset = 50 },
        snippets = {
          score_offset = 10,
          opts = {
            friendly_snippets = true,
            search_paths = { vim.fn.stdpath 'config' .. '/snippets' },
          },
        },
        buffer = { score_offset = -5, min_keyword_length = 3 },
      },
    },

    -- Uses Neovim's native vim.snippet engine (no LuaSnip/jsregexp overhead).
    snippets = { preset = 'default' },

    fuzzy = { implementation = 'prefer_rust_with_warning' },

    signature = {
      enabled = true,
      window = {
        border = 'rounded',
        treesitter_highlighting = false,
      },
    },
  },
}
