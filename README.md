# VSCode 风格 Neovim 配置（C/C++ 主力开发）

面向从 VSCode 迁移到 Neovim 的 C/C++ 开发者：快捷键尽量与 VSCode 对齐，开箱即用的 clangd 智能提示、clang-format 保存即格式化、语法树高亮、侧边文件树、全局搜索、集成终端与调试。

本机验证环境：macOS（Darwin 22.6，x86_64）+ Neovim v0.12.7 + Apple clangd 15 + clang-format 17。

## 一、目录结构

```
~/.config/nvim
├── init.lua                     入口，按 options → keymaps → autocmds → lazy 顺序加载
├── lua/
│   ├── config/
│   │   ├── options.lua          编辑器基础选项
│   │   ├── keymaps.lua          全局快捷键（对齐 VSCode）
│   │   ├── autocmds.lua         自动命令（按文件类型、保存、大文件等）
│   │   └── lazy.lua             lazy.nvim 引导与全局配置
│   └── plugins/
│       ├── colorscheme.lua      TokyoNight 主题 + C/C++ 专项高亮
│       ├── ui.lua               状态栏 / 标签页 / which-key / LSP 进度 / 通知
│       ├── tree.lua             neo-tree 侧边文件树
│       ├── finder.lua           telescope 模糊查找
│       ├── treesitter.lua       语法树高亮、缩进、折叠
│       ├── lsp.lua              clangd 配置、诊断样式、LSP 键位
│       ├── completion.lua       nvim-cmp 补全
│       ├── format.lua           conform + clang-format
│       ├── git.lua              gitsigns 与 Git 快捷入口
│       ├── term.lua             toggleterm 终端 + 一键编译运行
│       ├── dap.lua              nvim-dap + codelldb 调试
│       └── editor.lua           自动配对括号
├── templates/clang-format.yaml  推荐的项目级 .clang-format 模板
└── README.md
```

## 二、安装与首次启动

依赖（本机均已具备：`clangd`、`clang-format`、`rg`、`fd`、`git`、`nvim 0.12.7`）：

```bash
brew install neovim clangd clang-format ripgrep fd   # 缺失时补装
```

首次启动：

```bash
nvim          # 自动克隆 lazy.nvim 并安装全部插件
:TSInstallSync c cpp lua vim vimdoc query bash cmake make json yaml markdown markdown_inline
:MasonInstall codelldb clangd clang-format   # 调试适配器 + 可选的新版 clangd
```

装完 `:checkhealth` 检查一遍，`:Lazy` 看插件状态。

## 三、快捷键（VSCode → Neovim）

### 文件与编辑

| 功能 | 快捷键 |
| --- | --- |
| 保存 / 另存为 | `Ctrl+S` / `Ctrl+Shift+S` |
| 撤销 / 重做 | `Ctrl+Z` / `Ctrl+Y`（或 `Ctrl+Shift+Z`） |
| 全选 | `Ctrl+A` |
| 剪切 / 复制选中 | `Ctrl+X` / `Ctrl+C` |
| 切换注释 | `Ctrl+/` |
| 上移 / 下移当前行 | `Alt+K` / `Alt+J`（备用 `Space+k` / `Space+j`） |
| 向上 / 向下复制当前行 | `Alt+Shift+K` / `Alt+Shift+J` |
| 增减缩进（可视模式） | `Tab` / `Shift+Tab` |
| 跳转到行号 | `Ctrl+G` |
| 清除搜索高亮 | `Esc` |

> macOS 终端里 `Alt` 键默认不是 Meta，需要在 iTerm2 中把 Option 设为「Esc+」，否则 `Alt+J/K` 无效——此时用 `Space+j` / `Space+k`。

### 导航与搜索

| 功能 | 快捷键 |
| --- | --- |
| 快速打开文件 | `Ctrl+P` |
| 命令面板 | `Ctrl+Shift+P` |
| 全局搜索（内容） | `Ctrl+Shift+F`（备用 `Space+/`） |
| 本文件符号 | `Ctrl+Shift+O`（备用 `Space+o`） |
| 文件内查找 | `Ctrl+F` |
| 显示/隐藏侧边栏 | `Ctrl+B` |
| 在文件树中定位当前文件 | `Space+E` |
| 窗口切换 | `Ctrl+H/J/K/L` |
| 左右分屏 | `Ctrl+\` |
| 上/下一个标签页 | `Ctrl+Tab` / `Ctrl+Shift+Tab`（备用 `Shift+L` / `Shift+H`） |
| 关闭标签页 | `Ctrl+Shift+W` |
| 诊断跳转 | `F8` / `Shift+F8` |

### 代码智能（LSP）

| 功能 | 快捷键 |
| --- | --- |
| 跳转定义 | `gd` |
| 跳转声明 / 实现 / 类型定义 | `gD` / `gi` / `Shift+F12` |
| 查找引用 | `gr` |
| 悬浮文档 | `K` |
| 显示本行错误详情 | `gl` |
| 重命名符号 | `F2` 或 `Space+rn` |
| 快速修复 / 代码操作 | `Space+ca` |
| 函数参数提示 | `Space+cs` |
| 格式化 | `Space+cf` |
| 开关内联提示（推导类型/参数名） | `Space+ci` |
| 工作区符号搜索 | `Space+cw` |

### 终端与调试

| 功能 | 快捷键 |
| --- | --- |
| 开关终端 | `` Ctrl+` `` |
| 浮动 / 底部 / 右侧终端 | `Space+tt` / `Space+th` / `Space+tv` |
| 一键编译（自动识别 cmake/make/g++） | `Space+tb` |
| 运行可执行文件 | `Space+tr` |
| 继续 / 断点 / 单步跳过 / 单步进入 / 跳出 | `F5` / `F9` / `F10` / `F11` / `Shift+F11` |
| 调试面板 / 结束调试 | `Space+du` / `Space+dq` |

