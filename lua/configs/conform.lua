local options = {
  formatters_by_ft = {
    bash = { "shfmt" },
    c = { "clang-format" },
    cmake = { "cmake_format" },
    cpp = { "clang-format" },
    css = { "prettier" },
    html = { "prettier" },
    javascript = { "prettier", "eslint_d" },
    javascriptreact = { "prettier", "eslint_d" },
    json = { "jsonlint" },
    lua = { "stylua" },
    markdown = { "mdformat" },
    mysql = { "sqlfluff" },
    python = { "ruff_format" },
    scss = { "prettier" },
    sh = { "shfmt" },
    typescript = { "prettier", "eslint_d" },
    typescriptreact = { "prettier", "eslint_d" },
  },

  format_on_save = {
    timeout_ms = 1000,
    lsp_format = "fallback",
  },
  formatters = {
    prettier = {
      prepend_args = { "--tab-width", "4", "--use-tabs", "false" },
    },
  },
}

return options
