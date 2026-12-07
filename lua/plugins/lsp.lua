-- ============================================================================
-- LSP：语言服务器（C/C++ 用 clangd）
-- ----------------------------------------------------------------------------
-- 目标：智能提示「友好」——补全类型/成员/参数提示、跳转定义、查找引用、
--       重命名、实时诊断、内联提示（inlay hints），体验对标 VSCode + C/C++ 插件。
--
-- 关键前提：clangd 需要知道编译参数，按优先级读取
--   1. compile_commands.json （CMake 加 -DCMAKE_EXPORT_COMPILE_COMMANDS=ON 生成）
--   2. compile_flags.txt     （手写 -I/-D 参数，纯 Makefile 工程用）
--   3. .clangd 配置文件
-- 都没有时 clangd 会退化成「单文件模式」，只能靠头文件推断，效果打折。
--
-- 本文件包含三块：工具安装器（mason）、clangd 配置、LSP 通用键位与诊断样式。
-- ============================================================================

-- ---------------------------------------------------------------- 工具路径 --
-- mason 会把安装的二进制放到 ~/.local/share/nvim/mason/bin，
-- 前置进 PATH 后 clangd / clang-format 才能被 LSP 与格式化插件找到。
local mason_bin = vim.fn.stdpath("data") .. "/mason/bin"
-- PATH 的分隔符随平台变化：Windows 用分号，macOS/Linux 用冒号。
-- package.config 的第一行就是该平台的目录分隔符（Windows 为 \），
-- 用它判断比硬编码 vim.fn.has("win32") 更稳（WSL 里仍是 Posix 规则）。
local is_windows = package.config:sub(1, 1) == "\\"
local path_sep = is_windows and ";" or ":"
if vim.fn.isdirectory(mason_bin) == 1 and not vim.env.PATH:find(mason_bin, 1, true) then
  vim.env.PATH = mason_bin .. path_sep .. vim.env.PATH
end

-- ------------------------------------------------------ 选哪个 clangd 可执行 --
-- 背景（很重要，UE 工程踩过坑）：
--   Unreal 用 clang-cl 生成 SharedPCH，而 clangd 必须和生成 PCH 的 clang 版本
--   一致，否则 PCH 加载失败 —— 不会报"PCH 不兼容"，而是退化成把几万个引擎头
--   文件当场重新解析，然后吐出一堆假的语法错误（未知类型、宏粘贴失败…），
--   表现就是「代码提示不太智能」「满屏红线」。
--   实测：VS 18 的 clang-cl 是 22.1.3，scoop 装的 clangd 是 23.1.7，
--   用 23 解析 UE 文件报 20 个错误，用 VS 自带的 clangd 22 则是 0 个。
-- 策略：Windows 上优先用 Visual Studio 自带的那份 clangd（与 clang-cl 同版本），
--       找不到再退回 PATH 里的 clangd；也可以用环境变量 VIBE_CLANGD 强制指定。
local function resolve_clangd()
  if vim.env.VIBE_CLANGD and vim.fn.executable(vim.env.VIBE_CLANGD) == 1 then
    return vim.env.VIBE_CLANGD
  end
  if is_windows then
    local vswhere = (vim.env["ProgramFiles(x86)"] or "C:/Program Files (x86)")
      .. "/Microsoft Visual Studio/Installer/vswhere.exe"
    if vim.fn.filereadable(vswhere) == 1 then
      -- vswhere 在 Windows 上输出带 \r\n，必须 vim.trim 掉，否则拼出来的路径末尾多个回车，
      -- executable() 判定为 0，整个分支静默失效
      local vs = vim.trim(vim.fn.systemlist({ vswhere, "-latest", "-products", "*", "-property", "installationPath" })[1] or "")
      if vs and vs ~= "" then
        -- VS 自带 LLVM 的固定相对位置
        local candidate = vs .. "/VC/Tools/Llvm/x64/bin/clangd.exe"
        if vim.fn.executable(candidate) == 1 then
          return candidate
        end
      end
    end
  end
  return "clangd"
end
local clangd_bin = resolve_clangd()

