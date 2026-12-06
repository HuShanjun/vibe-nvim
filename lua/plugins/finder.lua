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

-- 全局忽略规则：除了 .gitignore 自动生效外，再兜一层二进制产物，
-- 避免在 build 目录里搜出一堆 .o / .d 文件。
local file_ignore_patterns = {
  "%.git/",
  "build/",
  "cmake-build%-.*/",
  "node_modules/",
  "%.o$",
  "%.obj$",
  "%.a$",
  "%.so$",
  "%.dylib$",
  "%.d$",
  "%.gcda$",
  "%.gcno$",
  "%.DS_Store$",
  "compile_commands%.json$",
}

return {
  {
    "nvim-telescope/telescope.nvim",
    cmd = "Telescope",
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = {
      -- ---------- 打开文件 ----------
      { "<C-p>", "<Cmd>Telescope find_files<CR>", desc = "打开文件（Ctrl+P）" },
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
      { "<leader>ff", "<Cmd>Telescope find_files<CR>", desc = "查找文件" },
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
        live_grep = { additional_args = { "--hidden", "--glob", "!.git/*" } },
        oldfiles = { only_cwd = true },
      },
    },
  },
}