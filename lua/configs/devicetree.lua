local M = {}

---@param val string
---@return string
local function unquote(val)
  val = vim.trim(val)
  local first, last = val:sub(1, 1), val:sub(-1, -1)
  if (first == "'" and last == "'") or (first == '"' and last == '"') then
    return val:sub(2, -2)
  end
  return val
end

--- Parse Zephyr's `build_info.yml` for board name and devicetree settings.
---@param path string
---@return { board_name?: string, bindings_dirs: string[], files: string[], include_dirs: string[] }?
local function parse_build_info(path)
  local f = io.open(path, "r")
  if not f then
    return nil
  end
  local content = f:read("*a")
  f:close()

  local result = {
    board_name = nil,
    bindings_dirs = {},
    files = {},
    include_dirs = {},
  }

  local section = nil -- "cmake"
  local sub = nil -- "board" | "devicetree"
  local list_key = nil -- "bindings-dirs" | "files" | "include-dirs"

  for line in content:gmatch("[^\r\n]+") do
    if not line:match("^%s*$") and not line:match("^%s*#") then
      local indent = #(line:match("^(%s*)") or "")
      local trimmed = vim.trim(line)

      if indent == 0 then
        section = trimmed:match("^([%w_-]+):$")
        sub = nil
        list_key = nil
      elseif section == "cmake" then
        if indent == 2 then
          sub = trimmed:match("^([%w_-]+):$")
          list_key = nil
        elseif sub == "board" and indent == 4 then
          local name = trimmed:match("^name:%s*(.+)$")
          if name then
            result.board_name = unquote(name)
          end
        elseif sub == "devicetree" then
          local key = trimmed:match("^([%w_-]+):%s*$")
          if key and indent == 4 then
            list_key = key
          elseif list_key and trimmed:match("^%-+%s+") then
            local item = trimmed:match("^%-%s+(.+)$")
            if item then
              item = unquote(item)
              if list_key == "bindings-dirs" then
                table.insert(result.bindings_dirs, item)
              elseif list_key == "files" then
                table.insert(result.files, item)
              elseif list_key == "include-dirs" then
                table.insert(result.include_dirs, item)
              end
            end
          elseif indent <= 4 then
            list_key = nil
          end
        end
      end
    end
  end

  if #result.include_dirs == 0 and #result.files == 0 and #result.bindings_dirs == 0 then
    return nil
  end
  return result
end

--- Locate Zephyr workspace root from a buffer path.
---@param fname string
---@return string
local function find_root(fname)
  local primary = vim.fs.find({ ".west", ".clangd" }, { path = fname, upward = true })[1]
  if primary then
    return vim.fs.dirname(primary)
  end
  local secondary = vim.fs.find({ ".git", "boards" }, { path = fname, upward = true })[1]
  if secondary then
    return vim.fs.dirname(secondary)
  end
  return vim.fs.dirname(fname)
end

--- Locate the active Zephyr build directory and its `build_info.yml`.
---@param root_dir string
---@return string? build_dir, string? build_info_path
local function find_build_info(root_dir)
  -- 1. Prefer CompilationDatabase declared in `<root_dir>/.clangd`
  local clangd_cfg = vim.fs.joinpath(root_dir, ".clangd")
  if vim.fn.filereadable(clangd_cfg) == 1 then
    local f = io.open(clangd_cfg, "r")
    if f then
      local raw = f:read("*a")
      f:close()
      local compdb = raw:match("CompilationDatabase:%s*([^\r\n]+)")
      if compdb then
        compdb = unquote(compdb)
        local dir = compdb:sub(1, 1) == "/" and compdb or vim.fs.joinpath(root_dir, compdb)
        local info = vim.fs.joinpath(dir, "build_info.yml")
        if vim.fn.filereadable(info) == 1 then
          return vim.fs.normalize(dir), vim.fs.normalize(info)
        end
      end
    end
  end

  -- 2. Common Zephyr build locations
  for _, rel in ipairs({ "build/build_info.yml", "build_info.yml" }) do
    local candidate = vim.fs.joinpath(root_dir, rel)
    if vim.fn.filereadable(candidate) == 1 then
      return vim.fs.dirname(candidate), vim.fs.normalize(candidate)
    end
  end

  return nil, nil
end

