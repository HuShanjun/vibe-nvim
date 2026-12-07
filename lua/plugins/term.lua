-- ============================================================================
-- 集成终端：toggleterm
-- ----------------------------------------------------------------------------
-- 对应 VSCode 的 Ctrl+`。C/C++ 日常开发常常要「编译 → 看报错 → 改 → 再编译」，
-- 所以这里顺手封装了两个一键操作：
--   <Space>tb  编译（优先 cmake --build，其次 make / nmake，再次 clang++ / cl 单文件）
--   <Space>tr  运行上一次编译出的可执行文件（build/ 下最新产物）
-- ============================================================================

-- 记住「最后一次编辑的普通文件」。
-- 原因：终端的 on_open 触发时当前缓冲区已经是终端缓冲区，此时 % 展开得到的是
-- term://... 这种伪路径，拿去编译会报 "no such file or directory"，
-- 所以必须在进终端之前把文件名记下来。
-- 注意：这段要写在文件最外层（而不是插件的 config 里），否则插件懒加载之前
-- 的 BufEnter 事件收不到，第一次按键时会拿不到文件名。
local last_file = vim.api.nvim_buf_get_name(0) -- 用启动时的文件做初值
vim.api.nvim_create_autocmd("BufEnter", {
  callback = function(args)
    local name = vim.api.nvim_buf_get_name(args.buf)
    -- buftype == "" 表示普通文件缓冲区（排除终端、neo-tree、telescope 等）
    if name ~= "" and vim.bo[args.buf].buftype == "" then
      last_file = name
    end
  end,
})

return {
  {
    "akinsho/toggleterm.nvim",
    version = "*",
    keys = {
      { "<C-`>", "<Cmd>ToggleTerm<CR>", desc = "打开/关闭终端（VSCode Ctrl+`）" },
      { "<leader>tt", "<Cmd>ToggleTerm direction=float<CR>", desc = "终端：浮动" },
      { "<leader>th", "<Cmd>ToggleTerm direction=horizontal size=15<CR>", desc = "终端：底部" },
      { "<leader>tv", "<Cmd>ToggleTerm direction=vertical size=80<CR>", desc = "终端：右侧" },
      -- 终端模式下的退出键：<Esc> 回到普通模式（保持 Neovim 习惯）
      { "<Esc>", "<C-\\><C-n>", desc = "终端：退出到普通模式", ft = "toggleterm" },
      -- 下面两个键写在 keys 里的作用是「触发器」：不写在这里的话，
      -- 插件没加载时按 Space+t b 是没反应的（映射还没建立）。
      -- 按下去后先 lazy 加载本插件，随后的 config 会覆盖成真正的编译/运行函数。
      { "<leader>tb", function() require("toggleterm") end, desc = "编译工程（懒加载触发器）" },
      { "<leader>tr", function() require("toggleterm") end, desc = "运行程序（懒加载触发器）" },
    },
    opts = {
      size = 15,
      open_mapping = nil, -- 由上面的 keys 控制，不用插件默认的 <C-\>
      hide_numbers = true,
      shade_terminals = true,
      shading_factor = 2,
      start_in_insert = true,
      insert_mappings = true, -- 在终端里也能用 <Esc> 回到普通模式
      persist_size = true,
      direction = "float",
      close_on_exit = true,
      shell = vim.o.shell,
      float_opts = { border = "rounded", winblend = 0 },
      -- 普通模式下也允许用 <C-h/j/k/l> 跳到别的窗口
      on_open = function(term)
        vim.keymap.set("n", "<C-h>", "<Cmd>wincmd h<CR>", { buffer = term.bufnr })
        vim.keymap.set("n", "<C-j>", "<Cmd>wincmd j<CR>", { buffer = term.bufnr })
        vim.keymap.set("n", "<C-k>", "<Cmd>wincmd k<CR>", { buffer = term.bufnr })
        vim.keymap.set("n", "<C-l>", "<Cmd>wincmd l<CR>", { buffer = term.bufnr })
      end,
    },
    config = function(_, opts)
      require("toggleterm").setup(opts)

      -- 用 Terminal 模块创建可复用的终端实例（编号固定，方便重复打开同一会话）
      local Terminal = require("toggleterm.terminal").Terminal

      -- Windows 上默认 shell 是 cmd.exe：路径分隔符、可执行文件后缀（.exe）、
      -- 单文件编译命令（cl.exe）都和平常的 clang++ 不一样，这里统一分开处理。
      local is_windows = package.config:sub(1, 1) == "\\"
      local exe_ext = is_windows and ".exe" or "" -- Windows 可执行文件必须带 .exe

      -- 记住「最后一次编辑的普通文件」，逻辑在同文件顶部的 autocmd 里

      -- ---------- 编译 ----------
      local build = Terminal:new({
        cmd = nil, -- 每次打开时动态决定命令
        direction = "horizontal",
        size = 15,
        close_on_exit = false,
        dir = "git_dir",
        on_open = function(term)
          -- 判断工程类型，拼出最合适的编译命令
          local has = function(f)
            return vim.fn.filereadable(f) == 1 or vim.fn.isdirectory(f) == 1
          end
          local cmd
          if has("build") and (has("build/CMakeCache.txt") or has("CMakeCache.txt")) then
            cmd = "cmake --build build -j"
          elseif has("CMakeCache.txt") then
            cmd = "cmake --build . -j"
          elseif has("CMakeLists.txt") then
            -- 生成 compile_commands.json，clangd 靠它拿到准确的编译参数
            cmd = "cmake -S . -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON && cmake --build build -j"
          elseif has("Makefile") then
            -- Windows 上没有 make 就用 MSVC 自带的 nmake（需在「x64 Native Tools」环境里）
            cmd = is_windows and "nmake" or "make -j"
          else
            -- 用上面记下的 last_file，而不是 %（此时 % 是终端缓冲区）
            local file = last_file
            local stem = vim.fn.fnamemodify(last_file, ":t:r")
            if file == "" then
              cmd = "echo '没有可编译的文件'"
            elseif is_windows then
              -- Windows 上有两种常见编译环境，按 PATH 里实际有的编译器来选：
              --   1) cl.exe  —— Visual Studio 生成工具，在「x64 Native Tools 命令提示符」
              --      里会出现在 PATH；用 /Zi /W4 这类 MSVC 风格参数
              --   2) clang++ —— 装了 LLVM（scoop/winget 都行）时可用，参数与 macOS 一致
              if vim.fn.executable("cl") == 1 then
                -- MSVC 单文件编译：
                --   /nologo 去掉版权横幅、/std:c++17 标准、/EHsc 异常模型、
                --   /Zi 生成调试信息（配合 codelldb 用）、/W4 四级警告、
                --   /utf-8 源码按 UTF-8 解析（避免中文注释乱码）、
                --   /Fe: 输出 exe 路径、/Fo: 中间文件目录（统一丢进 build/，不污染源码目录）
                cmd = ('if not exist build mkdir build && cl /nologo /std:c++17 /EHsc /Zi /W4 /utf-8 "%s" /Fe:build\\%s.exe /Fo:build\\')
                  :format(file, stem)
              elseif vim.fn.executable("clang++") == 1 then
                cmd = ('if not exist build mkdir build && clang++ -std=c++17 -g -Wall -Wextra "%s" -o build\\%s.exe')
                  :format(file, stem)
              else
                cmd = "echo 未找到编译器：请安装 Visual Studio 生成工具（含 C++）或 LLVM"
              end
            else
              cmd = ("clang++ -std=c++17 -g -Wall -Wextra %s -o /tmp/%s.out"):format(file, stem)
            end
          end
          vim.api.nvim_win_set_buf(term.window, term.bufnr)
          term:send(cmd, true)
        end,
      })

      -- ---------- 运行 ----------
      local run = Terminal:new({
        direction = "horizontal",
        size = 15,
        close_on_exit = false,
        dir = "git_dir",
        on_open = function(term)
          -- 在 build/、out/ 下一两层里找「最近生成的可执行文件」
          local function find_executable()
            local best, best_time = nil, 0
            for _, pattern in ipairs({ "build/*", "build/*/*", "out/*", "out/*/*" }) do
              for _, f in ipairs(vim.fn.glob(pattern, false, true)) do
                local st = vim.uv.fs_stat(f)
                -- 判断是不是可执行文件：mac/Linux 看权限位 + 无扩展名；
                -- Windows 没有权限位，只看扩展名是不是 .exe
                local is_exe
                if is_windows then
                  is_exe = f:lower():match("%.exe$") ~= nil
                else
                  is_exe = vim.fn.executable(f) == 1 and not f:match("%.%w+$")
                end
                if st and st.type == "file" and is_exe and st.mtime.sec > best_time then
                  best, best_time = f, st.mtime.sec
                end
              end
            end
            return best
          end

          local exe = find_executable()
          local cmd
          if exe then
            -- Windows 的 cmd 能直接执行相对路径 build\demo.exe，不需要 ./
            cmd = is_windows and exe or ("./" .. exe)
          else
            -- 没找到产物时退回单文件编译的默认输出位置（同样用 last_file 取名字）
            local stem = vim.fn.fnamemodify(last_file, ":t:r")
            cmd = is_windows and ("build\\" .. stem .. exe_ext) or ("/tmp/" .. stem .. ".out")
          end
          vim.api.nvim_win_set_buf(term.window, term.bufnr)
          term:send(cmd, true)
        end,
      })

      vim.keymap.set("n", "<leader>tb", function()
        build:toggle()
      end, { desc = "编译工程（cmake/make/cl）" })
      vim.keymap.set("n", "<leader>tr", function()
        run:toggle()
      end, { desc = "运行可执行文件" })
    end,
  },
}