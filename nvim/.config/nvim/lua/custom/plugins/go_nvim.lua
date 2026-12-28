if vim.g.vscode then
  return
end

vim.env.GOFLAGS = '-mod=readonly'

local goarm_dir = vim.env.GOARM_DIR
local arm_gopls = vim.fn.expand '~/go/bin_arm64/gopls'
-- Skipped unless both exist, so machines without an arm64 toolchain keep the default gopls
if goarm_dir and goarm_dir ~= '' and vim.fn.executable(arm_gopls) == 1 then
  vim.env.GOROOT = goarm_dir
  -- gopls shells out to `go`, which must come from the same toolchain
  vim.env.PATH = goarm_dir .. '/bin:' .. vim.env.PATH
  vim.lsp.config('gopls', { cmd = { arm_gopls } })
end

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