---@param root_dir string
---@return string[]
local function find_sdk_lock_dirs(root_dir)
  local locks = {}
  for _, rel in ipairs({ "deps/zephyr", "deps/modules", "zephyr", "modules/hal" }) do
    local p = vim.fs.joinpath(root_dir, rel)
    if vim.fn.isdirectory(p) == 1 then
      table.insert(locks, p)
    end
  end
  return locks
end

---@param root_dir string
---@return table
local function build_devicetree_settings(root_dir)
  local lock_dirs = find_sdk_lock_dirs(root_dir)
  local build_dir, build_info_path = find_build_info(root_dir)
  local info = build_info_path and parse_build_info(build_info_path) or nil

  if info then
    local overlays = {}
    for i = 2, #info.files do
      table.insert(overlays, info.files[i])
    end

    local ctx = {
      ctxName = info.board_name or "zephyr",
      cwd = root_dir,
      bindingType = "Zephyr",
      zephyrBindings = info.bindings_dirs,
      includePaths = info.include_dirs,
      dtsFile = info.files[1],
      overlays = overlays,
      lockRenameEdits = lock_dirs,
    }

    if build_dir then
      local compdb = vim.fs.joinpath(build_dir, "compile_commands.json")
      if vim.fn.filereadable(compdb) == 1 then
        ctx.compileCommands = compdb
      end
    end

    local contexts = info.files[1] and { ctx } or {}
    return {
      cwd = root_dir,
      defaultBindingType = "Zephyr",
      defaultIncludePaths = info.include_dirs,
      defaultZephyrBindings = info.bindings_dirs,
      defaultLockRenameEdits = lock_dirs,
      autoChangeContext = true,
      allowAdhocContexts = true,
      preferredContext = info.files[1] and 0 or nil,
      contexts = contexts,
    }
  end

  -- Fallback before the first `west build`: detect `deps/zephyr` or `zephyr`
  local zephyr_dir = nil
  for _, rel in ipairs({ "deps/zephyr", "zephyr" }) do
    local p = vim.fs.joinpath(root_dir, rel)
    if vim.fn.isdirectory(vim.fs.joinpath(p, "dts")) == 1 then
      zephyr_dir = p
      break
    end
  end

  if zephyr_dir then
    local inc = {}
    for _, sub in ipairs({
      "dts",
      "dts/arm",
      "dts/arm64",
      "dts/riscv",
      "dts/x86",
      "dts/xtensa",
      "dts/posix",
      "dts/common",
      "dts/vendor",
      "include",
      "include/zephyr",
    }) do
      local p = vim.fs.joinpath(zephyr_dir, sub)
      if vim.fn.isdirectory(p) == 1 then
        table.insert(inc, p)
      end
    end

    return {
      cwd = root_dir,
      defaultBindingType = "Zephyr",
      defaultIncludePaths = inc,
      defaultZephyrBindings = { vim.fs.joinpath(zephyr_dir, "dts/bindings") },
      defaultLockRenameEdits = lock_dirs,
      autoChangeContext = true,
      allowAdhocContexts = true,
      contexts = {},
    }
  end

  return {
    cwd = root_dir,
    autoChangeContext = true,
    allowAdhocContexts = true,
    contexts = {},
  }
end

function M.setup()
  if vim.fn.executable("devicetree-language-server") ~= 1 then
    return
  end

  vim.lsp.config("devicetree_ls", {
    cmd = { "devicetree-language-server", "--stdio" },
    filetypes = { "dts", "dtsi", "overlay", "c", "cpp" },
    get_language_id = function(_, ftype)
      if ftype == "dts" or ftype == "dtsi" or ftype == "overlay" then
        return "devicetree"
      end
      return ftype
    end,
    root_dir = function(bufnr, on_dir)
      local fname = vim.api.nvim_buf_get_name(bufnr)
      if fname == "" then
        return
      end
      local root = find_root(fname)
      local ft = vim.bo[bufnr].filetype
      -- For C/C++ buffers, only attach inside Zephyr projects with a build_info.yml
      -- to provide DT_* macro hover, completion, and go-to-definition.
      if ft == "c" or ft == "cpp" then
        local _, build_info = find_build_info(root)
        if not build_info then
          return
        end
      end
      on_dir(root)
    end,
    before_init = function(params, config)
      local root = config.root_dir or vim.fn.getcwd()
      local dt_settings = build_devicetree_settings(root)
      config.settings = { devicetree = dt_settings }
      params.initializationOptions = {
        settings = {
          devicetree = dt_settings,
        },
      }
    end,
  })

  vim.lsp.enable("devicetree_ls")
end

return M
