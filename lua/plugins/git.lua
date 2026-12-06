-- ============================================================================
-- Git 集成：gitsigns + 常用 Git 命令快捷键
-- ----------------------------------------------------------------------------
-- 对应 VSCode 的「源代码管理」：行号旁显示新增/修改/删除标记，
-- 光标停在改动行上能看到 diff，并支持暂存/撤销单个区块。
-- 完整的 Git 操作（提交、推送、分支）仍建议在终端或用 <Space>gg 打开 lazygit。
-- ============================================================================

return {
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      signs = {
        add = { text = "+" },
        change = { text = "~" },
        delete = { text = "_" },
        topdelete = { text = "‾" },
        changedelete = { text = "~" },
        untracked = { text = "?" },
      },
      signs_staged = {
        add = { text = "+" },
        change = { text = "~" },
        delete = { text = "_" },
      },
      -- 光标停在被修改的行上时，浮窗显示这块的差异
      current_line_blame = false, -- 想常驻显示「谁改的」改成 true
      current_line_blame_opts = {
        virt_text = true,
        virt_text_pos = "eol",
        delay = 300,
      },
      -- 暂存区内联预览：不开，避免代码行错位（需要时按 <Space>gp 预览）
      preview_config = { border = "rounded" },
      on_attach = function(bufnr)
        local gs = require("gitsigns")
        local map = function(mode, lhs, rhs, desc)
          vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = "Git: " .. desc })
        end

        -- 区块跳转（VSCode 的「上一处/下一处更改」）
        map("n", "]c", function()
          if vim.wo.diff then return "]c" end
          vim.schedule(function() gs.nav_hunk("next") end)
          return "<Ignore>"
        end, "下一个改动")
        map("n", "[c", function()
          if vim.wo.diff then return "[c" end
          vim.schedule(function() gs.nav_hunk("prev") end)
          return "<Ignore>"
        end, "上一个改动")

        -- 暂存 / 撤销 / 预览 / 查看 blame
        map("n", "<leader>gs", gs.stage_hunk, "暂存当前改动块")
        map("v", "<leader>gs", function() gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") }) end, "暂存选中改动块")
        map("n", "<leader>gr", gs.reset_hunk, "撤销当前改动块")
        map("v", "<leader>gr", function() gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") }) end, "撤销选中改动块")
        map("n", "<leader>gS", gs.stage_buffer, "暂存整个文件")
        map("n", "<leader>gR", gs.reset_buffer, "撤销整个文件的改动")
        map("n", "<leader>gp", gs.preview_hunk, "预览当前改动块")
        map("n", "<leader>gb", function() gs.blame_line({ full = true }) end, "查看当前行 blame")
        map("n", "<leader>gt", gs.toggle_current_line_blame, "开关行内 blame")
        map("n", "<leader>gd", gs.diffthis, "与上次提交比较当前文件")
        map("n", "<leader>gD", function() gs.diffthis("~") end, "与上一次提交比较")
      end,
    },
    keys = {
      { "<leader>gl", "<Cmd>Telescope git_commits<CR>", desc = "Git: 提交历史" },
      { "<leader>gL", "<Cmd>Telescope git_bcommits<CR>", desc = "Git: 当前文件的提交历史" },
      { "<leader>gB", "<Cmd>Telescope git_branches<CR>", desc = "Git: 分支列表" },
      { "<leader>gF", "<Cmd>Telescope git_status<CR>", desc = "Git: 变更文件列表" },
    },
  },
}