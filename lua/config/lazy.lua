-- ============================================================================
-- lazy.nvim 引导 + 全局配置
-- ----------------------------------------------------------------------------
-- lazy.nvim 是目前 Neovim 生态事实上的标准插件管理器：
--   * 自动克隆自身（下面这段 bootstrap 逻辑）
--   * 支持懒加载（按事件/命令/按键触发），冷启动快
--   * 自带 UI，命令 :Lazy 查看/更新/清理插件
-- ============================================================================

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"

-- 首次启动时如果 lazy.nvim 不存在，就用 git 克隆一份到数据目录。
-- --filter=blob:none 表示只拉取元数据、按需下载文件，速度更快、占用更小。
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
end

-- 把 lazy.nvim 加进 runtimepath，这样后续才能 require("lazy")
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  -- 插件清单：lua/plugins/ 下每个文件返回一个插件列表，自动被收集
  spec = {
    { import = "plugins" },
  },

  -- 安装插件时先用的配色，避免加载插件期间白屏闪烁
  install = { colorscheme = { "tokyonight", "habamax" } },

  -- 不要自动检查更新，避免每次启动发网络请求造成卡顿（手动 :Lazy update 即可）
  checker = { enabled = false, notify = false },

  -- 修改插件配置时不要弹提示
  change_detection = { notify = false },

  ui = {
    -- 没有安装 Nerd Font 也能看懂的边框
    border = "rounded",
  },

  performance = {
    rtp = {
      -- 关闭用不到的内置插件，减少启动时的 runtimepath 扫描
      disabled_plugins = {
        "gzip",
        "netrwPlugin", -- 用 neo-tree 代替内置文件树
        "tarPlugin",
        "tohtml",
        "tutor",
        "zipPlugin",
      },
    },
  },
})