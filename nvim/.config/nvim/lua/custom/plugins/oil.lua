if vim.g.vscode then
  return
end

-- mini.icons ships with mini.nvim (added in init.lua); a separate mini.icons
-- checkout would shadow the same `mini.icons` module.
vim.pack.add { 'https://github.com/nvim-mini/mini.nvim', 'https://github.com/stevearc/oil.nvim' }
require('mini.icons').setup {}
require('oil').setup {
  default_file_explorer = true,
  watch_for_changes = true,
  view_options = {
    show_hidden = true,
  },
}

vim.keymap.set('n', '-', '<CMD>Oil<CR>', { desc = 'Highlight current file' })
