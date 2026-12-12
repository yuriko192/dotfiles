if vim.g.vscode then
  return
end

-- Installed but never set up, same as the lazy.nvim spec (no `opts`/`config`).
vim.pack.add {
  'https://github.com/nvim-tree/nvim-web-devicons',
  { src = 'https://github.com/akinsho/bufferline.nvim', version = vim.version.range '*' },
}
