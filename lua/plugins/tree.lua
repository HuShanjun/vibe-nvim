-- ============================================================================
-- 右侧/左侧文件树：neo-tree
-- ----------------------------------------------------------------------------
-- 对应 VSCode 左侧「资源管理器」。支持鼠标点击、拖拽、重命名、删除、新建，
-- 并把 git 状态、诊断错误直接显示在文件名后面。
--
-- 快捷键（对齐 VSCode）：
--   <C-b>        显示/隐藏侧边栏（VSCode 的 Ctrl+B）
--   <C-S-e>      打开并聚焦资源管理器（VSCode 的 Ctrl+Shift+E）
--   <Space>e     同上（备用键，部分终端发不出 Ctrl+Shift）
-- ============================================================================

-- 过滤规则来自 config/ignore.lua：它会读项目里的 .vscode/settings.json，
-- 把 files.exclude / search.exclude 转成这里要的「名字」和「通配」两类。
-- 想改忽略列表，改 VSCode 的 settings.json 即可（然后 :VibeIgnoreReload），
-- 不用回来动这个文件。
local ignore = require("config.ignore")

-- 项目规则之外，文件树还要额外挡掉的（只影响显示，不影响搜索）
local EXTRA_NAMES = { ".git" }
local EXTRA_GLOBS = { "*.o", "*.obj", "*.a", "*.lib", "*.pdb", "*.ilk", "*.pyc" }

local function merge(base, extra)
  local set, list = {}, {}
  for _, v in ipairs(base) do
    if not set[v] then
      set[v] = true
      list[#list + 1] = v
    end
  end
  for _, v in ipairs(extra) do
    if not set[v] then
      set[v] = true
      list[#list + 1] = v
    end
  end
  return list
end

return {
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    cmd = "Neotree",
    dependencies = {
      "nvim-lua/plenary.nvim",   -- 通用工具函数库，多个插件共用
      "MunifTanjim/nui.nvim",    -- 浮窗/输入框组件
    },
    keys = {
      { "<C-b>", "<Cmd>Neotree toggle left<CR>", desc = "显示/隐藏侧边栏" },
      { "<C-S-e>", "<Cmd>Neotree focus left<CR>", desc = "聚焦资源管理器（Ctrl+Shift+E）" },
      { "<leader>e", "<Cmd>Neotree toggle left<CR>", desc = "显示/隐藏侧边栏（备用键）" },
      { "<leader>E", "<Cmd>Neotree reveal<CR>", desc = "在文件树中定位当前文件" },
    },
    opts = {
      close_if_last_window = true, -- 关掉最后一个内容窗口时连文件树一起关
      popup_border_style = "rounded",
      enable_git_status = true,
      enable_diagnostics = true,
      open_files_do_not_replace_types = { "terminal", "trouble", "qf" },
      -- 三个面板：文件系统 / 打开的缓冲区 / git 变更
      sources = { "filesystem", "buffers", "git_status" },
      source_selector = {
        winbar = true, -- 顶部用 tab 形式在三个面板间切换
        sources = {
          { source = "filesystem", display_name = " 文件 " },
          { source = "buffers", display_name = " 缓冲 " },
          { source = "git_status", display_name = " Git " },
        },
      },
      filesystem = {
        bind_to_cwd = false, -- 打开文件时不改变树的根目录，和 VSCode 行为一致
        follow_current_file = { enabled = true, leave_dirs_open = false },
        use_libuv_file_watcher = true, -- 外部改动文件时自动刷新
        hijack_netrw_behavior = "open_current",
        filtered_items = {
          visible = false,        -- false = 真正隐藏（等价 VSCode 的 files.exclude）
          hide_dotfiles = false,  -- 保留 .clangd / .clang-format / .gitignore 可见
          hide_gitignored = true, -- 自动隐藏 .gitignore 忽略的内容（build/ 等）
          hide_by_name = merge(ignore.names, EXTRA_NAMES),
          hide_by_pattern = merge(ignore.globs, EXTRA_GLOBS),
          never_show = { ".git", ".DS_Store" },
        },
      },
      window = {
        position = "left",
        width = 32,
        mappings = {
          -- 与 VSCode 资源管理器接近的操作
          ["<space>"] = "none", -- 空格留给 leader 键
          ["<CR>"] = "open",
          ["o"] = "open",
          ["s"] = "open_vsplit",     -- 分屏打开
          ["t"] = "open_tabnew",
          ["a"] = "add",             -- 新建文件/目录
          ["d"] = "delete",
          ["r"] = "rename",
          ["c"] = "copy",
          ["m"] = "move",
          ["H"] = "toggle_hidden",   -- 显示/隐藏被过滤的文件
          ["R"] = "refresh",
          ["q"] = "close_window",
        },
      },
      default_component_configs = {
        -- 未安装 Nerd Font，关闭图标，只用文字与符号表示
        icon = { enabled = false },
        indent = { indent_size = 2, with_expanders = true },
        git_status = {
          symbols = { added = "+", modified = "~", deleted = "-", renamed = ">", untracked = "?" },
        },
      },
    },
  },
}