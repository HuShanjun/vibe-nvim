-- ============================================================================
-- 自动补全：nvim-cmp
-- ----------------------------------------------------------------------------
-- 目标：手感对齐 VSCode IntelliSense
--   * 输入时自动弹出候选（不需要按快捷键）
--   * 候选来自 LSP（clangd）、当前文件、路径、代码片段
--   * Tab 选中下一个、Enter 确认、Esc 关闭，和 VSCode 的补全习惯一致
--   * 函数补全会带上参数占位符，可以 Tab 在参数间跳转
-- ============================================================================

return {
  {
    "hrsh7th/nvim-cmp",
    event = { "InsertEnter", "CmdlineEnter" }, -- 进入插入模式或命令行才加载
    dependencies = {
      "hrsh7th/cmp-nvim-lsp",     -- LSP 补全源（clangd 的成员、函数、类型）
      "hrsh7th/cmp-buffer",       -- 当前缓冲区里的单词（临时写代码很有用）
      "hrsh7th/cmp-path",         -- 文件路径（#include 时方便）
      "hrsh7th/cmp-cmdline",      -- 命令行模式补全
      "L3MON4D3/LuaSnip",         -- 代码片段引擎
      "saadparwaiz1/cmp_luasnip", -- 让 cmp 能取到 Luasnip 的片段
      "rafamadriz/friendly-snippets", -- 常用片段集合（if/for/class 等）
    },
    config = function()
      local cmp = require("cmp")
      local luasnip = require("luasnip")

      -- 加载 friendly-snippets 提供的 VSCode 风格片段
      require("luasnip.loaders.from_vscode").lazy_load()

      -- 处理「Enter 确认」与「参数占位符跳转」的冲突：
      -- 如果当前行只是缩进、或正在片段占位符中，Enter 保持换行语义。
      local has_words_before = function()
        local line, col = unpack(vim.api.nvim_win_get_cursor(0))
        if col == 0 then return false end
        return vim.api.nvim_buf_get_lines(0, line - 1, line, true)[1]:sub(col, col):match("%s") == nil
      end

      cmp.setup({
        -- 片段展开
        snippet = {
          expand = function(args)
            luasnip.lsp_expand(args.body)
          end,
        },

        -- 候选项样式：带边框的浮动窗 + 详细文档
        window = {
          completion = cmp.config.window.bordered({ border = "rounded" }),
          documentation = cmp.config.window.bordered({ border = "rounded" }),
        },

        -- 候选排序：LSP 优先，片段次之，文件内单词在后
        sorting = {
          priority_weight = 2,
          comparators = {
            cmp.config.compare.offset,
            cmp.config.compare.exact,
            cmp.config.compare.score,
            cmp.config.compare.recently_used,
            cmp.config.compare.kind,
            cmp.config.compare.sort_text,
            cmp.config.compare.length,
            cmp.config.compare.order,
          },
        },

        -- 格式化候选项：用文字标注类型，不依赖 Nerd Font 图标
        formatting = {
          format = function(entry, item)
            local kind_text = {
              Text = "文字", Method = "方法", Function = "函数", Constructor = "构造",
              Field = "字段", Variable = "变量", Class = "类", Interface = "接口",
              Module = "模块", Unit = "单元", Value = "值", Enum = "枚举",
              Keyword = "关键字", Snippet = "片段", Color = "颜色", File = "文件",
              Reference = "引用", Folder = "目录", EnumMember = "枚举值",
              Constant = "常量", Struct = "结构体", Event = "事件", Operator = "运算符",
              TypeParameter = "类型参数",
            }
            item.kind = string.format("%s", kind_text[item.kind] or item.kind)
            -- 来源标注，方便判断是 LSP 还是缓存里的词
            item.menu = ({
              nvim_lsp = "[LSP]",
              luasnip = "[片段]",
              buffer = "[缓冲]",
              path = "[路径]",
              nvim_lua = "[Lua]",
            })[entry.source.name]
            return item
          end,
        },

        -- 按键映射
        mapping = cmp.mapping.preset.insert({
          ["<C-Space>"] = cmp.mapping.complete(),         -- 手动唤出补全（VSCode 的 Ctrl+Space）
          ["<C-e>"] = cmp.mapping.abort(),                -- 关闭菜单
          ["<CR>"] = cmp.mapping.confirm({ select = false }), -- 回车确认当前选中项

          -- Tab：有候选时选下一个；否则跳转片段占位符；否则插入缩进
          ["<Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.select_next_item()
            elseif luasnip.expand_or_locally_jumpable() then
              luasnip.expand_or_jump()
            elseif has_words_before() then
              cmp.complete()
            else
              fallback()
            end
          end, { "i", "s" }),

          ["<S-Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.select_prev_item()
            elseif luasnip.locally_jumpable(-1) then
              luasnip.jump(-1)
            else
              fallback()
            end
          end, { "i", "s" }),

          -- 上下选择：保持 VSCode 的 Ctrl+N / Ctrl+P 也行
          ["<C-n>"] = cmp.mapping.select_next_item(),
          ["<C-p>"] = cmp.mapping.select_prev_item(),
          -- 滚动文档窗口
          ["<C-d>"] = cmp.mapping.scroll_docs(4),
          ["<C-u>"] = cmp.mapping.scroll_docs(-4),
        }),

        sources = {
          { name = "nvim_lsp", priority = 100 }, -- LSP 永远最优先
          { name = "luasnip", priority = 90 },   -- 片段
          { name = "buffer", priority = 50, keyword_length = 3 }, -- 缓冲区单词
          { name = "path", priority = 40 },
        },

        -- 补全菜单的显示条件：输入至少 1 个字符就弹（VSCode 也是如此）
        completion = {
          keyword_length = 1,
          completeopt = "menu,menuone,noselect",
        },

        -- 实验特性：在补全菜单里直接显示函数签名
        experimental = { ghost_text = false }, -- ghost_text 会显示灰色预览文字，喜欢可改 true
      })

      -- 命令行模式补全：搜索时补缓冲区单词，: 命令补命令名与路径
      cmp.setup.cmdline({ "/", "?" }, {
        mapping = cmp.mapping.preset.cmdline(),
        sources = { { name = "buffer" } },
      })
      cmp.setup.cmdline(":", {
        mapping = cmp.mapping.preset.cmdline(),
        sources = { { name = "path" }, { name = "cmdline" } },
      })
    end,
  },
}