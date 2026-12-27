-- config/nvim/lua/configs/indent-blankline.lua - 缩进对齐竖线
require("ibl").setup({
  indent = {
    char = "│",
    tab_char = "│",
  },
  scope = {
    enabled = true,
    show_start = true,
    show_end = false,
  },
  exclude = {
    filetypes = {
      "help",
      "neo-tree",
    },
  },
})
