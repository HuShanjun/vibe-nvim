-- ============================================================================
-- 自动命令（autocmd）
-- ----------------------------------------------------------------------------
-- 用来处理「按条件才生效」的行为：特定文件类型、打开文件后、窗口尺寸变化等。
-- 插件自带的 autocmd 都写在插件配置里，这里只放原生逻辑。
-- ============================================================================

local augroup = vim.api.nvim_create_augroup("UserConfig", { clear = true })

-- -------------------------------------------------- 重新打开文件时回到上次位置 --
-- VSCode 会记住每个文件的光标位置，这里用 '" 标记还原。
vim.api.nvim_create_autocmd("BufReadPost", {
  group = augroup,
  desc = "恢复上次退出时的光标位置",
  callback = function(args)
    local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
    local line_count = vim.api.nvim_buf_line_count(args.buf)
    -- g`" 回到上次编辑位置，对 git 合并冲突标记等特殊情况也安全
    if mark[1] > 0 and mark[1] <= line_count then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- -------------------------------------------------- C/C++ 专属设置 --
-- 4 空格缩进、注释后按回车自动续 //（VSCode 默认行为）在这里统一开启。
vim.api.nvim_create_autocmd("FileType", {
  group = augroup,
  pattern = { "c", "cpp", "objc", "objcpp", "cuda", "h", "hpp" },
  desc = "C/C++ 缩进与注释风格",
  callback = function()
    vim.opt_local.expandtab = true
    vim.opt_local.shiftwidth = 4
    vim.opt_local.tabstop = 4
    vim.opt_local.softtabstop = 4
    vim.opt_local.autoindent = true
    vim.opt_local.smartindent = true
    vim.opt_local.cindent = false        -- 交给 treesitter 缩进（见 treesitter 插件）
    vim.opt_local.formatoptions:append("c") -- 回车自动续写注释
  end,
})

-- -------------------------------------------------- 各语言缩进约定 --
vim.api.nvim_create_autocmd("FileType", {
  group = augroup,
  pattern = { "lua", "json", "yaml", "html", "css", "javascript", "typescript", "python" },
  desc = "2 空格缩进的语言",
  callback = function()
    vim.opt_local.shiftwidth = 2
    vim.opt_local.tabstop = 2
    vim.opt_local.softtabstop = 2
  end,
})

vim.api.nvim_create_autocmd("FileType", {
  group = augroup,
  pattern = { "make", "cmake", "makefile" },
  desc = "Makefile 必须用真正的 Tab",
  callback = function()
    vim.opt_local.expandtab = false
    vim.opt_local.tabstop = 4
    vim.opt_local.shiftwidth = 4
  end,
})

vim.api.nvim_create_autocmd("FileType", {
  group = augroup,
  pattern = { "markdown", "text", "gitcommit" },
  desc = "文本类文件开启折行与拼写提示",
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.spell = true
    vim.opt_local.spelllang = { "en", "cjk" }
  end,
})

-- -------------------------------------------------- 复制时短暂高亮 --
-- 复制完高亮一下，视觉反馈类似 VSCode 的选中效果。
vim.api.nvim_create_autocmd("TextYankPost", {
  group = augroup,
  desc = "复制后高亮",
  callback = function()
    vim.hl.on_yank({ higroup = "IncSearch", timeout = 150 })
  end,
})

-- -------------------------------------------------- 窗口尺寸变化时均分 --
vim.api.nvim_create_autocmd("VimResized", {
  group = augroup,
  desc = "终端窗口变大小时自动均分分屏",
  command = "tabdo wincmd =",
})

-- -------------------------------------------------- 打开大文件时关闭重功能 --
-- 例如日志、生成代码、单文件千行以上的数据文件，关掉语法高亮和折叠以免卡顿。
vim.api.nvim_create_autocmd("BufReadPre", {
  group = augroup,
  desc = "大文件降级处理",
  callback = function(args)
    local ok, stats = pcall(vim.uv.fs_stat, args.file)
    if ok and stats and stats.size > 1024 * 1024 then -- 1MB
      vim.b[args.buf].bigfile = true
      vim.opt_local.syntax = "off"
      vim.opt_local.foldmethod = "manual"
      vim.opt_local.undofile = false
      vim.notify("检测到大文件，已关闭语法高亮与撤销文件", vim.log.levels.WARN)
    end
  end,
})

-- -------------------------------------------------- 粘贴模式提示 --
-- 终端直接用 Cmd+V 粘贴多行时，Neovim 会自动进入/退出 paste 模式，
-- 这里不再额外映射，仅保留说明，避免手动 :set paste 造成后续误操作。

-- -------------------------------------------------- 离开插入模式时关掉补全菜单 --
-- 防止补全浮窗残留在屏幕上（部分终端会出现残影）。
vim.api.nvim_create_autocmd("InsertLeave", {
  group = augroup,
  desc = "离开插入模式关闭补全菜单",
  callback = function()
    if vim.fn.pumvisible() == 1 then
      vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<C-e>", true, false, true), "n", false)
    end
  end,
})