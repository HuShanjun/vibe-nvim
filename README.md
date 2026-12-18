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
│   │   ├── ignore.lua           忽略规则（读 .vscode/settings.json，树与搜索共用）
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
| 头文件 / 实现文件互跳 | `Alt+O`（或 `:VibeSwitchHeader`） |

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
6. **打开带代码块的 Markdown 报 treesitter 错误**：nvim-treesitter 的 master 分支已停止维护，它自带的 `markdown` 注入查询用的是旧指令 `#set-lang-from-info-string!`，在 Neovim 0.12 上会抛
   `attempt to call method 'range' (a nil value)`（红字装饰提供者报错，按回车才能继续）。
   本仓库在 `queries/markdown/injections.scm` 放了一份改写版（用 0.12 原生的 `@injection.language`），
   按 runtimepath 顺序会覆盖插件自带的同名文件，无需手动改插件目录。
7. **Unreal 工程必须让 clangd 和 clang-cl 版本一致**：UE 用 clang-cl 生成 SharedPCH，clangd 版本不同就无法复用 PCH，
   而且不会提示「PCH 不兼容」，只会退化成重新解析几万个引擎头文件，结果是满屏假红线（未知类型、宏粘贴失败）+ 补全残缺。
   本配置在 Windows 上用 `vswhere` 找到 Visual Studio，优先用**它自带的那份 clangd**（与 clang-cl 同版本）；
   想换别的版本，设环境变量 `VIBE_CLANGD` 指向 clangd.exe 即可。
   另外 UE 的编译数据库要靠 `UBT_compile_commands.bat` 生成到 `client\.compile-commands-dir\`，
   改了模块的 `.Build.cs` 或增删 cpp 之后要重新跑一次，否则提示会退化。

## 七、版本管理

本目录本身是一个 git 仓库，按功能分步提交，可用 `git log` 查看每一步的改动意图：

```bash
cd ~/.config/nvim
git log --oneline      # 查看分步历史
git diff HEAD~1        # 看某一步改了什么
```

回滚某个功能：`git revert <commit>`；整体回到初始状态：`git checkout <commit> -- .`。

## 八、在 Windows 上使用（MSVC 工具链）

同一份配置可以直接在 Windows 跑，代码里已经按平台分支处理，不需要维护两份。差异只有下面这些。

**1. 放配置的位置**

```powershell
# 克隆到 Neovim 默认读取的目录
git clone <本仓库地址> "$env:LOCALAPPDATA\nvim"
```

**2. 装依赖（一次就好）**

```powershell
winget install Neovim.Neovim
winget install LLVM.LLVM                 # 提供 clangd（LSP 本体）
winget install BurntSushi.ripgrep.MSVC   # 全局搜索 Ctrl+Shift+F
winget install sharkdp.fd                # 文件查找 Ctrl+P
```

还要装 **Visual Studio Build Tools**（勾「使用 C++ 的桌面开发」），它提供 `cl.exe`、MSVC 标准库和调试器。

**3. 装 treesitter 解析器需要 C 编译器**

`nvim-treesitter` 是现场编译解析器的，Windows 上要在「x64 Native Tools Command Prompt for VS」里启动 nvim，再执行：

```vim
:TSInstallSync c cpp lua vim vimdoc query cmake make json yaml bash markdown markdown_inline
```

直接在普通 PowerShell 里跑会因为找不到编译器而失败。

**4. clangd 认 MSVC 头文件**

配置里在 Windows 下加了 `--query-driver=**`，clangd 会去问 `cl.exe` 要系统头文件路径。前提是 **`cl.exe` 在 PATH 里**（用 Native Tools 环境启动，或在系统环境变量里加上 VS 的 `VC\Tools\MSVC\<版本>\bin\Hostx64\x64`）。否则 `#include <vector>` 会满屏红线，但代码本身是能编译的。

**5. 编译与运行**

