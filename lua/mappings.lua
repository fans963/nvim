require "nvchad.mappings"

-- add yours here

local map = vim.keymap.set

map("n", ";", ":", { desc = "CMD enter command mode" })
map("i", "jk", "<ESC>")

-- Override NvChad default NvimTree/Telescope bindings with Snacks
map("n", "<leader>e", function()
  Snacks.explorer()
end, { desc = "Toggle File Explorer (Snacks)" })
map("n", "<C-n>", function()
  Snacks.explorer()
end, { desc = "Toggle File Explorer (Snacks)" })
map("n", "<leader>fb", function()
  Snacks.picker.buffers()
end, { desc = "Find Buffers (Snacks)" })

-- Neovide zoom & clipboard paste
if vim.g.neovide then
  local function change_scale(delta)
    vim.g.neovide_scale_factor = math.max(0.5, (vim.g.neovide_scale_factor or 1.0) + delta)
  end
  map({ "n", "i", "v" }, "<C-=>", function()
    change_scale(0.1)
  end, { desc = "Neovide Zoom In" })
  map({ "n", "i", "v" }, "<C-->", function()
    change_scale(-0.1)
  end, { desc = "Neovide Zoom Out" })
  map({ "n", "i", "v" }, "<C-0>", function()
    vim.g.neovide_scale_factor = 1.0
  end, { desc = "Neovide Reset Zoom" })
  map("i", "<C-S-v>", "<C-r>+", { desc = "Paste from System Clipboard" })
  map("c", "<C-S-v>", "<C-r>+", { desc = "Paste from System Clipboard" })
end

-- map({ "n", "i", "v" }, "<C-s>", "<cmd> w <cr>")
