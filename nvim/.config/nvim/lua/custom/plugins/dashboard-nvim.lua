if vim.g.vscode then
  return
end

local function custom_header()
  return {
    '',
    ' ███╗   ██╗███████╗ ██████╗ ██╗   ██╗██╗███╗   ███╗ ',
    ' ████╗  ██║██╔════╝██╔═══██╗██║   ██║██║████╗ ████║ ',
    ' ██╔██╗ ██║█████╗  ██║   ██║██║   ██║██║██╔████╔██║ ',
    ' ██║╚██╗██║██╔══╝  ██║   ██║╚██╗ ██╔╝██║██║╚██╔╝██║ ',
    ' ██║ ╚████║███████╗╚██████╔╝ ╚████╔╝ ██║██║ ╚═╝ ██║ ',
    ' ╚═╝  ╚═══╝╚══════╝ ╚═════╝   ╚═══╝  ╚═╝╚═╝     ╚═╝ ',
    '',
  }
end

vim.pack.add {
  'https://github.com/nvim-tree/nvim-web-devicons',
  'https://github.com/nvimdev/dashboard-nvim',
}
require('dashboard').setup {
  config = {
    header = custom_header(),
    shortcut = {},
    packages = { enable = true }, -- show how many plugins neovim loaded
    project = { enable = true, limit = 8, action = 'Telescope find_files cwd=' },
    footer = {}, -- footer
  },
}
