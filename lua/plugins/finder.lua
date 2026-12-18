-- ============================================================================
-- 模糊查找：telescope
-- ----------------------------------------------------------------------------
-- 对应 VSCode 的「快速打开 Ctrl+P」「全局搜索 Ctrl+Shift+F」「命令面板 Ctrl+Shift+P」。
-- 底层依赖 fd（找文件）和 ripgrep（搜内容），两者本机都已安装。
--
-- 键位映射（VSCode → 这里）：
--   Ctrl+P         打开文件        → <C-p>（或 <C-S-p> 兼容部分终端）
--   Ctrl+Shift+P   命令面板        → <C-S-p>
--   Ctrl+Shift+F   全局搜索        → <C-S-f>
--   Ctrl+Shift+O   文件内符号      → <C-S-o>
--   Ctrl+F         文件内查找      → <C-f>
-- ============================================================================

-- 忽略规则统一由 config/ignore.lua 提供（读项目 .vscode/settings.json 的
-- files.exclude / search.exclude）。这里再补几条 C/C++ 的通用产物，
-- 避免在 build 目录里搜出一堆 .o / .d 文件。
local ignore = require("config.ignore")

-- 兜底模式：真正干活的是下面 find_files 里交给 rg/fd 的排除参数，
-- 这里只是「万一某条命令不支持排除参数」时 telescope 自己的第二道过滤。
-- 路径分隔符统一写 [/\\]，否则 Windows 的反斜杠路径匹配不到。
local EXTRA_PATTERNS = {
  "[\\/]%.git[\\/]",
  "[\\/]build[\\/]",
  "[\\/]cmake%-build%-[^\\/]*[\\/]",
  "[\\/]node_modules[\\/]",
  "%.d$",
  "%.gcda$",
  "%.gcno$",
  "compile_commands%.json$",
}

-- 合并两边的 Lua 模式，去重后交给 telescope
local file_ignore_patterns = (function()
  local set, list = {}, {}
  local function push(v)
    if v ~= "" and not set[v] then
      set[v] = true
      list[#list + 1] = v
    end
  end
  for _, v in ipairs(ignore.lua_patterns) do
    push(v)
  end
  for _, v in ipairs(EXTRA_PATTERNS) do
    push(v)
  end
  return list
end)()

-- live_grep 用的是 ripgrep，file_ignore_patterns 对它不生效，
-- 要靠 --glob 排除。规则每次调用时现取，:VibeIgnoreReload 后立刻生效。
local function grep_args()
  local args = { "--hidden", "--glob", "!.git/*" }
  for _, v in ipairs(ignore.rg_args) do
    args[#args + 1] = v
  end
  return args
end

-- Ctrl+P 的入口：把排除规则交给 rg/fd 自己处理，而不是等结果回来再在 Lua 里筛。
-- 原因见 config/ignore.lua 第五节：只靠 Lua 过滤，Windows 的反斜杠路径匹配不上
-- 目录类规则，Intermediate / Saved / Binaries 会原样出现。
local function find_files()
  require("telescope.builtin").find_files({
    -- 返回 nil（本机既没 rg 也没 fd）时不传，让 telescope 走自己的默认命令
    find_command = ignore.find_command(),
  })
end

return {
  {
    "nvim-telescope/telescope.nvim",
    cmd = "Telescope",
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = {
      -- ---------- 打开文件 ----------
      { "<C-p>", find_files, desc = "打开文件（Ctrl+P）" },
      -- ---------- 命令面板 ----------
      { "<C-S-p>", "<Cmd>Telescope commands<CR>", desc = "命令面板（Ctrl+Shift+P）" },
      -- ---------- 全局文本搜索 ----------
      { "<C-S-f>", "<Cmd>Telescope live_grep<CR>", desc = "全局搜索（Ctrl+Shift+F）" },
      { "<leader>/", "<Cmd>Telescope live_grep<CR>", desc = "全局搜索（备用键）" },
      -- ---------- 符号 ----------
      { "<C-S-o>", "<Cmd>Telescope lsp_document_symbols<CR>", desc = "本文件符号（Ctrl+Shift+O）" },
      { "<leader>o", "<Cmd>Telescope lsp_document_symbols<CR>", desc = "本文件符号（备用键）" },
      -- ---------- 本文件内查找 ----------
      { "<C-f>", "<Cmd>Telescope current_buffer_fuzzy_find<CR>", desc = "当前文件内查找（Ctrl+F）" },

      -- ---------- <Space>f 分组 ----------
      { "<leader>ff", find_files, desc = "查找文件" },
      { "<leader>fg", "<Cmd>Telescope git_files<CR>", desc = "查找 Git 跟踪的文件" },
      { "<leader>fr", "<Cmd>Telescope oldfiles<CR>", desc = "最近打开的文件" },
      { "<leader>fb", "<Cmd>Telescope buffers<CR>", desc = "已打开缓冲区" },
      { "<leader>fw", "<Cmd>Telescope live_grep<CR>", desc = "全文搜索（内容）" },
      { "<leader>fs", "<Cmd>Telescope lsp_workspace_symbols<CR>", desc = "工程符号搜索" },
      { "<leader>fd", "<Cmd>Telescope diagnostics<CR>", desc = "诊断列表（全部错误警告）" },
      { "<leader>fh", "<Cmd>Telescope help_tags<CR>", desc = "帮助文档" },
      { "<leader>fk", "<Cmd>Telescope keymaps<CR>", desc = "快捷键列表" },
      { "<leader>fc", "<Cmd>Telescope commands<CR>", desc = "命令列表" },
      { "<leader>fj", "<Cmd>Telescope jumplist<CR>", desc = "跳转历史" },
    },
    opts = {
      defaults = {
        prompt_prefix = "> ",
        selection_caret = "> ",
        sorting_strategy = "ascending", -- 输入框在上、结果在下，像 VSCode 的快速打开
        layout_strategy = "horizontal",
        layout_config = {
          prompt_position = "top",
          width = 0.9,
          height = 0.85,
          preview_width = 0.55,
        },
        file_ignore_patterns = file_ignore_patterns,
        -- 输入框内的按键：上下选、Esc 关闭（VSCode 习惯）
        mappings = {
          i = {
            ["<C-j>"] = "move_selection_next",
            ["<C-k>"] = "move_selection_previous",
            ["<C-n>"] = "move_selection_next",
            ["<C-p>"] = "move_selection_previous",
            ["<Esc>"] = "close",
            ["<C-q>"] = "send_selected_to_qflist",
          },
          n = {
            ["q"] = "close",
            ["<Esc>"] = "close",
          },
        },
      },
      pickers = {
        find_files = { hidden = true },
        live_grep = { additional_args = grep_args },
        oldfiles = { only_cwd = true },
      },
    },
  },
}