return {
  -- ------------------------------------------------------------ 工具安装器 --
  -- 用法：:Mason 打开面板，回车安装；或 :MasonInstall clangd clang-format
  {
    "williamboman/mason.nvim",
    cmd = { "Mason", "MasonInstall", "MasonUninstall", "MasonUpdate", "MasonLog" },
    opts = {
      ui = { border = "rounded", icons = { package_installed = "✓", package_pending = "→", package_uninstalled = "✗" } },
    },
  },

  -- ------------------------------------------------------------ LSP 客户端 --
  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = { "hrsh7th/cmp-nvim-lsp" }, -- 提供补全能力声明，缺了它补全只剩关键字

    config = function()
      -- ---------- 把 cmp 的能力声明并入所有服务器 ----------
      -- capabilities 告诉服务器「客户端支持哪些特性」，服务器据此决定发什么数据。
      -- cmp_nvim_lsp.default_capabilities() 会启用 snippet、附加文本编辑等关键能力。
      local capabilities = require("cmp_nvim_lsp").default_capabilities()
      capabilities.textDocument.foldingRange = {
        dynamicRegistration = false,
        lineFoldingOnly = true, -- 只按整行折叠，配合 treesitter 折叠
      }

      vim.lsp.config("*", { capabilities = capabilities })

      -- ---------- C/C++（clangd）----------
      vim.lsp.config("clangd", {
        -- 用函数包一层：Windows 需要额外加参数，mac/Linux 不需要
        cmd = (function()
          local args = {
            clangd_bin,                      -- 见文件顶部 resolve_clangd()：优先 VS 自带的 clangd
            "--background-index",            -- 后台建立索引，跳转/引用才快（首次会吃 CPU）
            "--background-index-priority=normal",
            "--clang-tidy",                  -- 开启静态检查（常见 bug 与风格问题）
            "--header-insertion=never",      -- 补全时不自动 #include，避免改乱文件
            "--completion-style=detailed",   -- 补全带函数签名、返回类型、文档
            "--function-arg-placeholders",   -- 补全函数时给出参数占位符 foo(int a, int b)
            "--pch-storage=memory",          -- 预编译头放内存，大工程更快
            "--inlay-hints",                 -- 内联提示：auto 推导类型、参数名
            "--fallback-style=Google",       -- 没有 .clang-format 时的默认风格
            "--all-scopes-completion",       -- 补全包含其他作用域的符号
            "--header-insertion-decorators", -- 自动插入头文件时加注释说明来源
          }
          if is_windows then
            -- MSVC 的标准库头文件藏在 Visual Studio 目录下，clangd 默认找不到，
            -- 结果就是 #include <vector> 满屏红线。
            -- --query-driver 允许 clangd 去询问编译器（cl.exe / clang-cl）
            -- 由它自己上报系统头文件搜索路径，再据此解析标准库。
            table.insert(args, "--query-driver=**")
          end
          return args
        end)(),
        -- 从这些文件出现的位置向上寻找，作为工程根目录（决定索引范围）
        root_markers = {
          "compile_commands.json",
          "compile_flags.txt",
          ".clangd",
          ".git",
          "CMakeLists.txt",
          "Makefile",
        },
        init_options = {
          clangdFileStatus = true, -- 状态栏可显示 clangd 是否索引完成
          usePlaceholders = true,
        },
        filetypes = { "c", "cpp", "objc", "objcpp", "cuda", "proto" },
      })

      -- ---------- 其他常用服务器（按需启用）----------
      vim.lsp.config("lua_ls", {
        settings = {
          Lua = {
            runtime = { version = "LuaJIT" },
            diagnostics = { globals = { "vim" } }, -- 不把 vim 报成未定义全局
            workspace = { checkThirdParty = false },
            telemetry = { enable = false },
          },
        },
      })
      vim.lsp.config("bashls", {})

      vim.lsp.enable({ "clangd", "lua_ls", "bashls" })

      -- ---------- 诊断显示样式 ----------
      -- 目标：一眼看到错误，但不挡住代码。
      vim.diagnostic.config({
        virtual_text = {
          spacing = 2,
          prefix = "●",
          format = function(d)
            return (d.message or ""):gsub("\n", " ")
          end,
        },
        -- 只在当前行显示浮动诊断，鼠标停一会自动出现
        float = { border = "rounded", source = "if_many", header = "", prefix = "" },
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = "E",
            [vim.diagnostic.severity.WARN] = "W",
            [vim.diagnostic.severity.INFO] = "I",
            [vim.diagnostic.severity.HINT] = "H",
          },
          linehl = {},
          numhl = { [vim.diagnostic.severity.ERROR] = "DiagnosticSignError" },
        },
        underline = { severity = { min = vim.diagnostic.severity.WARN } }, -- 只给错误警告加下划线
        update_in_insert = false, -- 插入模式不刷新诊断，避免打字时闪烁
        severity_sort = true,
      })

      -- ---------- 附加快捷键（仅在该缓冲区有 LSP 时生效）----------
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("UserLspAttach", { clear = true }),
        desc = "LSP 附加后的缓冲区级键位",
        callback = function(ev)
          local function map(lhs, rhs, desc, mode)
            vim.keymap.set(mode or "n", lhs, rhs, { buffer = ev.buf, desc = "LSP: " .. desc })
          end

          local buf = ev.buf
          vim.keymap.set("n", "gd", "<Cmd>Telescope lsp_definitions<CR>", { buffer = buf, desc = "LSP: 跳转定义" })

          -- 跳转：定义 / 声明 / 实现 / 类型定义
          map("gD", vim.lsp.buf.declaration, "跳转声明")
          map("gi", function()
            vim.cmd("Telescope lsp_implementations")
          end, "跳转实现")
          map("<C-S-i>", function()
            vim.cmd("Telescope lsp_implementations")
          end, "跳转实现（VSCode Ctrl+Shift+I）")
          map("gr", function()
            vim.cmd("Telescope lsp_references")
          end, "查找引用")
          map("<S-F12>", function()
            vim.lsp.buf.type_definition()
          end, "跳转类型定义")

          -- 悬停文档：K 打开后可以滚动的浮动窗口；<C-k> 只显示签名
          map("K", vim.lsp.buf.hover, "悬浮文档")
          map("gl", function()
            vim.diagnostic.open_float({ border = "rounded", prefix = "" })
          end, "显示本行诊断详情")

          -- 代码编辑
          map("<leader>rn", vim.lsp.buf.rename, "重命名符号（工程级）")
          map("<F2>", vim.lsp.buf.rename, "重命名符号（VSCode F2）")
          map("<leader>ca", vim.lsp.buf.code_action, "代码操作 / 快速修复")
          map("<leader>cl", vim.lsp.codelens.run, "执行 CodeLens")
          map("<leader>cf", function()
            require("conform").format({ async = true, lsp_format = "fallback" })
          end, "格式化当前文件")
          map("<leader>cs", function()
            vim.lsp.buf.signature_help()
          end, "函数参数提示")
          map("<leader>ci", function()
            local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = buf })
            vim.lsp.inlay_hint.enable(not enabled, { bufnr = buf })
          end, "开关内联提示（inlay hints）")

          -- 工作区符号
          map("<leader>cw", function()
            vim.cmd("Telescope lsp_workspace_symbols")
          end, "工作区符号搜索")

          -- 打开 C/C++ 文件时默认开启内联提示（显示 auto 推导出的类型、函数参数名）
          local ft = vim.bo[buf].filetype
          if ft == "c" or ft == "cpp" or ft == "objc" or ft == "objcpp" or ft == "cuda" then
            pcall(vim.lsp.inlay_hint.enable, true, { bufnr = buf })
          end
        end,
      })

      -- ---------- 保存前阻止语法错误扩散（可选，默认关闭）----------
      -- clangd 的诊断已经足够及时，这里不再做额外的保存拦截，
      -- 如需「有错误就不许保存」，取消下面注释即可。
      -- vim.api.nvim_create_autocmd("BufWritePre", {
      --   callback = function()
      --     local diags = vim.diagnostic.get(0, { severity = vim.diagnostic.severity.ERROR })
      --     if #diags > 0 then
      --       vim.notify("存在语法错误，已取消保存", vim.log.levels.ERROR)
      --       return true -- 返回 true 阻止写入
      --     end
      --   end,
      -- })
    end,
  },
}