; ============================================================================
; 覆盖 nvim-treesitter(master) 自带的 markdown 注入查询
; ----------------------------------------------------------------------------
; 原因：master 分支的这份查询用的是自定义指令 `#set-lang-from-info-string!`，
;       在 Neovim 0.12 上会让注入内容的 range 计算拿到一个非节点对象，
;       打开带代码块的 md 文件直接报
;       "attempt to call method 'range' (a nil value)"（装饰提供者 start 报错）。
; 做法：改用 Neovim 0.12 原生支持的 `@injection.language` 捕获写法，
;       语义完全一致（fenced code block 的语言取自 info_string），只是不依赖插件指令。
; 位置：放在配置目录的 queries/ 下，按 runtimepath 顺序会优先于插件自带的同名文件。
; ============================================================================

(fenced_code_block
  (info_string
    (language) @injection.language)
  (code_fence_content) @injection.content)

((html_block) @injection.content
  (#set! injection.language "html")
  (#set! injection.combined)
  (#set! injection.include-children))

((minus_metadata) @injection.content
  (#set! injection.language "yaml")
  (#offset! @injection.content 1 0 -1 0)
  (#set! injection.include-children))

((plus_metadata) @injection.content
  (#set! injection.language "toml")
  (#offset! @injection.content 1 0 -1 0)
  (#set! injection.include-children))

([
  (inline)
  (pipe_table_cell)
] @injection.content
  (#set! injection.language "markdown_inline"))