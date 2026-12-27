-- 仅启动已经安装的语言服务器。切换机器时不自动下载额外工具链。
for server, executable in pairs({
  clangd = "clangd",
  pyright = "pyright-langserver",
  gopls = "gopls",
}) do
  if vim.fn.executable(executable) == 1 then vim.lsp.enable(server) end
end

vim.diagnostic.config({
  severity_sort = true,
  virtual_text = true,
  float = { border = "rounded", source = "if_many" },
})
vim.keymap.set("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Line diagnostics" })
vim.keymap.set("n", "<leader>cl", vim.diagnostic.setloclist, { desc = "Diagnostic list" })
