if vim.g.vscode then
  return
end

vim.pack.add { 'https://github.com/tpope/vim-fugitive' }
vim.keymap.set('n', '<leader>gs', vim.cmd.Git, { desc = 'Toggle Git fugitive' })
vim.keymap.set('n', '<leader>gl', ':Git log<CR>', { desc = 'Toggle Git logs' })
vim.keymap.set('n', '<leader>gb', ':Git blame<CR>', { desc = 'Toggle Git blame' })

-- Fugitive file buffers have an empty 'buftype', so servers attach and reject the non-file URI.
-- Setting 'buftype' instead would also turn off Treesitter highlighting in the diff.
local lsp_start = vim.lsp.start
vim.lsp.start = function(config, opts)
  local bufnr = opts and opts.bufnr or 0
  if vim.api.nvim_buf_get_name(bufnr):match '^fugitive://' then
    return
  end
  return lsp_start(config, opts)
end

local function commit_at_cursor()
  for lnum = vim.fn.line '.', 1, -1 do
    local line = vim.fn.getline(lnum)
    local sha = line:match '^commit (%x+)' or line:match '^(%x%x%x%x%x%x%x+) '
    if sha then
      return sha
    end
  end
end

local function set_folds(whole)
  vim.t.commit_diff_whole = whole
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.wo[win].diff then
      vim.wo[win].foldlevel = whole and 99 or 0
    end
  end
end

local function git(git_dir, ...)
  return vim.fn.systemlist { 'git', '--git-dir=' .. git_dir, '-c', 'core.quotePath=false', ... }
end

local function changed_files(git_dir, sha)
  local files = {}
  for _, line in ipairs(git(git_dir, 'show', '--first-parent', '--format=', '--name-status', '-M', sha)) do
    local parts = vim.split(line, '\t')
    if #parts > 1 then
      local status = parts[1]:sub(1, 1)
      files[#files + 1] = { old = status ~= 'A' and parts[2] or nil, new = status ~= 'D' and parts[#parts] or nil }
    end
  end
  return files
end

local function close_commit_diffs()
  for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
    if vim.t[tab].commit_diff then
      vim.cmd.tabclose(vim.api.nvim_tabpage_get_number(tab))
    end
  end
end

local function open_diff(git_dir, sha, files, whole)
  local parent = git(git_dir, 'rev-parse', '--verify', '--quiet', sha .. '^')[1]

  close_commit_diffs()
  vim.cmd.tabnew()
  vim.bo.bufhidden = 'wipe'
  vim.t.commit_diff = true
  vim.t.commit_diff_whole = whole
  local left = vim.api.nvim_get_current_win()
  vim.cmd 'rightbelow vsplit'
  local right = vim.api.nvim_get_current_win()

  local index = 1
  local show

  local function load(win, rev, path)
    vim.api.nvim_set_current_win(win)
    if path then
      vim.cmd.edit(vim.fn.fnameescape(vim.fn.FugitiveFind(rev .. ':' .. path, git_dir)))
    else
      -- Added and deleted files have no blob on one side.
      vim.cmd.enew()
      vim.bo.buftype = 'nofile'
      vim.bo.bufhidden = 'wipe'
    end

    local function map(key, action, desc)
      vim.keymap.set('n', key, action, { buffer = true, nowait = true, desc = desc })
    end
    map('c', function()
      set_folds(false)
    end, 'Diff: changed lines only')
    map('C', function()
      set_folds(true)
    end, 'Diff: whole file')
    map(']f', function()
      show(index + 1)
    end, 'Diff: next file')
    map('[f', function()
      show(index - 1)
    end, 'Diff: previous file')

    local name = path or '(no file)'
    vim.wo.winbar = ('[%d/%d] %s'):format(index, #files, name):gsub('%%', '%%%%')
  end

  show = function(target)
    index = (target - 1) % #files + 1
    local file = files[index]
    for _, win in ipairs { left, right } do
      vim.api.nvim_win_call(win, vim.cmd.diffoff)
    end
    load(left, parent, file.old)
    load(right, sha, file.new)
    for _, win in ipairs { left, right } do
      vim.api.nvim_win_call(win, vim.cmd.diffthis)
    end
    set_folds(vim.t.commit_diff_whole)
  end

  show(1)
end

local function show_commit(whole)
  local sha = commit_at_cursor()
  if not sha then
    return vim.notify('No commit under cursor', vim.log.levels.WARN)
  end

  local git_dir = vim.fn.FugitiveGitDir()
  local files = changed_files(git_dir, sha)
  if #files == 0 then
    return vim.notify('Commit changes no files', vim.log.levels.WARN)
  end
  open_diff(git_dir, sha, files, whole)
end

vim.api.nvim_create_autocmd('User', {
  pattern = 'FugitivePager',
  group = vim.api.nvim_create_augroup('custom-fugitive-log', { clear = true }),
  callback = function(event)
    local result = vim.fn.FugitiveResult(event.buf)
    if not vim.tbl_contains(result.args or {}, 'log') then
      return
    end
    -- nowait: fugitive's own `c…` commit maps would otherwise delay `c`.
    vim.keymap.set('n', 'c', function()
      show_commit(false)
    end, { buffer = event.buf, nowait = true, desc = 'Commit diff: changed lines only' })
    vim.keymap.set('n', 'C', function()
      show_commit(true)
    end, { buffer = event.buf, nowait = true, desc = 'Commit diff: whole file' })
  end,
})
