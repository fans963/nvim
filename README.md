# Neovim Config

基于 [NvChad v2.5](https://github.com/NvChad/NvChad) 与 [lazy.nvim](https://github.com/folke/lazy.nvim) 构建的个人 Neovim 配置，结合 [snacks.nvim](https://github.com/folke/snacks.nvim) 现代工作流与 [blink.cmp](https://github.com/Saghen/blink.cmp) 补全引擎，面向 C/C++、嵌入式 / Zephyr RTOS、Python、Rust 及日常开发场景优化。

## 主要特性

- **基础框架与主题**：NvChad v2.5 + `base46` 透明背景主题，优先加载动态生成的 `matugen` 主题（无则自动回退至 `catppuccin`），支持 `SIGUSR1` 信号热重载配色。
- **现代 UI 与导航**：
  - `snacks.nvim`：文件树（替代 `nvim-tree`）、模糊搜索 Picker、启动面板、缩进线（替代 `indent-blankline`）、平滑滚动、通知、内置终端、Lazygit、Zen 模式、Scratch Buffer 等。
  - `noice.nvim`：现代化命令行面板与消息提示。
  - `flash.nvim`：快速跳转与 Treesitter 节点选择。
  - `which-key.nvim`（`helix` 预设）、`trouble.nvim`、`todo-comments.nvim`、`persistence.nvim`（会话管理）。
- **补全与语法高亮**：
  - `blink.cmp`：基于 Rust 模糊匹配的高性能自动补全（通过 `nvchad.blink.lazyspec` 接入）。
  - `nvim-treesitter`（`main` 分支）：预配置 C/C++、CMake、Devicetree、Kconfig、Python、Rust、Lua、TypeScript/TSX、Hyprlang、Markdown 等 21 种语言解析器与自动缩进。
- **LSP 与嵌入式 Zephyr 支持**：
  - 使用 Neovim 原生 `vim.lsp.config` / `vim.lsp.enable` 管理 LSP。
  - `clangd` 自动向上查找 `.vscode/settings.json` 中的 `clangd.arguments`（支持 JSONC 与 `${workspaceFolder}` / `${userHome}` 展开），并与默认参数合并。
  - 内置 `devicetree_ls` 集成（`lua/configs/devicetree.lua`）：自动解析 Zephyr `build_info.yml` 与 `.clangd` 的 `CompilationDatabase`，为 `.dts`/`.dtsi`/`.overlay` 及 Zephyr C/C++ 代码中的 `DT_*` 宏提供补全、悬停与跳转。
- **保存自动格式化**：`conform.nvim`（`format_on_save`，LSP 回退），覆盖 `clang-format`、`cmake_format`、`ruff_format`、`stylua`、`shfmt`、`prettier`/`eslint_d`、`mdformat`、`sqlfluff` 等。
- **调试支持（DAP）**：`nvim-dap` + `nvim-dap-ui`，内置本机 C/C++/Rust（`codelldb`）与嵌入式 ARM / Zephyr / STM32（自动探测 `arm-zephyr-eabi-gdb-py --interpreter=dap` 及 `zephyr.elf`，支持 OpenOCD / J-Link / PyOCD）。
- **GUI 与终端联动**：内置 Neovide 动画、缩放与粘贴快捷键配置；保存 `~/.config/kitty/kitty.conf` 时自动发送 `SIGUSR1` 重载 Kitty。

## 环境依赖

- **Neovim** >= 0.11（配置使用原生 `vim.lsp.config` / `vim.lsp.enable`）
- **Git**、**Nerd Font** 字体
- 推荐 CLI 工具：`ripgrep`、`fd`、`lazygit`、`tree-sitter-cli`、C 编译器（用于编译 Treesitter 解析器）
- 可选（嵌入式 / 调试）：`devicetree-language-server`、`arm-zephyr-eabi-gdb-py`（Zephyr SDK）或 `gdb-multiarch`、`codelldb`

## 安装使用

```bash
# 1. 备份现有配置（如有）
mv ~/.config/nvim ~/.config/nvim.bak

# 2. 克隆本仓库
git clone <your-repo-url> ~/.config/nvim

# 3. 启动 Neovim，lazy.nvim 会自动拉取并安装插件
nvim
```

首次进入 Neovim 后可执行：

- `:Lazy restore` 或 `:Lazy sync` — 按 `lazy-lock.json` 同步插件版本
- `:Mason` — 按需安装 LSP / Formatter / DAP 工具
- `:TSUpdate` — 更新 Treesitter 语法解析器

### 已启用的 LSP 服务

在 `lua/configs/lspconfig.lua` 中启用（除 NvChad 默认的 `lua_ls` 外）：

`clangd`、`neocmake`、`pyright`、`ruff`、`rust_analyzer`、`yamlls`、`marksman`、`dockerls`、`docker_compose_language_service`、`tinymist`、`devicetree_ls`

## 目录结构

```text
.
├── init.lua                        # 入口：引导 lazy.nvim、加载 NvChad/base46 与 SIGUSR1 主题重载
├── lazy-lock.json                  # 插件版本锁文件
├── .stylua.toml                    # StyLua 格式化配置
├── .gitignore
└── lua/
    ├── chadrc.lua                  # NvChad UI 与 base46 主题配置（matugen / catppuccin）
    ├── options.lua                 # 编辑器选项与 Neovide GUI 配置
    ├── mappings.lua                # 通用快捷键与 Neovide 快捷键
    ├── autocmds.lua                # Treesitter 自动缩进与 Kitty 配置重载
    ├── configs/
    │   ├── lazy.lua                # lazy.nvim 性能与 UI 选项
    │   ├── lspconfig.lua           # LSP 配置、clangd .vscode 参数合并与 LSP 快捷键
    │   ├── devicetree.lua          # Zephyr Devicetree LSP 自动探测与配置
    │   └── conform.lua             # conform.nvim 格式化器配置
    └── plugins/
        ├── init.lua                # 核心插件入口（conform、lspconfig、blink.cmp、treesitter 等）
        ├── editor/
        │   └── flash.lua           # flash.nvim 快速跳转
        ├── ui/
        │   ├── snacks.lua          # snacks.nvim 完整工作流与快捷键
        │   ├── noice.lua           # noice.nvim 命令行与消息界面
        │   ├── which-key.lua       # which-key.nvim
        │   ├── todo-comments.lua   # TODO 高亮与跳转
        │   └── trouble.lua         # 诊断/符号/引用面板
        └── utils/
            ├── dap.lua             # nvim-dap & nvim-dap-ui（codelldb / Zephyr GDB）
            └── persistence.lua     # 会话保存与恢复
```

## 常用快捷键

`<leader>` 键为空格（`Space`）。

### 基础与文件导航

| 快捷键 | 功能 |
| :--- | :--- |
| `;` | 进入命令模式（`:`） |
| `jk`（插入模式） | 退出插入模式（`<Esc>`） |
| `<leader>e` / `<C-n>` | 开关文件树（Snacks Explorer） |
| `<leader>F` | 查找文件（Snacks Picker） |
| `<leader>fg` | 全局搜索（Live Grep） |
| `<leader>fb` | 切换已打开 Buffer |
| `<leader>fr` | 最近打开的文件 |
| `<leader>bd` | 关闭当前 Buffer |
| `<leader>cR` | 重命名当前文件 |
| `<C-/>` | 开关内置终端 |
| `s` / `S` | Flash 跳转 / Treesitter 选择 |

### LSP 与诊断

| 快捷键 | 功能 |
| :--- | :--- |
| `gd` / `gD` | 跳转定义 / 声明（Snacks Picker） |
| `grr` / `gri` / `grt` | 查找引用 / 实现 / 类型定义 |
| `<leader>fs` / `<leader>fS` | 文档符号 / 工作区符号 |
| `<leader>ch` | C/C++ 头文件与源文件切换（`clangd`） |
| `]]` / `[[` | 跳到下一个 / 上一个符号引用 |
| `<leader>xx` / `<leader>xX` | 诊断列表 / 当前 Buffer 诊断（Trouble） |
| `<leader>cs` / `<leader>cl` | 符号大纲 / LSP 定义引用面板（Trouble） |
| `<leader>ft` / `]t` / `[t` | 搜索 / 跳转 TODO 注释 |

### 调试（DAP）

| 快捷键 | 功能 |
| :--- | :--- |
| `<F5>` / `<leader>dc` | 启动 / 继续调试 |
| `<F10>` / `<leader>do` | 单步跳过（Step Over） |
| `<F11>` / `<leader>di` | 单步进入（Step Into） |
| `<S-F11>` / `<leader>dO` | 单步跳出（Step Out） |
| `<leader>db` / `<leader>dB` | 切换断点 / 条件断点 |
| `<leader>du` / `<leader>de` | 开关 DAP UI / 计算表达式 |
| `<leader>dr` / `<leader>dl` / `<leader>dt` | REPL / 运行上次配置 / 终止调试 |

### Git、会话与视图

| 快捷键 | 功能 |
| :--- | :--- |
| `<leader>gg` / `<leader>gl` / `<leader>gf` | Lazygit / 仓库日志 / 当前文件历史 |
| `<leader>gb` / `<leader>gB` | Git Blame 当前行 / 浏览器打开远程链接 |
| `<leader>qs` / `<leader>ql` / `<leader>qS` | 恢复当前目录会话 / 上次会话 / 选择会话 |
| `<leader>z` / `<leader>Z` | Zen 模式 / 窗口缩放 |
| `<leader>n` / `<leader>un` | 通知历史 / 清除通知 |
| `<leader>u*` | 开关各类编辑选项（诊断、行号、换行、Inlay Hints 等） |

### Neovide 专属

| 快捷键 | 功能 |
| :--- | :--- |
| `<C-=>` / `<C-->` / `<C-0>` | 放大 / 缩小 / 重置字体缩放 |
| `<C-S-v>`（插入/命令模式） | 从系统剪贴板粘贴 |

## 主题说明

- `lua/chadrc.lua` 默认检查 `~/.local/share/nvim/lazy/base46/lua/base46/themes/matugen.lua`；若使用 `matugen` 生成了动态主题则自动启用，否则自动回退到 `catppuccin`，无需额外配置即可在其他机器上开箱即用。
- 如使用 DankMaterialShell（DMS），建议在 DMS 设置中关闭 `matugenTemplateNeovim`（或保留 `.gitignore` 中的忽略项），避免其自动生成未使用的 `colors/dms.lua` 与 `lua/lualine/themes/dms.lua`。
