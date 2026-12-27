if vim.fn.has("nvim-0.7") == 0 then
  vim.cmd("set number expandtab shiftwidth=2 tabstop=2")
  return
end

require("options")
if not vim.pack or not vim.pack.add then return end

-- 插件版本记录在 nvim-pack-lock.json。取消下载时仍可用内置编辑功能。
local ok, err = pcall(vim.pack.add, {
  "https://github.com/ibhagwan/fzf-lua",
  "https://github.com/nvim-lua/plenary.nvim",
  "https://github.com/MunifTanjim/nui.nvim",
  "https://github.com/nvim-neo-tree/neo-tree.nvim",
  "https://github.com/folke/tokyonight.nvim",
  "https://github.com/nvim-lualine/lualine.nvim",
  "https://github.com/nvim-treesitter/nvim-treesitter",
  "https://github.com/lewis6991/gitsigns.nvim",
  "https://github.com/windwp/nvim-autopairs",
  "https://github.com/folke/ts-comments.nvim",
  "https://github.com/lukas-reineke/indent-blankline.nvim",
  "https://github.com/folke/which-key.nvim",
  "https://github.com/neovim/nvim-lspconfig",
  { src = "https://github.com/saghen/blink.cmp", version = "v1" },
  "https://github.com/rafamadriz/friendly-snippets",
})
if not ok then
  vim.notify("插件加载失败，保留基础配置：" .. tostring(err), vim.log.levels.WARN)
  return
end

for _, name in ipairs({
  "tokyonight", "treesitter", "lualine", "neo-tree", "gitsigns", "autopairs",
  "ts-comments", "indent-blankline", "which-key", "blink", "lsp",
}) do
  local loaded, reason = pcall(require, "configs." .. name)
  if not loaded then
    vim.notify(name .. ": " .. tostring(reason), vim.log.levels.WARN)
  end
end

local function find(key, picker, description)
  vim.keymap.set("n", "<leader>" .. key, "<cmd>FzfLua " .. picker .. "<cr>", { desc = description })
end

find("ff", "files", "Find files")
find("fg", "live_grep", "Live grep")
find("fb", "buffers", "Buffers")
find("fh", "help_tags", "Help tags")
find("gs", "git_status", "Git status")
find("gc", "git_commits", "Git commits")
find("gB", "git_branches", "Git branches")
find("gf", "git_files", "Git files")
vim.keymap.set("n", "<leader>e", "<cmd>Neotree toggle<cr>", { desc = "File explorer" })
