-- ============================================================================
-- 代码格式化：conform.nvim + clang-format
-- ----------------------------------------------------------------------------
-- 为什么用 conform 而不是 none-ls：
--   conform 更轻、直接调用外部格式化器、支持 format_on_save 与范围格式化，
--   对 C/C++ 只要工程里有 .clang-format 就会严格遵守团队的风格约定。
--
-- 行为：保存 C/C++ 文件时自动格式化；也可以用 <Space>cf 手动格式化。
-- 想临时关掉自动格式化：:FormatDisable（再 :FormatEnable 打开）。
-- ============================================================================

return {
  {
    "stevearc/conform.nvim",
    event = { "BufWritePre" },
    cmd = { "ConformInfo" },
    keys = {
      {
        "<leader>cf",
        function()
          require("conform").format({ async = true, lsp_format = "fallback" })
        end,
        mode = { "n", "v" },
        desc = "格式化当前文件/选区",
      },
    },
    opts = {
      -- 按文件类型指定格式化器（数组表示依次尝试，直到有一个可用）
      formatters_by_ft = {
        c = { "clang-format" },
        cpp = { "clang-format" },
        -- C/C++ 头文件同样走 clang-format
        h = { "clang-format" },
        hpp = { "clang-format" },
        objc = { "clang-format" },
        cuda = { "clang-format" },
        lua = { "stylua" },
        json = { "jq" },
      },

      -- clang-format 的参数：-style=file 表示优先读工程里的 .clang-format，
      -- 找不到时退回 clangd 配置里的 --fallback-style=Google
      formatters = {
        ["clang-format"] = {
          prepend_args = { "-style=file" },
        },
      },

      -- 保存时格式化
      format_on_save = function(bufnr)
        -- 大文件跳过，避免保存卡顿
        if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
          return nil
        end
        if vim.api.nvim_buf_line_count(bufnr) > 5000 then
          return nil
        end
        return { timeout_ms = 2000, lsp_format = "fallback" }
      end,
    },
    init = function()
      -- :FormatDisable / :FormatEnable 开关自动格式化
      vim.api.nvim_create_user_command("FormatDisable", function(args)
        if args.bang then
          vim.b.disable_autoformat = true -- :FormatDisable! 只关当前文件
        else
          vim.g.disable_autoformat = true -- :FormatDisable 全局关闭
        end
        vim.notify("已关闭保存时自动格式化")
      end, { desc = "关闭保存时自动格式化", bang = true })

      vim.api.nvim_create_user_command("FormatEnable", function()
        vim.b.disable_autoformat = false
        vim.g.disable_autoformat = false
        vim.notify("已开启保存时自动格式化")
      end, { desc = "开启保存时自动格式化" })
    end,
  },
}