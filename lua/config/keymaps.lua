-- ============================================================================
-- 全局快捷键（对齐 VSCode）
-- ----------------------------------------------------------------------------
-- 说明：
--   1. 这里只放「不依赖插件」的键位。凡是要调用插件函数的键（文件树、搜索、
--      补全、调试等），都写在对应 lua/plugins/*.lua 的 keys 字段里，
--      这样插件能按需懒加载（按下按键才加载插件），启动更快。
--   2. 冲突取舍原则：VSCode 与 Neovim 原生都占用的键，优先保 VSCode 语义
--      （毕竟本配置的目标用户是从 VSCode 迁过来的），原生功能另找等价入口。
--   3. <C-w> 是 Neovim 的「窗口前缀键」（<C-w>v 垂直分屏等），不改动；
--      VSCode 的「关闭标签页 Ctrl+W」用 <C-S-w> 或 <Space>bd 代替。
-- ============================================================================

local map = vim.keymap.set

-- 常用选项简写：
--   silent = true  执行时不回显命令
--   desc           同时是 which-key 的说明文字，也是 :map 列表里的描述
local opts = { silent = true, noremap = true }

-- ------------------------------------------------------------ 文件保存/退出 --
-- VSCode: Ctrl+S 保存。三种模式都支持，插入模式里也能直接保存。
map({ "n", "v", "i" }, "<C-s>", "<Cmd>w<CR>", { desc = "保存文件", silent = true })

-- VSCode: Ctrl+Shift+S 另存为
map({ "n", "v" }, "<C-S-s>", "<Cmd>saveas ", { desc = "另存为" })

-- VSCode: Ctrl+W 关闭当前标签页（这里改用 Ctrl+Shift+W，避开 <C-w> 窗口前缀）
map("n", "<C-S-w>", "<Cmd>bdelete<CR>", { desc = "关闭当前缓冲区（等同关闭标签页）" })

-- ------------------------------------------------------------ 撤销/重做/全选 --
map({ "n", "v" }, "<C-z>", "u", { desc = "撤销" })
map({ "n", "v" }, "<C-y>", "<C-r>", { desc = "重做" })
map({ "n", "v" }, "<C-S-z>", "<C-r>", { desc = "重做（VSCode 的 Ctrl+Shift+Z）" })
map("n", "<C-a>", "ggVG", { desc = "全选" })

-- VSCode 的剪切/复制（视觉模式下用系统剪贴板，配合 clipboard=unnamedplus 无缝互通）
map("v", "<C-x>", '"+d', { desc = "剪切选中内容" })
map("v", "<C-c>", '"+y', { desc = "复制选中内容" })

-- ------------------------------------------------------------ 窗口/分屏 --
-- VSCode 用 Ctrl+H/J/K/L 在分屏间移动光标（装了 Vim 插件后也是这样）
map("n", "<C-h>", "<C-w>h", { desc = "聚焦左侧窗口" })
map("n", "<C-j>", "<C-w>j", { desc = "聚焦下方窗口" })
map("n", "<C-k>", "<C-w>k", { desc = "聚焦上方窗口" })
map("n", "<C-l>", "<C-w>l", { desc = "聚焦右侧窗口" })

-- VSCode: Ctrl+\ 左右分屏
map("n", "<C-\\>", "<Cmd>vsplit<CR>", { desc = "垂直分屏（VSCode 的 Ctrl+\\）" })
map("n", "<C-S-\\>", "<Cmd>split<CR>", { desc = "水平分屏" })

-- 其余窗口操作统一挂在 <Space>w 下，按 <Space> 会有 which-key 提示
map("n", "<leader>ww", "<C-w>w", { desc = "窗口：循环切换" })
map("n", "<leader>wc", "<C-w>c", { desc = "窗口：关闭当前窗口" })
map("n", "<leader>wo", "<C-w>o", { desc = "窗口：只保留当前窗口" })
map("n", "<leader>w=", "<C-w>=", { desc = "窗口：等宽等高" })
map("n", "<leader>ws", "<C-w>s", { desc = "窗口：水平分屏" })
map("n", "<leader>wv", "<C-w>v", { desc = "窗口：垂直分屏" })

-- 窗口尺寸：用 <Space>w 后的 + - < >（需要连按，alt/ctrl 方向键在多数终端被系统占用）
map("n", "<leader>w+", "<Cmd>resize +4<CR>", { desc = "窗口：加高" })
map("n", "<leader>w-", "<Cmd>resize -4<CR>", { desc = "窗口：降低" })
map("n", "<leader>w<", "<Cmd>vertical resize -4<CR>", { desc = "窗口：变窄" })
map("n", "<leader>w>", "<Cmd>vertical resize +4<CR>", { desc = "窗口：变宽" })

-- ------------------------------------------------------------ 行操作（VSCode Alt+↑/↓）--
-- 注意：macOS 终端里 Option 键默认不是 Meta，需要在 iTerm2 中把 Option 设为
-- 「Esc+」才能在 Neovim 里发出 <A-j> / <A-k>。若不想改终端设置，
-- 可以用 <Space>j / <Space>k 作为备用键。
map("n", "<A-j>", "<Cmd>m .+1<CR>==", { desc = "下移当前行" })
map("n", "<A-k>", "<Cmd>m .-2<CR>==", { desc = "上移当前行" })
map("v", "<A-j>", ":m '>+1<CR>gv=gv", { desc = "下移选中行" })
map("v", "<A-k>", ":m '<-2<CR>gv=gv", { desc = "上移选中行" })

map("n", "<leader>j", "<Cmd>m .+1<CR>==", { desc = "下移当前行（备用键）" })
map("n", "<leader>k", "<Cmd>m .-2<CR>==", { desc = "上移当前行（备用键）" })

-- VSCode: Shift+Alt+↓/↑ 向下/上复制当前行
map("n", "<A-S-j>", "<Cmd>t.<CR>", { desc = "向下复制当前行" })
map("n", "<A-S-k>", "<Cmd>t.-1<CR>", { desc = "向上复制当前行" })

-- ------------------------------------------------------------ 缩进 --
-- VSCode 选中多行后按 Tab / Shift+Tab 调整缩进，并保持选中
map("v", "<Tab>", ">gv", { desc = "增加缩进" })
map("v", "<S-Tab>", "<gv", { desc = "减少缩进" })

-- ------------------------------------------------------------ 缓冲区（标签页）--
-- VSCode: Ctrl+Tab / Ctrl+Shift+Tab 切换标签页
map("n", "<C-Tab>", "<Cmd>bnext<CR>", { desc = "下一个缓冲区" })
map("n", "<C-S-Tab>", "<Cmd>bprevious<CR>", { desc = "上一个缓冲区" })
map("n", "<S-l>", "<Cmd>bnext<CR>", { desc = "下一个缓冲区（备用键）" })
map("n", "<S-h>", "<Cmd>bprevious<CR>", { desc = "上一个缓冲区（备用键）" })
map("n", "<leader>bd", "<Cmd>bdelete<CR>", { desc = "关闭当前缓冲区" })
map("n", "<leader>bo", "<Cmd>%bd|e#<CR>", { desc = "关闭其他所有缓冲区" })

-- ------------------------------------------------------------ 注释 --
-- Neovim 0.10 起内置 gc 注释操作符，与 VSCode 的 Ctrl+/ 一致，
-- 并且会读取 treesitter 的语法信息，C/C++ 的 // 与 /* */ 都能正确处理。
map("n", "<C-/>", "gcc", { desc = "切换当前行注释", remap = true })
map("x", "<C-/>", "gc", { desc = "切换选中行注释", remap = true })
map("n", "<C-_>", "gcc", { desc = "切换当前行注释（部分终端的 Ctrl+/ 键码）", remap = true })
map("x", "<C-_>", "gc", { desc = "切换选中行注释（备用键）", remap = true })

