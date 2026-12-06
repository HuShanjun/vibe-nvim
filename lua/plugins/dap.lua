-- ============================================================================
-- 调试：nvim-dap + codelldb
-- ----------------------------------------------------------------------------
-- 对应 VSCode 的「运行和调试」。用 LLVM 的 lldb 引擎（codelldb），
-- 对 macOS 下 clang 编译出的带调试信息（-g）的可执行文件支持最好。
--
-- 首次使用前装一次适配器： :MasonInstall codelldb
-- 或者直接按 F5，插件会提示缺少适配器。
--
-- 键位（对齐 VSCode）：
--   F5 继续 / F9 断点 / F10 单步跳过 / F11 单步进入 / Shift+F11 跳出
--   <Space>db 打开调试面板  <Space>dq 结束调试  <Space>du 切换调试界面
-- ============================================================================

return {
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      "rcarriga/nvim-dap-ui",             -- 变量/调用栈/断点等面板
      "nvim-neotest/nvim-nio",            -- dap-ui 的异步依赖
      "theHamsta/nvim-dap-virtual-text",  -- 在代码行内直接显示变量当前值
      {
        "jay-babu/mason-nvim-dap.nvim",   -- 用 mason 管理调试适配器
        dependencies = { "williamboman/mason.nvim" },
        opts = {
          -- 不自动安装，避免启动时发起大体积下载；需要时 :MasonInstall codelldb
          ensure_installed = {},
          automatic_installation = false,
          handlers = {},
        },
      },
    },
    keys = {
      { "<F5>", function() require("dap").continue() end, desc = "调试：继续/开始" },
      { "<F9>", function() require("dap").toggle_breakpoint() end, desc = "调试：切换断点" },
      { "<F10>", function() require("dap").step_over() end, desc = "调试：单步跳过" },
      { "<F11>", function() require("dap").step_into() end, desc = "调试：单步进入" },
      { "<S-F11>", function() require("dap").step_out() end, desc = "调试：跳出函数" },
      { "<leader>db", function() require("dap").set_breakpoint(vim.fn.input("条件断点: ")) end, desc = "调试：条件断点" },
      { "<leader>dq", function() require("dap").terminate() end, desc = "调试：结束会话" },
      { "<leader>du", function() require("dapui").toggle() end, desc = "调试：显示/隐藏面板" },
    },
    config = function()
      local dap = require("dap")
      local dapui = require("dapui")

      -- ---------- 找到 codelldb 的安装位置 ----------
      -- mason 安装后的标准路径；也兼容用户放在扩展目录里的情况。
      -- 文件名随平台变化：mac/Linux 是 codelldb，Windows 是 codelldb.exe
      local is_windows = package.config:sub(1, 1) == "\\"
      local exe_suffix = is_windows and ".exe" or ""
      local mason_path = vim.fn.stdpath("data") .. "/mason/packages/codelldb"
      local codelldb_path = mason_path .. "/extension/adapter/codelldb" .. exe_suffix
      local liblldb_path = mason_path .. "/extension/lldb/lib/liblldb.dylib"

      dap.adapters.codelldb = function(callback)
        if vim.fn.executable(codelldb_path) == 0 then
          vim.notify("未找到 codelldb，请先执行 :MasonInstall codelldb", vim.log.levels.ERROR)
          return
        end
        local args = { "--port", "${port}" }
        -- macOS 上必须显式指定 --liblldb，否则适配器启动后不响应请求
        -- （表现为 "Debug adapter didn't respond"）。
        -- Windows / Linux 上 codelldb 会自己加载同目录下的 lldb 动态库，
        -- 传了反而可能因为加载到重复的库而崩溃，所以只在文件存在时追加。
        if vim.uv.fs_stat(liblldb_path) then
          vim.list_extend(args, { "--liblldb", liblldb_path })
        end
        callback({ type = "server", port = "${port}", executable = { command = codelldb_path, args = args } })
      end

      dap.configurations.c = {
        {
          name = "启动（带调试参数）",
          type = "codelldb",
          request = "launch",
          program = function()
            -- 每次都询问可执行文件路径，默认给 build 目录
            return vim.fn.input("可执行文件路径: ", vim.fn.getcwd() .. "/build/", "file")
          end,
          cwd = "${workspaceFolder}",
          stopOnEntry = false,
          args = {},
          runInTerminal = false,
        },
      }
      -- C++ 与 C 用同一套配置
      dap.configurations.cpp = dap.configurations.c

      -- ---------- 调试界面 ----------
      dapui.setup({
        icons = { expanded = "-", collapsed = "+", current_frame = ">" },
        layouts = {
          {
            elements = {
              { id = "scopes", size = 0.4 },
              { id = "breakpoints", size = 0.2 },
              { id = "stacks", size = 0.2 },
              { id = "watches", size = 0.2 },
            },
            size = 40,
            position = "left",
          },
          {
            elements = { { id = "repl", size = 0.6 }, { id = "console", size = 0.4 } },
            size = 12,
            position = "bottom",
          },
        },
      })

      require("nvim-dap-virtual-text").setup({
        commented = true, -- 变量值以注释形式显示在行末，避免和代码混淆
      })

      -- 调试开始时自动打开面板，结束时自动关闭
      dap.listeners.before.attach.dapui_config = function() dapui.open() end
      dap.listeners.before.launch.dapui_config = function() dapui.open() end
      dap.listeners.before.event_terminated.dapui_config = function() dapui.close() end
      dap.listeners.before.event_exited.dapui_config = function() dapui.close() end

      -- 断点标记
      vim.fn.sign_define("DapBreakpoint", { text = "B", texthl = "DiagnosticError", linehl = "", numhl = "" })
      vim.fn.sign_define("DapStopped", { text = ">", texthl = "DiagnosticWarn", linehl = "DapStoppedLine", numhl = "" })
    end,
  },
}