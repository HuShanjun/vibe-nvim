-- ============================================================================
-- Neovim 入口配置（VSCode 风格 + C/C++ 主力开发）
-- ----------------------------------------------------------------------------
-- 目录结构：
--   init.lua                  本文件，只做入口调度
--   lua/config/options.lua    编辑器基础选项
--   lua/config/keymaps.lua    全局快捷键（对齐 VSCode）
--   lua/config/autocmds.lua   自动命令（文件类型、保存等）
--   lua/config/lazy.lua       插件管理器 lazy.nvim 的引导
--   lua/plugins/*.lua         各功能插件声明
--
-- 设计原则：
--   1. 每一层职责单一，插件按功能拆文件，方便单独增删。
--   2. 所有非默认行为都写注释说明「为什么」，而不是只写「做了什么」。
--   3. 快捷键优先对齐 VSCode，冲突时优先保留 Neovim 的高频原生键，
--      并把 VSCode 的那颗键映射到等价功能。
-- ============================================================================

-- Leader 键：使用空格。必须在加载插件（尤其是 which-key、lazy.nvim）之前设置，
-- 否则插件会把 leader 记成旧值。
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- 按顺序加载配置：选项 → 快捷键 → 自动命令 → 插件。
-- 插件放在最后，保证前面设置的选项/键位不会被插件初始化覆盖。
require("config.options")
require("config.keymaps")
require("config.autocmds")

-- 忽略规则：读项目里的 .vscode/settings.json（files.exclude / search.exclude），
-- 让文件树和全局搜索跟 VSCode 用同一份「哪些文件不算数」的清单。
-- 必须在插件加载前准备好数据，插件 opts 里直接引用它的结果。
require("config.ignore").setup()

require("config.lazy")