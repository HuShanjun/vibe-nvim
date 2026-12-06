-- ============================================================================
-- 界面组件：状态栏 / 顶部标签页 / 键位提示 / LSP 进度 / 通知
-- ----------------------------------------------------------------------------
-- 说明：本机未安装 Nerd Font，所有图标一律用普通字符和色块表示，
--       避免出现「豆腐块」乱码。装了 Nerd Font 后再打开各插件的 icons 选项即可。
-- ============================================================================

return {
  -- ------------------------------------------------------------------ 状态栏 --
  -- lualine 是状态栏，等价于 VSCode 底部那条信息栏。
  -- 只保留日常真正会看的信息：模式 / 分支 / 文件名 / 诊断 / 行列号。
  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy", -- 启动时不需要，界面出现后再加载
    opts = {
      options = {
        theme = "auto",     -- 跟随当前配色（Tokyonight）
        globalstatus = true, -- 全局状态栏：所有分屏共用一条，和 VSCode 一致
        component_separators = { left = "", right = "" },
        section_separators = { left = "", right = "" },
        disabled_filetypes = {
          statusline = { "neo-tree", "lazy", "mason", "toggleterm", "help" },
        },
      },
      sections = {
        -- 左：模式 / git 分支
        lualine_a = { { "mode", fmt = function(s) return s == "NORMAL" and "N" or s:sub(1, 3) end } },
        lualine_b = { "branch", "diff" },
        -- 中：文件名（相对路径）+ 诊断数量
        lualine_c = {
          { "filename", path = 1, symbols = { modified = " [修改]", readonly = " [只读]", newfile = " [新]" } },
          {
            "diagnostics",
            symbols = { error = "E ", warn = "W ", info = "I ", hint = "H " },
            update_in_insert = false,
          },
        },
        -- 右：LSP 客户端 / 文件类型 / 进度 / 行列
        lualine_x = {
          {
            function()
              local clients = vim.lsp.get_clients({ bufnr = 0 })
              if #clients == 0 then return "" end
              local names = {}
              for _, c in ipairs(clients) do names[#names + 1] = c.name end
              return "LSP:" .. table.concat(names, ",")
            end,
          },
          "filetype",
        },
        lualine_y = { "progress" },
        lualine_z = { "location" },
      },
    },
  },

  -- -------------------------------------------------------------- 顶部标签页 --
  -- 把打开的缓冲区和 VSCode 的 tab 一样平铺在顶部，鼠标可点、可关。
  {
    "akinsho/bufferline.nvim",
    version = "*",
    event = "VeryLazy",
    opts = {
      options = {
        mode = "buffers",
        style_preset = 2,          -- 不用任何图标的分隔样式（适配无 Nerd Font 环境）
        show_buffer_icons = false, -- 关闭文件类型图标
        show_buffer_close_icons = true,
        close_icon = "x",
        show_close_icon = false,
        separator_style = "slant",
        always_show_bufferline = true,
        offsets = {
          {
            filetype = "neo-tree",
            text = "资源管理器",
            highlight = "Directory",
            text_align = "left",
            separator = true,
          },
        },
        diagnostics = "nvim_lsp",   -- 标签上显示错误/警告角标
        diagnostics_indicator = function(_, _, diag)
          local s = {}
          if diag.error and diag.error > 0 then s[#s + 1] = "E" .. diag.error end
          if diag.warning and diag.warning > 0 then s[#s + 1] = "W" .. diag.warning end
          return table.concat(s, " ")
        end,
      },
    },
    keys = {
      { "<leader>bp", "<Cmd>BufferLineTogglePin<CR>", desc = "标签页：固定/取消固定" },
      { "<leader>bP", "<Cmd>BufferLineGroupClose ungrouped<CR>", desc = "标签页：关闭未固定" },
      { "<leader>br", "<Cmd>BufferLineCloseRight<CR>", desc = "标签页：关闭右侧全部" },
      { "<leader>bl", "<Cmd>BufferLineCloseLeft<CR>", desc = "标签页：关闭左侧全部" },
      { "<leader>b1", function() require("bufferline").go_to(1, true) end, desc = "标签页：跳转到第 1 个" },
      { "<leader>b2", function() require("bufferline").go_to(2, true) end, desc = "标签页：跳转到第 2 个" },
      { "<leader>b3", function() require("bufferline").go_to(3, true) end, desc = "标签页：跳转到第 3 个" },
    },
  },

  -- -------------------------------------------------------------- 键位提示 --
  -- 按下 <Space> 或 <C-w> 等前缀键后，底部弹出所有可用组合，替代 VSCode 的命令面板记忆。
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      preset = "classic",
      delay = 300,
      icons = { mappings = false }, -- 不用图标
      -- 关闭底部 "<esc> close / <bs> back" 提示行：它依赖 Nerd Font 图标，
      -- 本机没有安装该字体，关掉后界面更干净
      show_help = false,
      spec = {
        { "<leader>f", group = "查找 / 搜索" },
        { "<leader>b", group = "缓冲区 / 标签页" },
        { "<leader>w", group = "窗口" },
        { "<leader>c", group = "代码（LSP / 格式化）" },
        { "<leader>g", group = "Git" },
        { "<leader>d", group = "调试" },
        { "<leader>t", group = "终端 / 编译" },
        { "<leader>u", group = "界面开关" },
      },
    },
  },

  -- -------------------------------------------------------------- LSP 进度 --
  -- 右下角显示 clangd 的索引进度（大型 C/C++ 工程第一次索引会有几十秒）
  {
    "j-hui/fidget.nvim",
    event = "LspAttach",
    opts = {
      progress = {
        display = {
          done_icon = "ok",
          progress_icon = { pattern = "dots", period = 1 },
        },
      },
      notification = { window = { winblend = 0 } },
    },
  },

  -- -------------------------------------------------------------- 通知 --
  -- 把 vim.notify 的输出换成右上角浮窗，几秒后自动消失，不挤压命令行。
  {
    "rcarriga/nvim-notify",
    event = "VeryLazy",
    opts = {
      timeout = 3000,
      max_height = function() return math.floor(vim.o.lines * 0.4) end,
      render = "compact",
      stages = "fade_in_slide_out",
    },
    init = function()
      vim.notify = require("notify")
    end,
  },
}