-- ------------------------------------------------------------ 头文件/实现 --
-- VSCode 的 clangd 扩展用 Alt+O 在 .h 和 .cpp 之间切换，这里保持一致。
-- 走的是 clangd 的 textDocument/switchSourceHeader，所以不是简单的改后缀：
-- UE 里 Foo.h 的实现可能是 Foo.cpp，也可能在别的模块目录下，由 clangd 自己查。
local function switch_source_header()
  local bufnr = vim.api.nvim_get_current_buf()
  if vim.api.nvim_buf_get_name(bufnr) == "" then
    return -- 无名缓冲区（比如刚打开还没保存的）直接忽略
  end

  -- 只找 clangd：别的 LSP（lua_ls、jsonls 等）不支持这个扩展方法
  local client = vim.lsp.get_clients({ bufnr = bufnr, name = "clangd" })[1]
  if not client then
    vim.notify("头文件切换需要 clangd，当前缓冲区没附加 clangd", vim.log.levels.WARN)
    return
  end

  client:request(
    "textDocument/switchSourceHeader",
    {
      -- clangd 这个扩展方法要求 uri 放在参数根上，只给 textDocument 会报
      -- InvalidParams: missing value at (root).uri（实测 VS clangd 22）
      uri = vim.uri_from_bufnr(bufnr),
      textDocument = vim.lsp.util.make_text_document_params(bufnr),
    },
    function(err, result)
      if err then
        vim.notify("切换失败：" .. (err.message or vim.inspect(err)), vim.log.levels.ERROR)
        return
      end
      -- 找不到配对文件时 clangd 返回空字符串，不算错误
      if type(result) ~= "string" or result == "" then
        vim.notify("没找到对应的头文件/实现文件", vim.log.levels.INFO)
        return
      end
      vim.cmd.edit(vim.fn.fnameescape(vim.uri_to_fname(result)))
    end,
    bufnr
  )
