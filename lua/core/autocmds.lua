-- [[ Basic Autocommands ]]
--  See `:help lua-guide-autocommands`

local function augroup(name)
  return vim.api.nvim_create_augroup('tsien-' .. name, { clear = true })
end

-- Highlight when yanking (copying) text
vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking (copying) text',
  group = augroup 'highlight-yank',
  callback = function()
    vim.hl.on_yank()
  end,
})

-- Reload files changed outside Neovim (e.g. git checkout, formatters, external CLI tools)
vim.api.nvim_create_autocmd({ 'FocusGained', 'TermClose', 'TermLeave' }, {
  desc = 'Check if buffer needs to be reloaded after external changes',
  group = augroup 'checktime',
  callback = function()
    if vim.o.buftype ~= 'nofile' then
      vim.cmd 'checktime'
    end
  end,
})

-- Restore cursor to last known location when reopening a buffer
vim.api.nvim_create_autocmd('BufReadPost', {
  desc = 'Go to last cursor location when opening a buffer',
  group = augroup 'last-loc',
  callback = function(event)
    local exclude = { gitcommit = true, gitrebase = true }
    local buf = event.buf
    if exclude[vim.bo[buf].filetype] or vim.b[buf].tsien_last_loc then
      return
    end
    vim.b[buf].tsien_last_loc = true
    local mark = vim.api.nvim_buf_get_mark(buf, '"')
    local lcount = vim.api.nvim_buf_line_count(buf)
    if mark[1] > 0 and mark[1] <= lcount then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Auto create missing parent directories when saving a file
vim.api.nvim_create_autocmd('BufWritePre', {
  desc = 'Auto create parent directories on save',
  group = augroup 'auto-create-dir',
  callback = function(event)
    if event.match:match '^%w%w+:[\\/][\\/]' then
      return
    end
    local file = vim.uv.fs_realpath(event.match) or event.match
    vim.fn.mkdir(vim.fn.fnamemodify(file, ':p:h'), 'p')
  end,
})

-- Close auxiliary windows quickly with `q`
vim.api.nvim_create_autocmd('FileType', {
  desc = 'Close auxiliary filetypes with q',
  group = augroup 'close-with-q',
  pattern = {
    'checkhealth',
    'grug-far',
    'help',
    'lspinfo',
    'man',
    'neotest-output',
    'neotest-output-panel',
    'neotest-summary',
    'qf',
    'startuptime',
  },
  callback = function(event)
    vim.bo[event.buf].buflisted = false
    vim.keymap.set('n', 'q', '<cmd>close<cr>', { buffer = event.buf, silent = true, desc = 'Close window' })
  end,
})
