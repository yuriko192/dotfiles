if vim.g.vscode then
  return
end

vim.env.GOFLAGS = '-mod=readonly'

-- Keep go.nvim on `master` for Neovim 0.12; tag v0.11 targets Neovim 0.11 / treesitter `master`.
-- Binaries are installed/updated by the PackChanged hook in init.lua.
vim.pack.add {
  'https://github.com/ray-x/guihua.lua',
  'https://github.com/neovim/nvim-lspconfig',
  { src = 'https://github.com/nvim-treesitter/nvim-treesitter', version = 'main' },
  { src = 'https://github.com/ray-x/go.nvim', version = 'master' },
}
require('go').setup {
  settings = {
    gopls = {
      completeUnimported = true,
      usePlaceholders = true,
      staticcheck = true,
      gofumpt = true,
      analyses = {
        unusedparams = true,
      },
    },
  },
  capabilities = require('blink.cmp').get_lsp_capabilities(),
}
