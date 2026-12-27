require("blink.cmp").setup({
  keymap = { preset = "default" },
  sources = { default = { "lsp", "path", "snippets", "buffer" } },
  completion = { documentation = { auto_show = true, auto_show_delay_ms = 200 } },
  fuzzy = { implementation = "lua" },
  signature = { enabled = true },
})
