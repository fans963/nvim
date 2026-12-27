require "nvchad.options"


local o = vim.o
local set = vim.opt

-- terminal general
o.termguicolors = true
o.guicursor = "i-ci:ver25-blinkwait500-blinkon500-blinkoff500"


-- editing
o.number = true
o.relativenumber = true
o.tabstop = 4
o.shiftwidth = 4
o.softtabstop = 4

set.swapfile = false
set.title = true
set.foldexpr = "v:lua.vim.treesitter.foldexpr()"

-- Neovide GUI settings
if vim.g.neovide then
  vim.g.neovide_scale_factor = 1.0
  vim.g.neovide_scroll_animation_length = 0.15
  vim.g.neovide_cursor_animation_length = 0.08
  vim.g.neovide_cursor_trail_size = 0.4
  vim.g.neovide_hide_mouse_when_typing = true
end
