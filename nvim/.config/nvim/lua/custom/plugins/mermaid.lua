if vim.g.vscode then
  return
end

vim.pack.add {
  { src = 'https://github.com/nvim-treesitter/nvim-treesitter', version = 'main' },
  'https://github.com/kevalin/mermaid.nvim',
}
require('mermaid').setup()

-- Install the tree-sitter parser manually if TSInstall fails
-- :TSInstall mermaid
