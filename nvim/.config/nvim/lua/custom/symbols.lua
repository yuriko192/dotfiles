local languages = {
  { markers = { 'go.work', 'go.mod' }, globs = { '*.go' } },
  { markers = { 'Cargo.toml' }, globs = { '*.rs' } },
  { markers = { 'tsconfig.json', 'jsconfig.json', 'package.json' }, globs = { '*.{ts,tsx,js,jsx}' } },
  { markers = { 'pyproject.toml', 'setup.py', 'requirements.txt', 'pyrightconfig.json' }, globs = { '*.py' } },
  { markers = { 'settings.gradle', 'settings.gradle.kts', 'build.gradle', 'build.gradle.kts', 'pom.xml' }, globs = { '*.java' } },
  { markers = { 'settings.gradle', 'settings.gradle.kts', 'build.gradle', 'build.gradle.kts', 'pom.xml' }, globs = { '*.kt' } },
  { markers = { 'build.zig' }, globs = { '*.zig' } },
  { markers = { 'ols.json' }, globs = { '*.odin' } },
  { markers = { '.luarc.json', '.stylua.toml', 'stylua.toml' }, globs = { '*.lua' } },
  { markers = { 'compile_commands.json', 'CMakeLists.txt', '.clangd' }, globs = { '*.{c,cc,cpp}' } },
}

local function load_hidden(path)
  -- pcall: an existing swap file must not abort startup
  pcall(vim.fn.bufload, vim.fn.bufadd(path))
end

-- Language servers only start once a matching buffer exists, so load one hidden per project language.
local function start_servers()
  local cwd = vim.fn.getcwd()
  for _, language in ipairs(languages) do
    local root = vim.fs.root(cwd, language.markers)
    -- A stray marker in $HOME would otherwise make rg walk the whole home directory
    if root and root ~= vim.env.HOME then
      local cmd = { 'rg', '--files', '--no-require-git', '--glob', language.globs[1], '--glob', '!{node_modules,vendor,target}' }
      vim.system(cmd, { cwd = root, text = true }, function(result)
        local file = (result.stdout or ''):match '[^\n]+'
        if file then vim.schedule(function() load_hidden(vim.fs.joinpath(root, file)) end) end
      end)
    end
  end
end

local function symbol_buffer()
  local method = 'workspace/symbol'
  local current = vim.api.nvim_get_current_buf()
  if #vim.lsp.get_clients { bufnr = current, method = method } > 0 then return current end
  for _, client in ipairs(vim.lsp.get_clients { method = method }) do
    local bufnr = next(client.attached_buffers)
    if bufnr then return bufnr end
  end
end

vim.api.nvim_create_autocmd('VimEnter', { callback = start_servers })

vim.keymap.set('n', '<leader>sG', function()
  local bufnr = symbol_buffer()
  if not bufnr then
    vim.notify('No language server ready for symbol search (still starting, or unsupported project)', vim.log.levels.WARN)
    return
  end
  require('telescope.builtin').lsp_dynamic_workspace_symbols {
    bufnr = bufnr,
    prompt_title = 'Find Symbols',
    file_ignore_patterns = { '_test%.go$', '_mock%.go$' },
    -- Capitals and separators make servers skip other naming styles (rust-analyzer: page_router for pageR)
    on_input_filter_cb = function(prompt) return { prompt = (prompt:lower():gsub('[_-]', '')) } end,
  }
end, { desc = 'Find Symbols' })
