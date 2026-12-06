-- ============================================================================
-- 集成终端：toggleterm
-- ----------------------------------------------------------------------------
-- 对应 VSCode 的 Ctrl+`。C/C++ 日常开发常常要「编译 → 看报错 → 改 → 再编译」，
-- 所以这里顺手封装了两个一键操作：
--   <Space>tb  编译（优先 cmake --build，其次 make，再次 g++ 单文件）
--   <Space>tr  运行上一次编译出的可执行文件（build/ 下最新产物）
-- ============================================================================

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
            cmd = "cmake -S . -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON && cmake --build build -j"
          elseif has("Makefile") then
            cmd = "make -j"
          else
            local file = vim.fn.expand("%:p")
            cmd = ("clang++ -std=c++17 -g -Wall -Wextra %s -o /tmp/%s.out"):format(file, vim.fn.expand("%:t:r"))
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
          -- 在 build/、out/ 下一两层里找「最近生成的可执行文件」（无扩展名且可执行）
          local function find_executable()
            local best, best_time = nil, 0
            for _, pattern in ipairs({ "build/*", "build/*/*", "out/*", "out/*/*" }) do
              for _, f in ipairs(vim.fn.glob(pattern, false, true)) do
                local st = vim.uv.fs_stat(f)
                if
                  st
                  and st.type == "file"
                  and vim.fn.executable(f) == 1
                  and not f:match("%.%w+$") -- 排除 .o/.so/.txt 等带扩展名的文件
                  and st.mtime.sec > best_time
                then
                  best, best_time = f, st.mtime.sec
                end
              end
            end
            return best
          end

          local exe = find_executable()
          local cmd = exe and ("./" .. exe) or ("/tmp/" .. vim.fn.expand("%:t:r") .. ".out")
          vim.api.nvim_win_set_buf(term.window, term.bufnr)
          term:send(cmd, true)
        end,
      })

      vim.keymap.set("n", "<leader>tb", function() build:toggle() end, { desc = "编译工程（cmake/make/g++）" })
      vim.keymap.set("n", "<leader>tr", function() run:toggle() end, { desc = "运行可执行文件" })
    end,
  },
}