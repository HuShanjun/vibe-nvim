-- ============================================================================
-- 编辑器基础选项
-- ----------------------------------------------------------------------------
-- 这里只放「与插件无关」的原生选项。
-- 判断标准：如果一项能力必须靠插件实现（如文件树、补全），放到 lua/plugins/ 下；
-- 原生就能做好的（缩进、搜索、撤销），放这里。
-- ============================================================================

local opt = vim.opt

-- ---------------------------------------------------------------- 界面外观 --
opt.number = true           -- 显示绝对行号
opt.relativenumber = true   -- 同时显示相对行号，方便 d5j / 5k 这类跳转
opt.signcolumn = "yes"      -- 始终保留符号列，避免 LSP 诊断/track 标记出现时整行左右抖动
opt.cursorline = true       -- 高亮当前行，长函数里更容易定位
opt.termguicolors = true    -- 启用 24 位真彩色（现代主题必须）
opt.mouse = "a"             -- 所有模式都能用鼠标（点击、拖拽、滚轮）
opt.showmode = false        -- 交给状态栏显示模式，去掉底部重复的 -- INSERT --
opt.laststatus = 3          -- 全局状态栏：所有窗口共用一条，像 VSCode 的底部栏
opt.splitright = true       -- 垂直分屏默认在右边打开
opt.splitbelow = true       -- 水平分屏默认在下面打开
opt.wrap = false            -- 代码不自动换行，长行用横向滚动看
opt.linebreak = true        -- 万一开启换行时，按单词边界折行
opt.scrolloff = 8           -- 光标距上下边缘至少 8 行，阅读时上下文更充足
opt.sidescrolloff = 8       -- 横向同理
opt.fillchars = { eob = " " } -- 文件末尾不再显示 ~ 波浪号
opt.winborder = "rounded"   -- 浮动窗口（补全文档、诊断、Lazy UI）统一圆角边框
opt.pumheight = 12          -- 补全菜单最多显示 12 项，避免遮挡过多代码
opt.cmdheight = 1           -- 命令行高度 1 行
opt.title = true            -- 把文件名写进终端标题栏

-- ---------------------------------------------------------------- 缩进排版 --
-- C/C++ 主流风格（LLVM/Google 2 空格、多数公司 4 空格），这里统一默认 4 空格，
-- 需要 2 空格的工程放一个 .editorconfig 或在 autocmds.lua 里按目录覆盖。
opt.expandtab = true        -- Tab 转空格，避免不同编辑器下缩进错位
opt.tabstop = 4             -- 一个 Tab 显示为 4 列
opt.shiftwidth = 4          -- >> << 以及自动缩进的宽度
opt.softtabstop = 4         -- 插入模式下按 Tab 插入 4 个空格
opt.shiftround = true       -- 缩进量对齐到 shiftwidth 的整数倍
opt.smartindent = true      -- 按语法智能缩进（新行跟随上一行的结构）
opt.autoindent = true       -- 延续上一行缩进
opt.breakindent = true      -- 折行时保持缩进层级

-- ---------------------------------------------------------------- 搜索替换 --
opt.ignorecase = true       -- 搜索忽略大小写……
opt.smartcase = true        -- ……但只要输入了大写字母就严格区分
opt.incsearch = true        -- 边输入边跳转预览
opt.hlsearch = true         -- 保留高亮（按 <Esc> 可清除，见 keymaps）
opt.inccommand = "split"    -- :s 替换时实时预览效果（VSCode 的搜索替换预览）

-- ---------------------------------------------------------------- 文件行为 --
opt.hidden = true           -- 切换 buffer 时允许隐藏未保存的缓冲区（VSCode 的 tab 体验）
opt.confirm = true          -- 有未保存修改时弹窗确认，而不是直接报错
opt.swapfile = false        -- 不开交换文件：崩溃恢复交给 undofile，也避免和别的编辑器抢锁
opt.backup = false          -- 不生成 ~ 备份文件
opt.writebackup = false     -- 保存时不写临时备份
opt.undofile = true         -- 持久化撤销历史：关掉 Neovim 再打开也能 Ctrl+Z
opt.undolevels = 10000      -- 撤销层数
opt.fileencoding = "utf-8"  -- 新文件统一 UTF-8

-- 撤销历史目录：不存在就创建，否则 undofile 会把历史写在当前工作目录里
local undodir = vim.fn.stdpath("data") .. "/undo"
if vim.fn.isdirectory(undodir) == 0 then
  vim.fn.mkdir(undodir, "p")
end
opt.undodir = undodir

-- ---------------------------------------------------------------- 输入响应 --
opt.updatetime = 300        -- 空闲 300ms 后触发 CursorHold（诊断浮窗、gitsigns 刷新）
opt.timeoutlen = 300        -- 组合键等待时间，300ms 手感比默认 1000ms 利落
opt.ttimeoutlen = 10        -- 终端键码解析超时，改小可减少 <Esc> 延迟

-- ---------------------------------------------------------------- 补全体验 --
opt.completeopt = { "menu", "menuone", "noselect" }
-- menu     有候选就显示菜单
-- menuone  只有一个候选也显示（VSCode 也是这个行为）
-- noselect 不自动选中第一项，避免回车误补全

-- ---------------------------------------------------------------- 格式符号 --
opt.list = true             -- 显示不可见字符，方便发现混入的空格
opt.listchars = {
  tab = "▸ ",               -- Tab 用箭头表示，一眼看出是 Tab 还是空格
  trail = "·",              -- 行尾多余空格
  nbsp = "␣",               -- 不换行空格
  extends = "›",            -- 行过长被截断
  precedes = "‹",
}

-- ---------------------------------------------------------------- 其他 --
opt.wildignore:append({ "*.o", "*.obj", "*.a", "*.so", "*.dylib", "*.pyc" })
opt.jumpoptions = "view"    -- 跳转时保持折叠状态
opt.formatoptions:remove("t") -- 不对注释做自动硬换行（VSCode 默认也不换）