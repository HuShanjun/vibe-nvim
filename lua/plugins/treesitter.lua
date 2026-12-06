-- ============================================================================
-- 语法高亮：nvim-treesitter
-- ----------------------------------------------------------------------------
-- 作用：用真实的语法树做高亮、缩进、折叠，比传统的正则高亮准确得多。
-- 对 C/C++ 尤其明显：模板、指针、lambda、宏展开区域都能正确上色。
--
-- 说明：使用 master 分支（当前 Neovim 0.12 环境兼容、且不需要额外装
--       tree-sitter CLI）。如果你想换成重写后的 main 分支，需要先
--       `brew install tree-sitter`，再把 branch 改为 "main" 并按新 API 启用高亮。
-- ============================================================================

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "master",
    lazy = false, -- 高亮要在打开文件前就绪，不能懒加载
    build = ":TSUpdate", -- 插件更新时自动同步解析器版本
    config = function()
      require("nvim-treesitter.configs").setup({
        -- 首次启动自动安装的解析器。C/C++ 开发还需要 cmake / bash / 注释文件等。
        ensure_installed = {
          "c",
          "cpp",
          "lua",       -- 本配置自身
          "vim",
          "vimdoc",
          "query",
          "bash",
          "cmake",
          "make",
          "json",
          "yaml",
          "markdown",
          "markdown_inline",
        },
        -- 有解析器就用 treesitter 高亮，没有就自动回落到正则高亮
        -- 注意：auto_install 关闭。首次装解析器请执行 :TSInstallSync c cpp lua，
        -- 因为启动时的异步下载会阻塞界面事件（表现为 LSP 迟迟不附加）。
        auto_install = false,
        highlight = {
          enable = true,
          -- 大文件（超过 5MB 或 5000 行）关掉高亮，避免滚动卡顿
          disable = function(_, buf)
            local max_filesize = 1024 * 1024 * 5
            local ok, stats = pcall(vim.uv.fs_stat, vim.api.nvim_buf_get_name(buf))
            if ok and stats and stats.size > max_filesize then return true end
            local lines = vim.api.nvim_buf_line_count(buf)
            return lines > 5000
          end,
          additional_vim_regex_highlighting = false,
        },
        -- 用语法树做 Ctrl+V 缩进，粘贴进来缩进错乱的代码按一下 = 就整齐了
        indent = { enable = true, disable = { "python", "yaml" } },
        -- 增量选择：逐级扩大/缩小选中范围（表达式 → 语句 → 函数 → 文件）
        -- 用 <C-Space> 扩大（和 VSCode 的「展开选区」类似），<BS> 缩小
        incremental_selection = {
          enable = true,
          keymaps = {
            init_selection = "<C-Space>",
            node_incremental = "<C-Space>",
            node_decremental = "<BS>",
            scope_incremental = false, -- 不占用额外按键
          },
        },
        -- 基于语法树的折叠：za / zc / zo 折叠函数、if 块
        fold = { enable = true },
      })
    end,
  },
}