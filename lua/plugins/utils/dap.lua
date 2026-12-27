--- Auto-discover `arm-zephyr-eabi-gdb-py` (supports native GDB `--interpreter=dap`).
---@return string
local function find_zephyr_gdb()
  if vim.fn.executable("arm-zephyr-eabi-gdb-py") == 1 then
    return "arm-zephyr-eabi-gdb-py"
  end

  local home = vim.env.HOME or ""
  local patterns = {
    home .. "/.zephyr_ide/toolchains/*/gnu/arm-zephyr-eabi/bin/arm-zephyr-eabi-gdb-py",
    home .. "/zephyr-sdk-*/arm-zephyr-eabi/bin/arm-zephyr-eabi-gdb-py",
    "/opt/zephyr-sdk-*/arm-zephyr-eabi/bin/arm-zephyr-eabi-gdb-py",
  }
  for _, pat in ipairs(patterns) do
    local matches = vim.fn.glob(pat, false, true)
    if #matches > 0 then
      table.sort(matches)
      return matches[#matches]
    end
  end

  if vim.fn.executable("gdb-multiarch") == 1 then
    return "gdb-multiarch"
  end
  return "gdb"
end

--- Auto-detect Zephyr `zephyr.elf` via `.clangd` CompilationDatabase or standard build paths.
---@return string
local function default_zephyr_elf()
  local cwd = vim.fn.getcwd()
  local clangd_cfg = vim.fs.joinpath(cwd, ".clangd")
  if vim.fn.filereadable(clangd_cfg) == 1 then
    local f = io.open(clangd_cfg, "r")
    if f then
      local raw = f:read("*a")
      f:close()
      local compdb = raw:match("CompilationDatabase:%s*([^\r\n]+)")
      if compdb then
        compdb = vim.trim(compdb):gsub("^['\"]", ""):gsub("['\"]$", "")
        local dir = compdb:sub(1, 1) == "/" and compdb or vim.fs.joinpath(cwd, compdb)
        local elf = vim.fs.joinpath(dir, "zephyr", "zephyr.elf")
        if vim.fn.filereadable(elf) == 1 then
          return vim.fs.normalize(elf)
        end
      end
    end
  end

  local fallback = vim.fs.joinpath(cwd, "build", "zephyr", "zephyr.elf")
  if vim.fn.filereadable(fallback) == 1 then
    return fallback
  end
  return cwd .. "/"
end

return {
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      {
        "rcarriga/nvim-dap-ui",
        dependencies = { "nvim-neotest/nvim-nio" },
        opts = {},
        config = function(_, opts)
          local dap = require("dap")
          local dapui = require("dapui")
          dapui.setup(opts)
          dap.listeners.after.event_initialized["dapui_config"] = function()
            dapui.open()
          end
          dap.listeners.before.event_terminated["dapui_config"] = function()
            dapui.close()
          end
          dap.listeners.before.event_exited["dapui_config"] = function()
            dapui.close()
          end
        end,
      },
    },
    keys = {
      { "<leader>db", function() require("dap").toggle_breakpoint() end, desc = "DAP Toggle Breakpoint" },
      { "<leader>dB", function() require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: ")) end, desc = "DAP Conditional Breakpoint" },
      { "<leader>dc", function() require("dap").continue() end, desc = "DAP Continue / Start" },
      { "<leader>di", function() require("dap").step_into() end, desc = "DAP Step Into" },
      { "<leader>do", function() require("dap").step_over() end, desc = "DAP Step Over" },
      { "<leader>dO", function() require("dap").step_out() end, desc = "DAP Step Out" },
      { "<leader>dr", function() require("dap").repl.toggle() end, desc = "DAP Toggle REPL" },
      { "<leader>dl", function() require("dap").run_last() end, desc = "DAP Run Last" },
      { "<leader>dt", function() require("dap").terminate() end, desc = "DAP Terminate" },
      { "<leader>du", function() require("dapui").toggle() end, desc = "DAP Toggle UI" },
      { "<leader>de", function() require("dapui").eval() end, mode = { "n", "v" }, desc = "DAP Eval Expression" },
      { "<F5>", function() require("dap").continue() end, desc = "DAP Continue / Start" },
      { "<F10>", function() require("dap").step_over() end, desc = "DAP Step Over" },
      { "<F11>", function() require("dap").step_into() end, desc = "DAP Step Into" },
      { "<S-F11>", function() require("dap").step_out() end, desc = "DAP Step Out" },
    },
    config = function()
      local dap = require("dap")

      vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticError" })
      vim.fn.sign_define("DapBreakpointCondition", { text = "◆", texthl = "DiagnosticWarn" })
      vim.fn.sign_define("DapStopped", { text = "▶", texthl = "DiagnosticInfo", linehl = "Visual" })

      -- Local host C/C++/Rust debugger (installed via Mason)
      dap.adapters.codelldb = {
        type = "server",
        port = "${port}",
        executable = {
          command = "codelldb",
          args = { "--port", "${port}" },
        },
      }

      -- Embedded ARM/Zephyr debugger via native GNU GDB DAP (`--interpreter=dap`)
      dap.adapters.zephyr_gdb = {
        type = "executable",
        command = find_zephyr_gdb(),
        args = { "-q", "--interpreter=dap" },
      }

      local c_cpp_configs = {
        {
          name = "Zephyr / STM32: Attach OpenOCD (localhost:3333)",
          type = "zephyr_gdb",
          request = "attach",
          target = "localhost:3333",
          program = function()
            return vim.fn.input("Path to ELF: ", default_zephyr_elf(), "file")
          end,
          cwd = "${workspaceFolder}",
        },
        {
          name = "Zephyr / STM32: Attach Custom GDB Server (J-Link/PyOCD)",
          type = "zephyr_gdb",
          request = "attach",
          target = function()
            return vim.fn.input("GDB Server (host:port): ", "localhost:2331")
          end,
          program = function()
            return vim.fn.input("Path to ELF: ", default_zephyr_elf(), "file")
          end,
          cwd = "${workspaceFolder}",
        },
        {
          name = "Host C/C++: Launch (codelldb)",
          type = "codelldb",
          request = "launch",
          program = function()
            return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/", "file")
          end,
          cwd = "${workspaceFolder}",
          stopOnEntry = false,
        },
        {
          name = "Host C/C++: Attach to process (codelldb)",
          type = "codelldb",
          request = "attach",
          pid = require("dap.utils").pick_process,
          cwd = "${workspaceFolder}",
        },
      }

      dap.configurations.c = c_cpp_configs
      dap.configurations.cpp = c_cpp_configs
    end,
  },
}
