-- ============================================================================
-- 编辑增强：自动配对括号
-- ----------------------------------------------------------------------------
-- VSCode 默认输入 ( [ { " 会自动补上右半边，这里用 nvim-autopairs 还原这个体验。
-- 注意：它不会和 nvim-cmp 抢回车——回车确认补全时会自动跳过右括号，不会多打一个。
-- ============================================================================

return {
  {
    "windwp/nvim-autopairs",
    event = { "InsertEnter" },
    opts = {
      check_ts = true, -- 借助 treesitter 判断语境，字符串里不自动补括号
      ts_config = {
        lua = { "string" },
        javascript = { "template_string" },
        c = { "string" },
        cpp = { "string" },
      },
      fast_wrap = {
        map = "<M-e>", -- Alt+E：用括号包裹已有内容
        chars = { "{", "[", "(", '"', "'", "<", ">" },
      },
      disable_filetype = { "TelescopePrompt", "spectre_panel", "toggleterm" },
    },
  },
}