local function pad_dashboard_header(header)
  local lines = vim.split(header, '\n', { plain = true })

  if lines[1] == '' then
    table.remove(lines, 1)
  end
  if lines[#lines] == '' then
    table.remove(lines)
  end

  local width = 0
  for _, line in ipairs(lines) do
    width = math.max(width, vim.api.nvim_strwidth(line))
  end

  for index, line in ipairs(lines) do
    lines[index] = line .. (' '):rep(width - vim.api.nvim_strwidth(line))
  end

  return table.concat(lines, '\n')
end

local function toggle_float_terminal(height, row, id)
  Snacks.terminal.toggle(nil, {
    env = { TSIEN_TERM = id },
    win = {
      position = 'float',
      border = 'rounded',
      width = 0.9,
      height = height,
      row = row,
      wo = {
        number = false,
        relativenumber = false,
        wrap = false,
      },
    },
  })
end

return {
  {
    'akinsho/bufferline.nvim',
    version = '*',
    event = 'VeryLazy',
    keys = {
      { '<leader>bp', '<Cmd>BufferLineTogglePin<CR>', desc = 'Toggle Pin' },
      { '<leader>bP', '<Cmd>BufferLineGroupClose ungrouped<CR>', desc = 'Delete Non-Pinned Buffers' },
      { '<leader>br', '<Cmd>BufferLineCloseRight<CR>', desc = 'Delete Buffers to the Right' },
      { '<leader>bl', '<Cmd>BufferLineCloseLeft<CR>', desc = 'Delete Buffers to the Left' },
      { '<S-h>', '<cmd>BufferLineCyclePrev<cr>', desc = 'Prev Buffer' },
      { '<S-l>', '<cmd>BufferLineCycleNext<cr>', desc = 'Next Buffer' },
      { '[b', '<cmd>BufferLineCyclePrev<cr>', desc = 'Prev Buffer' },
      { ']b', '<cmd>BufferLineCycleNext<cr>', desc = 'Next Buffer' },
      { '[B', '<cmd>BufferLineMovePrev<cr>', desc = 'Move buffer prev' },
      { ']B', '<cmd>BufferLineMoveNext<cr>', desc = 'Move buffer next' },
    },
    opts = {
      options = {
        -- stylua: ignore
        close_command = function(n) Snacks.bufdelete(n) end,
        -- stylua: ignore
        right_mouse_command = function(n) Snacks.bufdelete(n) end,
        diagnostics = 'nvim_lsp',
        always_show_bufferline = false,
        separator_style = { '', '' },
        indicator = { style = 'none' },
        max_name_length = 24,
        max_prefix_length = 18,
        show_buffer_close_icons = false,
        show_close_icon = false,
        diagnostics_indicator = function(_, _, diag)
          local icons = TsienVim.icons.diagnostics
          local ret = (diag.error and icons.Error .. diag.error .. ' ' or '') .. (diag.warning and icons.Warn .. diag.warning or '')
          return vim.trim(ret)
        end,
        offsets = {
          {
            filetype = 'snacks_layout_box',
            text = 'Explorer',
            highlight = 'Directory',
            text_align = 'left',
          },
        },
        get_element_icon = function(opts)
          return TsienVim.icons.ft[opts.filetype]
        end,
      },
    },
    config = function(_, opts)
      require('bufferline').setup(opts)
    end,
  },
  -- statusline
  {
    'nvim-lualine/lualine.nvim',
    event = 'VeryLazy',
    init = function()
      vim.g.lualine_laststatus = vim.o.laststatus
      if vim.fn.argc(-1) > 0 then
        -- set an empty statusline till lualine loads
        vim.o.statusline = ' '
      else
        -- hide the statusline on the starter page
        vim.o.laststatus = 0
      end
    end,
    opts = function()
      local icons = TsienVim.icons

      vim.o.laststatus = vim.g.lualine_laststatus

      return {
        options = {
          globalstatus = vim.o.laststatus == 3,
          disabled_filetypes = { statusline = { 'dashboard', 'alpha', 'ministarter', 'snacks_dashboard' } },
        },
        sections = {
          lualine_a = { 'mode' },
          lualine_b = { 'branch' },
          lualine_c = {
            {
              'filename',
              file_status = true,
              path = 1,
            },
          },
          lualine_x = {
            Snacks.profiler.status(),
            -- stylua: ignore
            {
              function() return '  ' .. require('dap').status() end,
              cond = function() return package.loaded['dap'] and require('dap').status() ~= '' end,
              color = function() return { fg = Snacks.util.color 'Debug' } end,
            },
            -- stylua: ignore
            {
              require('lazy.status').updates,
              cond = require('lazy.status').has_updates,
              color = function() return { fg = Snacks.util.color 'Special' } end,
            },
            {
              'diff',
              symbols = {
                added = icons.git.added,
                modified = icons.git.modified,
                removed = icons.git.removed,
              },
              source = function()
                local gitsigns = vim.b.gitsigns_status_dict
                if gitsigns then
                  return {
                    added = gitsigns.added,
                    modified = gitsigns.changed,
                    removed = gitsigns.removed,
                  }
                end
              end,
            },
          },
          lualine_y = {
            { 'progress', separator = ' ', padding = { left = 1, right = 0 } },
            { 'location', padding = { left = 0, right = 1 } },
          },
          lualine_z = {
            'filetype',
          },
        },
        extensions = { 'lazy' },
      }
    end,
  },
  {
    'folke/snacks.nvim',
    priority = 1000,
    lazy = false,
    keys = {
      -- Explorer
      {
        '<leader>e',
        function()
          Snacks.explorer()
        end,
        desc = 'Toggle File Explorer',
      },
      {
        '<leader>ge',
        function()
          Snacks.picker.git_status()
        end,
        desc = 'Git Status Explorer',
      },
      -- Picker
      {
        '<leader>sf',
        function()
          Snacks.picker.files()
        end,
        desc = '[S]earch [F]iles',
      },
      {
        '<leader>sg',
        function()
          Snacks.picker.grep()
        end,
        desc = '[S]earch by [G]rep',
      },
      {
        '<leader>sw',
        function()
          Snacks.picker.grep_word()
        end,
        mode = { 'n', 'x' },
        desc = '[S]earch current [W]ord',
      },
      {
        '<leader>sh',
        function()
          Snacks.picker.help()
        end,
        desc = '[S]earch [H]elp',
      },
      {
        '<leader>sk',
        function()
          Snacks.picker.keymaps()
        end,
        desc = '[S]earch [K]eymaps',
      },
      {
        '<leader>sd',
        function()
          Snacks.picker.diagnostics()
        end,
        desc = '[S]earch [D]iagnostics',
      },
      {
        '<leader>sr',
        function()
          Snacks.picker.resume()
        end,
        desc = '[S]earch [R]esume',
      },
      {
        '<leader>s.',
        function()
          Snacks.picker.recent()
        end,
        desc = '[S]earch Recent Files',
      },
      {
        '<leader>sm',
        function()
          Snacks.picker.marks()
        end,
        desc = '[S]earch [M]arks',
      },
      {
        '<leader>ss',
        function()
          Snacks.picker.pickers()
        end,
        desc = '[S]earch [S]elect Picker',
      },
      {
        '<leader><leader>',
        function()
          Snacks.picker.buffers()
        end,
        desc = '[ ] Find existing buffers',
      },
      {
        '<leader>/',
        function()
          Snacks.picker.lines()
        end,
        desc = '[/] Fuzzily search in current buffer',
      },
      {
        '<leader>s/',
        function()
          Snacks.picker.grep_buffers()
        end,
        desc = '[S]earch [/] in Open Files',
      },
      {
        '<leader>sn',
        function()
          Snacks.picker.files { cwd = vim.fn.stdpath 'config' }
        end,
        desc = '[S]earch [N]eovim files',
      },
      -- Notifications
      {
        '<leader>n',
        function()
          Snacks.notifier.show_history()
        end,
        desc = 'Notification History',
      },
      {
        '<leader>un',
        function()
          Snacks.notifier.hide()
        end,
        desc = 'Dismiss All Notifications',
      },
      -- Terminals
      {
        '<C-\\>',
        function()
          toggle_float_terminal(0.9, nil, 'main')
        end,
        mode = { 'n', 't' },
        desc = 'Toggle Floating Terminal',
      },
      {
        '<leader>ut',
        function()
          toggle_float_terminal(0.4, 0.55, 'bottom')
        end,
        desc = 'Toggle Bottom Terminal',
      },
    },
    init = function()
      vim.api.nvim_create_autocmd('User', {
        pattern = 'VeryLazy',
        callback = function()
          Snacks.toggle.option('spell', { name = 'Spelling' }):map '<leader>us'
          Snacks.toggle.option('wrap', { name = 'Wrap' }):map '<leader>uw'
          Snacks.toggle.option('relativenumber', { name = 'Relative Number' }):map '<leader>ur'
          Snacks.toggle.line_number():map '<leader>ul'
          Snacks.toggle.diagnostics():map '<leader>uD'
          Snacks.toggle.option('conceallevel', { off = 0, on = 2, name = 'Conceal' }):map '<leader>uc'
          Snacks.toggle.treesitter():map '<leader>uT'
          Snacks.toggle.inlay_hints():map '<leader>uh'
          Snacks.toggle.indent():map '<leader>ui'
        end,
      })
    end,
    opts = {
      explorer = {
        enabled = true,
        replace_netrw = false,
      },
      indent = { enabled = true },
      input = { enabled = true },
      notifier = { enabled = true, timeout = 3000 },
      picker = {
        enabled = true,
        ui_select = true,
      },
      terminal = {
        enabled = true,
        win = {
          keys = {
            nav_h = { '<C-h>', '<C-\\><C-n><C-w>h', mode = 't', desc = 'Terminal: Navigate Left' },
            nav_j = { '<C-j>', '<C-\\><C-n><C-w>j', mode = 't', desc = 'Terminal: Navigate Down' },
            nav_k = { '<C-k>', '<C-\\><C-n><C-w>k', mode = 't', desc = 'Terminal: Navigate Up' },
            nav_l = { '<C-l>', '<C-\\><C-n><C-w>l', mode = 't', desc = 'Terminal: Navigate Right' },
          },
        },
      },
      scope = { enabled = true },
      scroll = { enabled = false },
      statuscolumn = { enabled = false },
      words = { enabled = true },
      bigfile = {
        enabled = true,
        notify = false,
        size = require('core.buffer').bigfile_size,
        setup = function(ctx)
          require('core.buffer').disable_bigfile(ctx.buf)
        end,
      },
      -- FileType starts Treesitter consistently for initial and subsequent files.
      quickfile = { enabled = false },
      lazygit = {
        theme = {
          -- MatchParen has a black foreground, unsuitable for terminal borders.
          activeBorderColor = { fg = 'Keyword', bold = true },
          searchingActiveBorderColor = { fg = 'Function', bold = true },
        },
        win = {
          width = 0.98,
          height = 0.98,
        },
      },
      dashboard = {
        enabled = true,
        formats = {
          header = { '%s', align = 'center', hl = 'String' },
        },
        preset = {
          keys = {
            { icon = ' ', key = 'f', desc = 'Find File', action = ':lua Snacks.picker.files()' },
            { icon = ' ', key = 'r', desc = 'Recent Files', action = ':lua Snacks.picker.recent()' },
            { icon = '󰈭 ', key = 'g', desc = 'Find Text', action = ':lua Snacks.picker.grep()' },
            { icon = ' ', key = 's', desc = 'Restore Session', section = 'session' },
            { icon = ' ', key = 'c', desc = 'Config', action = ":lua Snacks.picker.files({ cwd = vim.fn.stdpath('config') })" },
            { icon = '󰒲 ', key = 'l', desc = 'Lazy', action = ':Lazy' },
            { icon = ' ', key = 'q', desc = 'Quit', action = ':qa' },
          },
          header = pad_dashboard_header [[
 ______   ______     __     ______     __   __
/\__  _\ /\  ___\   /\ \   /\  ___\   /\ "-.\ \
\/_/\ \/ \ \___  \  \ \ \  \ \  __\   \ \ \-.  \
   \ \_\  \/\_____\  \ \_\  \ \_____\  \ \_\\"\_\
    \/_/   \/_____/   \/_/   \/_____/   \/_/ \/_/]],
        },
        sections = {
          { section = 'header' },
          { section = 'keys', gap = 1, padding = 1 },
          { section = 'startup' },
        },
      },
    },
  },
}
