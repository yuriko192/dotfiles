if vim.g.vscode then
  return
end

vim.pack.add { 'https://github.com/coder/claudecode.nvim' }
require('claudecode').setup {}

-- <leader>a is taken by harpoon, so Claude Code lives under <leader>c.
local map = vim.keymap.set
map('n', '<leader>cc', '<cmd>ClaudeCode<cr>', { desc = 'Toggle [C]laude' })
map('n', '<leader>cf', '<cmd>ClaudeCodeFocus<cr>', { desc = '[F]ocus Claude' })
map('n', '<leader>cr', '<cmd>ClaudeCode --resume<cr>', { desc = '[R]esume Claude' })
map('n', '<leader>cC', '<cmd>ClaudeCode --continue<cr>', { desc = '[C]ontinue Claude' })
map('n', '<leader>cm', '<cmd>ClaudeCodeSelectModel<cr>', { desc = 'Select Claude [M]odel' })
map('n', '<leader>cb', '<cmd>ClaudeCodeAdd %<cr>', { desc = 'Add current [B]uffer' })
map('v', '<leader>cs', '<cmd>ClaudeCodeSend<cr>', { desc = '[S]end to Claude' })
map('n', '<leader>ca', '<cmd>ClaudeCodeDiffAccept<cr>', { desc = '[A]ccept diff' })
map('n', '<leader>cd', '<cmd>ClaudeCodeDiffDeny<cr>', { desc = '[D]eny diff' })

vim.api.nvim_create_autocmd('FileType', {
  pattern = { 'neo-tree', 'oil' },
  callback = function(ev)
    map('n', '<leader>cs', '<cmd>ClaudeCodeTreeAdd<cr>', { buffer = ev.buf, desc = 'Add file to Claude' })
  end,
})
