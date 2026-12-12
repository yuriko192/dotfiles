vim.pack.add { 'https://github.com/folke/persistence.nvim' }
require('persistence').setup {
  -- add any custom options here
}

vim.keymap.set('n', '<leader>ls', function()
  require('persistence').load()
end, { desc = 'Restore Session' })
vim.keymap.set('n', '<leader>lS', function()
  require('persistence').select()
end, { desc = 'Select Session' })
vim.keymap.set('n', '<leader>ll', function()
  require('persistence').load { last = true }
end, { desc = 'Restore Last Session' })
vim.keymap.set('n', '<leader>lfq', function()
  require('persistence').stop()
end, { desc = "Don't Save Current Session" })
