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

-- gopls only starts once a Go buffer exists, so load one hidden to make symbol search work right after `nvim .`
vim.api.nvim_create_autocmd('VimEnter', {
  nested = true,
  callback = function()
    local root = vim.fs.root(vim.fn.getcwd(), { 'go.work', 'go.mod' })
    if not root then return end
    local file = vim.fs.find(function(name) return name:match '%.go$' ~= nil end, { path = root, type = 'file' })[1]
    if file then vim.fn.bufload(vim.fn.bufadd(file)) end
  end,
})

vim.keymap.set('n', '<leader>sG', function()
  local client = vim.lsp.get_clients({ name = 'gopls' })[1]
  if not client then
    vim.notify('gopls is not running (not a Go project, or still starting)', vim.log.levels.WARN)
    return
  end
  local current = vim.api.nvim_get_current_buf()
  require('telescope.builtin').lsp_dynamic_workspace_symbols {
    bufnr = client.attached_buffers[current] and current or next(client.attached_buffers),
    prompt_title = 'Find Go Symbols',
    file_ignore_patterns = { '_test%.go$' },
  }
end, { desc = 'Find Go Symbols' })
