-- config/nvim/lua/configs/tokyonight.lua - 配色主题
require("tokyonight").setup({
  style = "storm",
  transparent = false,
  terminal_colors = true,
})

vim.cmd.colorscheme("tokyonight")
