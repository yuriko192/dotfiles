if vim.g.vscode then
  return
end

vim.pack.add { 'https://github.com/olrtg/nvim-emmet' }
vim.keymap.set({ 'n', 'v' }, '<leader>ne', require('nvim-emmet').wrap_with_abbreviation, { desc = 'Emmet - Wrap Abbreviation' })
