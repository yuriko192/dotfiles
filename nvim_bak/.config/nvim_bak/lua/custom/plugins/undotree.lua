return {
  {
    'mbbill/undotree',
    config = function()
      -- DiffAutoOpen runs `undo`/`redo` on BufWritePost to build the diff.
      -- A failed FileType/checktime hook in the middle leaves the saved
      -- buffer as the only reachable undo node.
      vim.g.undotree_DiffAutoOpen = 0
      vim.g.undotree_UndoDir = vim.fn.stdpath('state') .. '/undo'
      vim.keymap.set('n', '<leader>ut', vim.cmd.UndotreeToggle, { desc = '[U]ndoTree [T]oggle' })
    end,
  },
}
