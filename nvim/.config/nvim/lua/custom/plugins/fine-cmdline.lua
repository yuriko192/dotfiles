if vim.g.vscode then
  return
end

vim.pack.add {
  'https://github.com/MunifTanjim/nui.nvim',
  'https://github.com/VonHeikemen/fine-cmdline.nvim',
}
require('fine-cmdline').setup()
vim.keymap.set('n', ':', '<cmd>FineCmdline<CR>', { noremap = true })
