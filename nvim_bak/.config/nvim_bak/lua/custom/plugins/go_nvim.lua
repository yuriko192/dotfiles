if vim.g.vscode then
  return {}
end

vim.env.GOFLAGS = '-mod=readonly'

return {
  {
    'ray-x/go.nvim',
    branch = 'master',
    dependencies = { -- optional packages
      'ray-x/guihua.lua',
      'neovim/nvim-lspconfig',
      { 'nvim-treesitter/nvim-treesitter', branch = 'main', version = false },
    },
    opts = {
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
    },
    config = function(lp, opts)
      require('go').setup(opts)
    end,
    event = { 'CmdlineEnter' },
    ft = { 'go', 'gomod', 'gosum', 'gotmpl', 'gohtmltmpl', 'gotexttmpl', 'templ' },
    build = ':lua require("go.install").update_all_sync()', -- if you need to install/update all binaries
  },
}
