require("vim._core.ui2").enable()
require "config.options"
require "config.plugins"
require("config.keymaps").setup()
require "config.core"

vim.o.expandtab = true -- 按 Tab 插入空格
vim.o.shiftwidth = 2 -- 一级缩进 2 格
vim.o.softtabstop = -1 -- Tab 和退格跟随 shiftwidth