| 操作 | macOS / Linux | Windows（MSVC） |
| --- | --- | --- |
| `Space tb` 单文件编译 | `clang++ ... -o /tmp/x.out` | `cl /nologo /std:c++17 /EHsc /Zi /W4 /utf-8 x.cpp /Fe:build\x.exe /Fo:build\` |
| `Space tb` Makefile 工程 | `make -j` | `nmake` |
| `Space tb` CMake 工程 | `cmake --build build -j` | 同上 |
| `Space tr` 运行 | `./build/x` | `build\x.exe` |

Windows 下产物和 `.obj` 都落在 `build\`，不污染源码目录。

**6. 调试**

`F5` 用 codelldb，Windows 不需要额外的库参数（配置里只在 macOS 才加 `--liblldb`）。需要注意：`Stop-Process` 之类杀进程的操作会被杀软拦，必要时把 `nvim.exe`、`codelldb.exe` 加入白名单。

**7. 两个小坑**

- `Ctrl+/` 在 Windows Terminal 里默认被占用，要在终端「操作」设置里删掉绑定，或改用 `Ctrl+_`。
- 换行符已由 `.gitattributes` 锁定为 LF，clone 后不要用会改行尾的工具批量转换。

## 九、忽略规则：和 VSCode 共用同一份配置

**为什么要共用。** 「哪些文件不算数」这件事，VSCode 写在项目根 `.vscode/settings.json` 的 `files.exclude`（资源管理器不显示）和 `search.exclude`（搜索时跳过）里。如果 nvim 再抄一份，两个编辑器会越走越偏：VSCode 里 `Intermediate` 早就隐藏了，nvim 里按 `Ctrl+P` 还能翻出几千个生成的头文件。

**怎么做的。** `lua/config/ignore.lua` 从当前工作目录往上找最近的 `.vscode/settings.json`（最多 8 层，所以从 `trunk` 或 `client` 打开都能命中同一份），读出这两个字段中值为 `true` 的键，再转成各插件认识的形式：

| VSCode 里的写法 | 转换后 | 作用对象 |
| --- | --- | --- |
| `"**/Intermediate": true` | `hide_by_name = { "Intermediate" }` | neo-tree 文件树 |
| `"**/*.sln*": true` | `hide_by_pattern = { "*.sln*" }` | neo-tree 文件树 |
| 同上两项 | Lua 模式（`[/\\]Intermediate[/\\]` 这类） | telescope 的第二道兜底过滤 |
| 同上两项 | `rg --files -g '!**/Intermediate/**'` | `Ctrl+P` 的文件列表（主力） |
| 同上两项 | `--glob '!**/Intermediate/**'` | telescope `live_grep`（ripgrep） |

**`Ctrl+P` 为什么必须让 rg 自己排除。** 一开始的写法只在 Lua 里逐条匹配 telescope 的结果，实际用起来是失效的，原因有两个，都值得记下来：

1. **路径分隔符对不上。** Windows 上 `rg --files` 输出的是 `client\Intermediate\Build\...`，而 VSCode 的规则是 `**/Intermediate`。模式里写 `/` 在 `string.find` 里永远匹配不到反斜杠，结果只有 `*.o`、`*.obj` 这类靠扩展名的规则生效，靠目录名的全部漏掉。现在所有模式都写成 `[/\\]` 两边兼容。
2. **过滤发生在结果回来之后，量太大撑不住。** UE 工程 `E:\vg1\trunk` 实测 112033 个文件，其中 22577 个在 `Intermediate`/`Saved`/`Binaries`/`Build` 里；而且 `trunk` 不是 git 仓库，`.gitignore` 帮不上任何忙。让 telescope 在 Lua 里对十万条结果逐条跑几十个模式，既慢又容易出错。

改成把规则下推成搜索命令的参数后（`ignore.find_command()`），遍历阶段就不会进入这些目录：同一个目录实测从 112033 条降到 23097 条，耗时 894ms，`Intermediate` 等目录里的文件一条不剩。

`settings.json` 允许写注释和尾逗号，标准 JSON 解析器会直接报错，所以模块里先做了一遍「去注释 + 去尾逗号」的预处理再解析。

**怎么用。**

1. 正常在项目里打开 nvim 即可，规则在启动时自动加载；项目没有 `.vscode/settings.json` 时用内置兜底（`.git`、`.DS_Store`、`*.o`、`*.obj`、`*.pdb` 之类）。
2. 改了 VSCode 的 `files.exclude` / `search.exclude` 后，在 nvim 里执行 `:VibeIgnoreReload`，文件树和搜索立刻按新规则过滤，不用重启。
3. `:cd` / `:tcd` 切到别的项目时自动重读。
4. 想临时看被隐藏的文件，文件树里按 `H`（toggle_hidden）。
5. `Ctrl+P` 每次打开都会重新拼一次搜索命令，所以 `:VibeIgnoreReload` 之后下一次按键就生效；想彻底不用某类文件，仍是改项目里的 `.vscode/settings.json` 最省事（比如这个工程里 `client\Source\VXCore\Tool\.venv` 还有 900 多个 pip 包文件没被排除）。
6. 想强制指定用别处的一份 clangd 或规则，环境变量 `VIBE_CLANGD` 管前者；忽略规则的来源只有 `.vscode/settings.json`，` :VibeIgnoreReload` 的提示里会打印实际读取的路径。

**和 `.gitignore` 的关系。** 两条线互不替代：`.gitignore` 管版本控制，neo-tree 用它来隐藏未跟踪的产物（`hide_gitignored`）；`files.exclude` 管「想不想看见」。UE 工程两者内容大致重叠，所以看起来效果一样，但 `files.exclude` 里的东西即使被提交了也照样隐藏。