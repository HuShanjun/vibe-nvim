-- ============================================================================
-- 配色主题：TokyoNight（为 C/C++ 做专项高亮强化）
-- ----------------------------------------------------------------------------
-- 为什么选 TokyoNight：
--   * 深色背景、低对比度但色阶清晰，长时间读代码眼睛不累
--   * 对 treesitter / LSP 高亮组支持完整，C/C++ 的类型、宏、函数能分开上色
--   * 自带 4 种风格（night / storm / moon / day），换口味只改一个字符
--
-- 这一份配置在默认主题之上额外强化了 C/C++ 的可读性：
--   * 结构体/类名加粗并染成青色 —— 一眼分辨「类型」和「变量」
--   * 宏定义染成橙色 —— 预处理代码不和大写常量混淆
--   * 函数名染色 —— 调用点更醒目
--   * 注释斜体 —— 视觉上后退，不抢代码的注意力
-- ============================================================================

return {
  {
    "folke/tokyonight.nvim",
    lazy = false,      -- 主题必须在启动时加载，不能懒加载
    priority = 1000,   -- 优先级最高，保证其他插件的默认配色不会覆盖它
    opts = {
      style = "night", -- 可选：night（默认深色）/ storm（偏灰）/ moon（偏蓝）/ day（浅色）
      transparent = false, -- 想要透明背景（配合桌面毛玻璃）改成 true
      terminal_colors = true,
      styles = {
        comments = { italic = true },
        keywords = { italic = false },
        functions = {},
        variables = {},
        types = { bold = true }, -- 类型名加粗，C/C++ 里用得最多
      },
      -- 针对具体高亮组的微调（vim.api.nvim_set_hl 的简化写法）
      on_highlights = function(hl, c)
        -- ---------- C/C++ 专项 ----------
        hl["@lsp.type.class"] = { fg = c.teal, bold = true }        -- class
        hl["@lsp.type.struct"] = { fg = c.teal, bold = true }       -- struct
        hl["@lsp.type.enum"] = { fg = c.teal, bold = true }         -- enum
        hl["@lsp.type.interface"] = { fg = c.teal }
        hl["@lsp.type.typeParameter"] = { fg = c.purple, italic = true } -- 模板参数 T
        hl["@lsp.type.macro"] = { fg = c.orange }                   -- #define 的宏
        hl["@lsp.type.function"] = { fg = c.blue }                  -- 函数声明/定义
        hl["@lsp.type.method"] = { fg = c.blue }
        hl["@lsp.type.namespace"] = { fg = c.cyan }
        hl["@lsp.typemod.variable.global"] = { fg = c.magenta, italic = true } -- 全局变量
        hl["@lsp.typemod.variable.static"] = { fg = c.magenta }
        hl["@lsp.typemod.function.static"] = { fg = c.blue, italic = true }

        -- 预处理指令（#include / #define / #pragma）
        hl["@keyword.directive"] = { fg = c.purple }
        hl["@keyword.directive.define"] = { fg = c.purple, bold = true }
        hl["@constant.macro"] = { fg = c.orange }

        -- 内置类型（int / float / size_t）用柔和色，避免满屏高饱和
        hl["@type.builtin"] = { fg = c.teal }
        hl["@type.builtin.c"] = { fg = c.teal }

        -- 指针与运算符保持默认亮度，只把 nullptr / true / false 强调出来
        hl["@constant.builtin"] = { fg = c.orange, bold = true }

        -- ---------- 编辑器界面 ----------
        hl["CursorLine"] = { bg = c.bg_highlight }
        hl["Visual"] = { bg = c.bg_visual }
        hl["LineNr"] = { fg = c.comment }
        hl["CursorLineNr"] = { fg = c.orange, bold = true }
        -- 行尾诊断文字给一层淡淡底色。
        -- 注意：这里必须用 util.blend 把颜色和背景按比例混合，
        -- 不能写成 c.error .. "18" 那种 8 位十六进制（#rrggbbaa）；
        -- nvim_set_hl 只认 #rrggbb，8 位色会被判为 Invalid highlight color 而报错。
        local util = require("tokyonight.util")
        hl["DiagnosticVirtualTextError"] = { bg = util.blend(c.error, 0.12, c.bg), fg = c.error }
        hl["DiagnosticVirtualTextWarn"] = { bg = util.blend(c.warning, 0.12, c.bg), fg = c.warning }
        hl["DiagnosticVirtualTextInfo"] = { bg = util.blend(c.info, 0.12, c.bg), fg = c.info }
        hl["DiagnosticVirtualTextHint"] = { bg = util.blend(c.hint, 0.12, c.bg), fg = c.hint }

        -- 补全菜单：选中项更柔和，避免刺眼
        hl["PmenuSel"] = { bg = c.bg_visual, bold = true }
        hl["Pmenu"] = { bg = c.bg_dark }
      end,
    },
    config = function(_, opts)
      require("tokyonight").setup(opts)
      vim.cmd.colorscheme("tokyonight")
    end,
  },
}