### Git

| 功能 | 快捷键 |
| --- | --- |
| 下一个 / 上一个改动块 | `]c` / `[c` |
| 暂存 / 撤销当前改动块 | `Space+gs` / `Space+gr` |
| 预览改动块 / 行 blame | `Space+gp` / `Space+gb` |
| 与上次提交比较 | `Space+gd` |
| 提交历史 / 分支 / 变更文件 | `Space+gl` / `Space+gB` / `Space+gF` |

按 `Space` 会弹出 which-key 提示，所有 `<Space>` 开头的组合都能现查。

## 四、C/C++ 智能提示为什么能准

clangd 需要编译参数才能正确解析代码，按优先级读取：

1. `compile_commands.json`（CMake 生成）：`cmake -S . -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON`
2. `compile_flags.txt`（纯 Makefile / 单文件工程）：逐行写编译参数，例如
   ```
   -std=c++20
   -Iinclude
   -Ithird_party
   -DDEBUG
   ```
3. `.clangd` 配置文件（针对特定目录追加参数）

没有以上文件时 clangd 会退化成单文件模式：能补全标准库，但找不到工程内部符号，跳转和引用也不完整。

## 五、代码风格

- 编辑器默认 4 空格缩进；`lua/json/yaml` 等自动切 2 空格；Makefile 用真 Tab。
- 保存 C/C++ 文件时调用 `clang-format`，遵守工程根目录的 `.clang-format`。
- 工程没有 `.clang-format` 时会退回 LLVM 默认风格（2 空格）。想要 4 空格 + K&R 大括号，把 `templates/clang-format.yaml` 复制成项目根目录的 `.clang-format` 即可。
- 临时关闭自动格式化：`:FormatDisable`（加 `!` 只关当前文件），恢复用 `:FormatEnable`。

## 六、已知注意事项

1. **没有 Nerd Font**：本机未安装 Nerd Font，配置里所有图标都换成了普通字符与文字。若之后装了 Nerd Font，可把 `ui.lua` 里的 `show_buffer_icons`、`icons.mappings`、各插件的 `icon.enabled` 打开。
2. **treesitter 解析器**：`auto_install` 故意关闭。启动时的异步下载会阻塞界面事件（表现为 LSP 迟迟不附加、补全不弹），首次请用 `:TSInstallSync` 手动装。
3. **首次打开大工程**：clangd 会在后台索引（`--background-index`），右下角有进度条，几分钟内 CPU 占用升高属正常，索引完成后跳转与补全才全量可用。
4. **调试（macOS 关键一步）**：`codelldb` 已通过 mason 装好，适配器路径也已配好。但 macOS 的 `taskgated` 会拒绝未授权的调试附加，表现为
   `attach failed (Not allowed to attach to process)`。解决方式：
   打开「系统设置 → 隐私与安全性 → 开发者工具」，把你使用的终端（iTerm2 / Terminal / WezTerm 等）加入列表并勾选；如果列表是空的，先在终端里执行一次 `lldb --version` 触发系统提示。
   另外，编译时务必带 `-g`（CMake 的 Debug 配置默认包含）。
   （已顺带对 codelldb 做了 ad-hoc 重签名并附加 `get-task-allow` 权限，仍需要上面的系统授权。）
5. **`Ctrl+/` 终端键码**：部分终端发不出 `Ctrl+/`，此时用 `Ctrl+_` 或 `gcc`（普通模式）/ `gc`（可视模式）。

## 七、版本管理

本目录本身是一个 git 仓库，按功能分步提交，可用 `git log` 查看每一步的改动意图：

```bash
cd ~/.config/nvim
git log --oneline      # 查看分步历史
git diff HEAD~1        # 看某一步改了什么
```

回滚某个功能：`git revert <commit>`；整体回到初始状态：`git checkout <commit> -- .`。