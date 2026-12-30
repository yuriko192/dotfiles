if vim.g.vscode then
  return
end

vim.pack.add { 'https://github.com/tpope/vim-fugitive' }
vim.keymap.set('n', '<leader>gs', vim.cmd.Git, { desc = 'Toggle Git fugitive' })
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

local log_popup

local function close_log()
  if log_popup then
    vim.api.nvim_clear_autocmds { group = 'custom-log-popup' }
    for _, win in ipairs(log_popup.wins) do
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_close(win, true)
      end
    end
    log_popup = nil
  end
end

local function parse_log_commits(out)
  local commits, cur = {}, nil
  for _, line in ipairs(out) do
    local sha = line:match '^commit (%x+)'
    if sha then
      cur = { sha = sha, lines = { line } }
      commits[#commits + 1] = cur
    elseif cur then
      cur.lines[#cur.lines + 1] = line
      local author = line:match '^Author: (.+)$'
      if author then
        cur.author = author:gsub('%s*<[^>]*>%s*$', '')
      end
      local date = line:match '^Date:%s+(.+)$'
      if date then
        cur.date = date
      end
      if not cur.subject then
        cur.subject = line:match '^    (%S.*)$'
      end
    end
  end
  for _, c in ipairs(commits) do
    c.author = c.author or '?'
    c.date = c.date or '?'
    c.subject = c.subject or ''
  end
  return commits
end

local function current_git()
  local path = vim.api.nvim_buf_get_name(0)
  local dir = vim.fn.fnamemodify(path, ':h')
  local name = vim.fn.fnamemodify(path, ':t')
  local git_dir = vim.fn.FugitiveGitDir()
  if git_dir == '' then
    git_dir = vim.fn.systemlist({ 'git', '-C', dir, 'rev-parse', '--absolute-git-dir' })[1] or ''
  end
  return dir, name, git_dir
end

local function history_popup(args, title, dir, git_dir)
  if log_popup then
    return close_log()
  end
  if git_dir == '' then
    return vim.notify('Not in a git repository', vim.log.levels.WARN)
  end
  local cmd = { 'git', '-C', dir }
  vim.list_extend(cmd, args)
  local out = vim.fn.systemlist(cmd)
  if vim.v.shell_error ~= 0 then
    return vim.notify('git log failed: ' .. table.concat(out, ' '), vim.log.levels.WARN)
  end
  if #out == 0 then
    return vim.notify('No commits found', vim.log.levels.WARN)
  end
  local commits = parse_log_commits(out)
  if #commits == 0 then
    return vim.notify('No commits for range', vim.log.levels.WARN)
  end

  local total = math.min(vim.o.columns - 8, 176)
  local left_w = math.min(56, math.max(30, math.floor(total * 0.34)))
  local right_w = total - left_w
  local height = math.min(vim.o.lines - 6, math.max(12, #out))
  local top = math.max(0, math.floor((vim.o.lines - height) / 2) - 1)
  local left_col = math.max(0, math.floor((vim.o.columns - total - 4) / 2))

  local summary_w = math.max(8, left_w - 31)
  local rows = {}
  for i, c in ipairs(commits) do
    rows[i] = ('%s %s %-10s %s'):format(
      c.sha:sub(1, 8),
      c.date:sub(1, 10),
      vim.fn.strcharpart(c.author, 0, 10),
      vim.fn.strcharpart(c.subject, 0, summary_w)
    )
  end

  local left_buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(left_buf, 0, -1, false, rows)
  vim.bo[left_buf].modifiable = false
  vim.bo[left_buf].bufhidden = 'wipe'

  local right_buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(right_buf, 0, -1, false, commits[1].lines)
  vim.bo[right_buf].modifiable = false
  vim.bo[right_buf].bufhidden = 'wipe'
  vim.bo[right_buf].filetype = 'diff'

  local left_win = vim.api.nvim_open_win(left_buf, true, {
    relative = 'editor',
    row = top,
    col = left_col,
    width = left_w,
    height = height,
    border = 'rounded',
    title = ' ' .. title .. ' ',
    title_pos = 'center',
  })
  local right_win = vim.api.nvim_open_win(right_buf, false, {
    relative = 'editor',
    row = top,
    col = left_col + left_w + 2,
    width = right_w,
    height = height,
    border = 'rounded',
    title = ' changes ',
    title_pos = 'center',
  })
  log_popup = { wins = { left_win, right_win } }
  vim.wo[left_win].wrap = false
  vim.wo[left_win].cursorline = true
  vim.wo[right_win].wrap = false

  local function preview()
    local c = commits[vim.api.nvim_win_get_cursor(left_win)[1]]
    if not c then
      return
    end
    vim.bo[right_buf].modifiable = true
    vim.api.nvim_buf_set_lines(right_buf, 0, -1, false, c.lines)
    vim.bo[right_buf].modifiable = false
    vim.api.nvim_win_set_cursor(right_win, { 1, 0 })
  end

  local aug = vim.api.nvim_create_augroup('custom-log-popup', { clear = true })
  vim.api.nvim_create_autocmd('CursorMoved', { group = aug, buffer = left_buf, callback = preview })

  local function diff(whole)
    local c = commits[vim.api.nvim_win_get_cursor(left_win)[1]]
    if not c then
      return
    end
    close_log()
    local files = changed_files(git_dir, c.sha)
    if #files == 0 then
      return vim.notify('Commit changes no files', vim.log.levels.WARN)
    end
    open_diff(git_dir, c.sha, files, whole)
  end

  local function map(buf, key, fn, desc)
    vim.keymap.set('n', key, fn, { buffer = buf, nowait = true, desc = desc })
  end

  local function focus(win)
    return function()
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_set_current_win(win)
      end
    end
  end

  for _, buf in ipairs { left_buf, right_buf } do
    map(buf, 'q', close_log, 'Log popup: close')
    map(buf, '<Esc>', close_log, 'Log popup: close')
    map(buf, '<Tab>', function()
      local other = vim.api.nvim_get_current_win() == left_win and right_win or left_win
      focus(other)()
    end, 'Log popup: other pane')
    map(buf, '<CR>', function()
      diff(false)
    end, 'Log popup: commit diff (changed lines)')
    map(buf, 'c', function()
      diff(false)
    end, 'Log popup: commit diff (changed lines)')
    map(buf, 'C', function()
      diff(true)
    end, 'Log popup: commit diff (whole file)')
  end
  map(left_buf, 'l', focus(right_win), 'Log popup: focus changes')
  map(right_buf, 'h', focus(left_win), 'Log popup: focus commits')
end

local function log_line_popup()
  if log_popup then
    return close_log()
  end
  local first, last = vim.fn.line '.', vim.fn.line '.'
  if vim.fn.mode():find '[vV\22]' then
    first, last = vim.fn.line 'v', vim.fn.line '.'
    if first > last then
      first, last = last, first
    end
    vim.cmd 'normal! \27'
  end
  local dir, name, git_dir = current_git()
  history_popup(
    { 'log', '--no-color', '--date=short', '-L', ('%d,%d:%s'):format(first, last, name) },
    ('log -L %d,%d:%s'):format(first, last, name),
    dir,
    git_dir
  )
end

local function file_log_popup()
  if log_popup then
    return close_log()
  end
  local dir, name, git_dir = current_git()
  history_popup({ 'log', '--no-color', '--date=short', '-p', '--follow', '--', name }, 'log ' .. name, dir, git_dir)
end

vim.keymap.set({ 'n', 'x' }, '<leader>gL', log_line_popup, { desc = 'Git log -L popup (line history)' })
vim.keymap.set('n', '<leader>gl', file_log_popup, { desc = 'Git log popup (file history)' })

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
    -- Fold each commit's diff under its `commit <sha>` header: za/zc/zo, zM/zR.
    vim.schedule(function()
      local win = vim.fn.bufwinid(event.buf)
      if win ~= -1 then
        vim.wo[win].foldmethod = 'expr'
        vim.wo[win].foldexpr = "getline(v:lnum) =~ '^commit ' ? 1 : (v:lnum == 1 ? 0 : 2)"
        vim.wo[win].foldenable = true
      end
    end)
  end, })
