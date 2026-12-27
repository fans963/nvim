return {
  {
    "stevearc/conform.nvim",
    event = "BufWritePre",
    cmd = { "ConformInfo" },
    opts = function()
      return require "configs.conform"
    end,
  },

  -- These are some examples, uncomment them if you want to see them work!
  {
    "neovim/nvim-lspconfig",
    config = function()
      require "configs.lspconfig"
    end,
  },

  -- Disable NvChad plugins superseded by snacks.nvim
  { "lukas-reineke/indent-blankline.nvim", enabled = false },
  { "nvim-tree/nvim-tree.lua", enabled = false },

  -- Use blink.cmp (Rust fuzzy matcher, faster than nvim-cmp)
  { import = "nvchad.blink.lazyspec" },

  { import = "plugins.editor.flash" },
  { import = "plugins.ui.snacks" },
  { import = "plugins.ui.noice" },
  { import = "plugins.ui.which-key" },
  { import = "plugins.ui.todo-comments" },
  { import = "plugins.ui.trouble" },

  { import = "plugins.utils.persistence" },
  { import = "plugins.utils.dap" },



  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate | TSInstallAll",
    opts = {
      ensure_installed = {
        "bash",
        "c",
        "cmake",
        "cpp",
        "css",
        "devicetree",
        "html",
        "hyprlang",
        "javascript",
        "json",
        "kconfig",
        "lua",
        "markdown",
        "markdown_inline",
        "python",
        "toml",
        "tsx",
        "typescript",
        "vim",
        "vimdoc",
        "yaml",
      },
    },
  },

}
