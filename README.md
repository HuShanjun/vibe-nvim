# VSCode 风格 Neovim 配置（C/C++ 主力开发）

面向从 VSCode 迁移过来的 C/C++ 开发者：快捷键尽量与 VSCode 一致，开箱即用的 clangd 智能提示、clang-format 格式化、语法高亮、文件树、全局搜索与调试。

## 环境要求

- Neovim >= 0.11（本机 0.12.7）
- clangd（LSP）、clang-format（格式化）
- ripgrep（全局搜索）、fd（文件查找）
- git

## 安装

```bash
ln -s ~/.config/nvim ~/.dotfiles/nvim   # 可选：纳入你自己的 dotfiles
nvim                                     # 首次启动自动安装 lazy.nvim 与所有插件
```

首次启动后执行 `:Mason` 可查看/安装 LSP 与格式化工具，`:Lazy` 查看插件状态。

## 目录结构

```
init.lua                 入口，只负责按顺序加载
lua/config/options.lua   编辑器选项
lua/config/keymaps.lua   全局快捷键
lua/config/autocmds.lua  自动命令
lua/config/lazy.lua      lazy.nvim 引导
lua/plugins/*.lua        插件声明（按功能分文件）
```

## 快捷键总览

见 `:help` 或直接按 `<Space>` 看 which-key 提示。核心键位：

| 功能 | 快捷键 |
| --- | --- |
| 保存 / 另存为 | `<C-s>` / `<C-S-s>` |
| 撤销 / 重做 | `<C-z>` / `<C-y>` |
| 全选 | `<C-a>` |
| 快速打开文件 | `<C-p>` |
| 命令面板 | `<C-S-p>` |
| 全局搜索 | `<C-S-f>` |
| 本文件符号 | `<C-S-o>` |
| 显示/隐藏侧边栏 | `<C-b>` |
| 分屏 | `<C-\\>` |
| 切换窗口 | `<C-h/j/k/l>` |
| 上下移动行 | `<A-j>` / `<A-k>` |
| 上下复制行 | `<A-S-j>` / `<A-S-k>` |
| 切换注释 | `<C-/>` |
| 终端 | `` <C-`> `` |
| 跳转定义 | `gd` |
| 查找引用 | `gr` |
| 重命名符号 | `<Space>rn` |
| 代码操作/快速修复 | `<Space>ca` |
| 格式化 | `<Space>cf` |

## 常见操作

- `:Lazy` 插件管理，`:Mason` 工具管理，`:checkhealth` 自检。
- 项目根目录放 `compile_commands.json`（CMake 加 `-DCMAKE_EXPORT_COMPILE_COMMANDS=ON`）或 `compile_flags.txt`，clangd 才能给出准确的智能提示。