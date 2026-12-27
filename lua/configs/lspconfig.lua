require("nvchad.configs.lspconfig").defaults()

local default_clangd_args = {
  "--background-index",
  "--clang-tidy",
  "--header-insertion=iwyu",
  "--completion-style=detailed",
}

--- Merge CLI flags so `--flag=value` overrides an existing `--flag=...` entry.
---@param base string[]
---@param extra string[]?
---@return string[]
local function merge_args(base, extra)
  local result = vim.deepcopy(base)
  if type(extra) ~= "table" then
    return result
  end

  local function flag_key(arg)
    return arg:match("^(%-%-[^=]+)=") or arg
  end

  local index_by_key = {}
  for i, arg in ipairs(result) do
    index_by_key[flag_key(arg)] = i
  end

  for _, arg in ipairs(extra) do
    local key = flag_key(arg)
    if index_by_key[key] then
      result[index_by_key[key]] = arg
    else
      table.insert(result, arg)
      index_by_key[key] = #result
    end
  end

  return result
end

--- Strip JSONC comments (`//`, `/* */`) and trailing commas outside string literals.
---@param text string
---@return string
local function strip_jsonc(text)
  local out = {}
  local i, len = 1, #text
  local in_string = false

  while i <= len do
    local c = text:sub(i, i)
    if in_string then
      out[#out + 1] = c
      if c == "\\" and i < len then
        i = i + 1
        out[#out + 1] = text:sub(i, i)
      elseif c == '"' then
        in_string = false
      end
      i = i + 1
    else
      local next2 = text:sub(i, i + 1)
      if c == '"' then
        in_string = true
        out[#out + 1] = c
        i = i + 1
      elseif next2 == "//" then
        local nl = text:find("\n", i + 2, true)
        if nl then
          out[#out + 1] = "\n"
          i = nl + 1
        else
          break
        end
      elseif next2 == "/*" then
        local close = text:find("*/", i + 2, true)
        if close then
          i = close + 2
        else
          break
        end
      else
        out[#out + 1] = c
        i = i + 1
      end
    end
  end

  local no_comments = table.concat(out)
  local clean = {}
  i, len, in_string = 1, #no_comments, false
  while i <= len do
    local c = no_comments:sub(i, i)
    if in_string then
      clean[#clean + 1] = c
      if c == "\\" and i < len then
        i = i + 1
        clean[#clean + 1] = no_comments:sub(i, i)
      elseif c == '"' then
        in_string = false
      end
      i = i + 1
    else
      if c == '"' then
        in_string = true
        clean[#clean + 1] = c
        i = i + 1
      elseif c == "," then
        if not no_comments:match("^%s*([}%]])", i + 1) then
          clean[#clean + 1] = c
        end
        i = i + 1
      else
        clean[#clean + 1] = c
        i = i + 1
      end
    end
  end

  return table.concat(clean)
end

---@param arg string
---@param workspace_dir string
---@return string
local function expand_vscode_vars(arg, workspace_dir)
  arg = arg:gsub("${workspaceFolder}", function()
    return workspace_dir
  end)
  if vim.env.HOME then
    arg = arg:gsub("${userHome}", function()
      return vim.env.HOME
    end)
  end
  return arg
end

--- Search upward from `root_dir` for `.vscode/settings.json` and read `clangd.arguments`.
---@param root_dir string?
---@return string[]?
local function get_vscode_clangd_args(root_dir)
  if not root_dir or root_dir == "" then
    return nil
  end

  local dir = vim.fs.normalize(root_dir)
  while dir and dir ~= "" do
    local settings_path = vim.fs.joinpath(dir, ".vscode", "settings.json")
    if vim.fn.filereadable(settings_path) == 1 then
      local f = io.open(settings_path, "r")
      if f then
        local raw = f:read("*a")
        f:close()
        local ok, data = pcall(vim.json.decode, strip_jsonc(raw))
        if ok and type(data) == "table" and type(data["clangd.arguments"]) == "table" then
          local args = {}
          for _, arg in ipairs(data["clangd.arguments"]) do
            if type(arg) == "string" then
              table.insert(args, expand_vscode_vars(arg, dir))
            end
          end
          return args
        end
      end
    end

    local parent = vim.fs.dirname(dir)
    if not parent or parent == dir then
      break
    end
    dir = parent
  end

  return nil
end

vim.lsp.config("clangd", {
  cmd = function(dispatchers, config)
    local vscode_args = get_vscode_clangd_args(config.root_dir)
    local cmd = vim.list_extend({ "clangd" }, merge_args(default_clangd_args, vscode_args))

    return vim.lsp.rpc.start(cmd, dispatchers, {
      cwd = config.cmd_cwd or config.root_dir,
      env = config.cmd_env,
      detached = config.detached,
    })
  end,
})

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("UserLspKeymaps", { clear = true }),
  callback = function(args)
    local buf = args.buf
    local function map(lhs, rhs, desc)
      vim.keymap.set("n", lhs, rhs, { buffer = buf, desc = desc })
    end

    if rawget(_G, "Snacks") and Snacks.picker then
      map("gd", function() Snacks.picker.lsp_definitions() end, "LSP Goto Definition (Snacks)")
      map("gD", function() Snacks.picker.lsp_declarations() end, "LSP Goto Declaration (Snacks)")
      map("grr", function() Snacks.picker.lsp_references() end, "LSP References (Snacks)")
      map("gri", function() Snacks.picker.lsp_implementations() end, "LSP Implementations (Snacks)")
      map("grt", function() Snacks.picker.lsp_type_definitions() end, "LSP Type Definition (Snacks)")
    end

    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if client and client.name == "clangd" then
      map("<leader>ch", "<cmd>LspClangdSwitchSourceHeader<cr>", "LSP Switch source/header (C/C++)")
    end
  end,
})

-- Global LSP servers installed via Mason (`lua_ls` is already enabled by nvchad defaults).
-- To add more (e.g. "html", "cssls", "ts_ls", "jsonls", "bashls"), install via :MasonInstall and append here.
local servers = {
  "clangd",
  "neocmake",
  "pyright",
  "ruff",
  "rust_analyzer",
  "yamlls",
  "marksman",
  "dockerls",
  "docker_compose_language_service",
  "tinymist",
}

vim.lsp.enable(servers)

require("configs.devicetree").setup()