end

map("n", "<A-o>", switch_source_header, { desc = "头文件/实现文件互跳（Alt+O）" })

-- 部分终端（尤其不认 Alt 的）发不出 <A-o>，留个命令兜底，
-- 也可以自己 :VibeSwitchHeader 或把它绑到别的键上
vim.api.nvim_create_user_command("VibeSwitchHeader", switch_source_header, {
  desc = "在头文件与实现文件之间切换（同 Alt+O）",
})

-- ------------------------------------------------------------ 其他体验 --
-- 清除搜索高亮（VSCode 里点一下编辑器空白处）
map("n", "<Esc>", "<Cmd>nohlsearch<CR>", { desc = "清除搜索高亮" })

-- VSCode: Ctrl+G 跳转到指定行
map("n", "<C-g>", function()
  local line = vim.fn.input("跳转到行: ")
  if line ~= "" then
    vim.cmd("normal! " .. line .. "G")
  end
end, { desc = "跳转到指定行" })

-- 上下滚动时保持光标居中（VSCode 的居中滚动体验）
map("n", "<C-d>", "<C-d>zz", { desc = "下翻半页并居中" })
map("n", "<C-u>", "<C-u>zz", { desc = "上翻半页并居中" })
map("n", "n", "nzzzv", { desc = "下一个搜索结果并居中" })
map("n", "N", "Nzzzv", { desc = "上一个搜索结果并居中" })

-- 可视模式粘贴不覆盖寄存器（反复粘贴同一段内容不会丢失之前复制的文本）
map("v", "p", '"_dP', { desc = "粘贴并保留寄存器" })

-- 诊断跳转：VSCode 的 F8 / Shift+F8
map("n", "<F8>", function()
  vim.diagnostic.jump({ count = 1, float = true })
end, { desc = "下一个诊断" })
map("n", "<S-F8>", function()
  vim.diagnostic.jump({ count = -1, float = true })
end, { desc = "上一个诊断" })