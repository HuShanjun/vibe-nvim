-- ============================================================================
-- 忽略规则：文件树 / 搜索 与 VSCode 共用同一份排除配置
-- ----------------------------------------------------------------------------
-- 为什么单独抽一个模块：
--   VSCode 的「哪些文件不显示、不参与搜索」写在项目根 .vscode/settings.json 的
--   files.exclude 和 search.exclude 里。到了 nvim 如果另抄一份规则，两边很快会
--   不一致 —— VSCode 里 Intermediate 被隐藏，nvim 里却还能搜出几千个生成的头文件。
--   所以这里直接读 VSCode 的那两个字段，转换成各插件需要的形式：
--
--     VSCode 写法            用途                      转换结果
--     "**/Intermediate"      精确目录名                hide_by_name（neo-tree）
--     "**/*.sln*"            通配                      hide_by_pattern（neo-tree）
--     "**/Binaries"          按路径过滤搜索            lua_patterns（telescope 兜底）
--     以上全部               让搜索工具自己跳过        find_command（rg -g / fd --exclude）
--
-- 第五节是重点：Ctrl+P 的文件列表不是靠 Lua 过滤出来的，而是直接把这些规则
-- 变成 rg/fd 的命令行参数，遍历时就不进那些目录。
--
-- 查找方式：从当前工作目录往上找最近的 .vscode/settings.json，最多 8 层。
--           （所以从 trunk 打开、或从 client 子目录打开，都能拿到同一份配置）
--           找不到就用下面 DEFAULT_* 的兜底规则。
--
-- 生效时机：
--   1. 启动时自动加载一次（见文件末尾的 M.setup）
--   2. :VibeIgnoreReload 手动重读（改完 VSCode 配置不用重启 nvim）
--   3. 切换工作目录（:cd / :tcd）时自动重读
-- ============================================================================

local M = {}

-- ---------------------------------------------------------------------------
-- 一、兜底规则（项目里没有 VSCode 配置时使用）
-- ---------------------------------------------------------------------------
-- 这些是 C/C++ 工程的通用产物，占位大、搜起来噪音多，默认就挡掉
local DEFAULT_NAMES = { ".git", ".svn", ".hg", ".DS_Store", "Thumbs.db" }
local DEFAULT_GLOBS = {
  "*.o", "*.obj", "*.a", "*.lib", "*.so", "*.dylib", "*.dll",
  "*.pdb", "*.ilk", "*.pyc", "*.class", "__pycache__",
}

-- ---------------------------------------------------------------------------
-- 二、JSONC 预处理：VSCode 的 settings.json 允许注释和尾逗号
-- ---------------------------------------------------------------------------
-- 标准 JSON 解析器碰到 // 注释会直接报错，而 VSCode 默认就带注释，
-- 所以先扫一遍字符流：字符串内部的 // 不能当注释、/* */ 要整段丢掉。
local function strip_jsonc(text)
  local out, i, n = {}, 1, #text
  local in_string, escaped = false, false
  while i <= n do
    local ch = text:sub(i, i)
    if in_string then
      out[#out + 1] = ch
      if escaped then
        escaped = false
      elseif ch == "\\" then
        escaped = true
      elseif ch == '"' then
        in_string = false
      end
      i = i + 1
    elseif ch == '"' then
      in_string = true
      out[#out + 1] = ch
      i = i + 1
    elseif ch == "/" and text:sub(i + 1, i + 1) == "/" then
      local nl = text:find("\n", i, true)
      i = nl and nl or (n + 1) -- 跳到行尾，保留换行让报错行号仍然正确
    elseif ch == "/" and text:sub(i + 1, i + 1) == "*" then
      local close = text:find("*/", i + 2, true)
      i = close and (close + 2) or (n + 1)
    else
      out[#out + 1] = ch
      i = i + 1
    end
  end
  -- 尾逗号：{"a": 1,} / [1,] 都不合法
  return (table.concat(out):gsub(",(%s*[}%]])", "%1"))
end

-- 往上找 .vscode/settings.json，返回绝对路径或 nil
local function find_vscode_settings(start)
  local dir = start
  for _ = 1, 8 do
    local candidate = dir .. "/.vscode/settings.json"
    if vim.fn.filereadable(candidate) == 1 then
      return candidate
    end
    local parent = vim.fn.fnamemodify(dir, ":h")
    if parent == dir or parent == "" or parent == "." then
      break
    end
    dir = parent
  end
  return nil
end

-- 读 settings.json，只取 files.exclude / search.exclude 里值为 true 的键
local function read_vscode_excludes(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  if not ok then
    return {}
  end
  local okd, data = pcall(vim.json.decode, strip_jsonc(table.concat(lines, "\n")))
  if not okd or type(data) ~= "table" then
    vim.notify("忽略规则: 解析 " .. path .. " 失败，已回退默认规则", vim.log.levels.WARN)
    return {}
  end
  local keys, seen = {}, {}
  for _, field in ipairs({ "files.exclude", "search.exclude" }) do
    local block = data[field]
    if type(block) == "table" then
      for key, enabled in pairs(block) do
        -- 值为 false 表示「不排除」，这是 VSCode 支持的反向写法
        if enabled == true and not seen[key] then
          seen[key] = true
          keys[#keys + 1] = key
        end
      end
    end
  end
  return keys
end

-- ---------------------------------------------------------------------------
-- 三、把 VSCode 的 glob 转成插件认识的形式
-- ---------------------------------------------------------------------------
-- "**/Build/**" → "Build"：去掉前导 **/ 和尾部 /**，只留最后一段
-- （neo-tree 的过滤是按「名字」匹配的，本身不关心层级）
local function normalize_glob(key)
  local p = key:gsub("\\", "/")
  p = p:gsub("^%./", "")
  local before
  repeat
    before = p
    p = p:gsub("^%*%*/", "")
  until p == before
  p = p:gsub("/%*%*$", ""):gsub("/%*$", ""):gsub("/+$", "")
  return p:match("([^/]+)$") or p
end

-- 把一段 glob 转成 Lua 模式（给 telescope 的 file_ignore_patterns 用）
-- 只保留 * 和 ? 的通配语义，其余元字符全部转义
local function to_lua_pattern(segment)
  local s = segment:gsub("[%^%$%(%)%%%.%[%]%+%-%{%}]", "%%%0")
  s = s:gsub("%*", ".*"):gsub("%?", ".")
  return s
end

-- Windows 上文件搜索工具（rg / fd）吐出的是反斜杠路径 client\Intermediate\Build\...
-- 而 VSCode 的规则写成 **/Intermediate。模式里只写 "/" 在 %s 上永远匹配不上，
-- 结果就是 Ctrl+P 里照旧冒出几万个 Intermediate 下的文件。
-- 所以路径分隔符统一用字符类 [/\\] 同时兼容 / 和 \；
-- 再配合 ^ 和结尾边界，避免 "Build" 把 "PreBuild" 一起误伤。
local SEP = "[/\\]"

-- 一个名字可能指目录（Intermediate）也可能指文件（.DS_Store），
-- 且可能出现在顶层也可能嵌在深处，四种组合都生成
local function name_patterns(name)
  local p = to_lua_pattern(name)
  return {
    "^" .. p .. SEP, -- 顶层目录
    SEP .. p .. SEP, -- 嵌套目录
    "^" .. p .. "$", -- 顶层文件
    SEP .. p .. "$", -- 嵌套文件
  }
end

-- ---------------------------------------------------------------------------
-- 四、对外数据与加载
-- ---------------------------------------------------------------------------
-- names          : 精确名字列表      → neo-tree filtered_items.hide_by_name
-- globs          : vim 通配列表      → neo-tree filtered_items.hide_by_pattern
-- lua_patterns   : Lua 模式列表      → telescope file_ignore_patterns
-- rg_args        : ripgrep 参数      → live_grep 的 --glob 排除项
M.names = {}
M.globs = {}
M.lua_patterns = {}
M.rg_args = {}
M.source = nil -- 本次规则来自哪个 settings.json，方便排查

function M.load(start_dir)
  start_dir = start_dir or vim.fn.getcwd()
  local settings = find_vscode_settings(start_dir)
  local keys = settings and read_vscode_excludes(settings) or {}

  local name_set, glob_set, lua_set, lua_order = {}, {}, {}, {}
  local function add_name(v)
    if v ~= "" and not name_set[v] then
      name_set[v] = true
    end
  end
  local function add_glob(v)
    if v ~= "" and not glob_set[v] then
      glob_set[v] = true
    end
  end
  -- telescope 的模式要按顺序匹配，用数组保持稳定
  local function add_lua(v)
    if v ~= "" and not lua_set[v] then
      lua_set[v] = true
      lua_order[#lua_order + 1] = v
    end
  end

  for _, name in ipairs(DEFAULT_NAMES) do
    add_name(name)
    for _, pat in ipairs(name_patterns(name)) do
      add_lua(pat)
    end
  end
  for _, glob in ipairs(DEFAULT_GLOBS) do
    add_glob(glob)
    add_lua(to_lua_pattern(glob))
  end

  for _, key in ipairs(keys) do
    local seg = normalize_glob(key)
    if seg ~= "" then
      if seg:find("[%*%?%[]") then
        -- 带通配符的当模式处理，例如 **/*.sln* → *.sln*
        add_glob(seg)
        add_lua(to_lua_pattern(seg))
      else
        -- 纯名字当精确匹配，性能更好也不容易误伤
        add_name(seg)
        for _, pat in ipairs(name_patterns(seg)) do
          add_lua(pat)
        end
      end
    end
  end

  -- 汇总成插件要的数组
  M.names, M.globs = {}, {}
  for v in pairs(name_set) do
    M.names[#M.names + 1] = v
  end
  for v in pairs(glob_set) do
    M.globs[#M.globs + 1] = v
  end
  table.sort(M.names)
  table.sort(M.globs)
  M.lua_patterns = lua_order

  -- ripgrep 的排除参数：目录形式和文件形式各给一条（名字既可能是目录也可能是文件）
  M.rg_args = {}
  for _, name in ipairs(M.names) do
    M.rg_args[#M.rg_args + 1] = "--glob"
    M.rg_args[#M.rg_args + 1] = "!**/" .. name .. "/**"
    M.rg_args[#M.rg_args + 1] = "--glob"
    M.rg_args[#M.rg_args + 1] = "!**/" .. name
  end
  for _, glob in ipairs(M.globs) do
    M.rg_args[#M.rg_args + 1] = "--glob"
    M.rg_args[#M.rg_args + 1] = "!**/" .. glob
  end

  M.source = settings
  return M
end

-- ---------------------------------------------------------------------------
-- 五、把排除规则下推给文件搜索命令
-- ---------------------------------------------------------------------------
-- 为什么要这么做：UE 这种工程一个目录就有十万级文件（E:\vg1\trunk 实测 112033 个，
-- 其中 22577 个在 Intermediate/Saved/Binaries/Build 里，而且 trunk 根本不是 git 仓库，
-- 所以 .gitignore 帮不上忙）。只靠 telescope 在 Lua 里逐条匹配，
-- 一是慢，二是路径分隔符不对就整条失效。改让 rg/fd 在遍历时直接剪掉这些目录，
-- 结果是「根本不会产生这些条目」，又快又不会漏。
M.find_command = function()
  if vim.fn.executable("rg") == 1 then
    -- rg 的 glob 用 / 表示层级，与平台无关，不需要处理反斜杠
    local cmd = { "rg", "--files", "--color", "never" }
    for _, name in ipairs(M.names) do
      cmd[#cmd + 1] = "-g"
      cmd[#cmd + 1] = "!**/" .. name .. "/**"
      cmd[#cmd + 1] = "-g"
      cmd[#cmd + 1] = "!**/" .. name
    end
    for _, glob in ipairs(M.globs) do
      cmd[#cmd + 1] = "-g"
      cmd[#cmd + 1] = "!**/" .. glob
    end
    return cmd
  end

  if vim.fn.executable("fd") == 1 then
    -- fd 的 --exclude 只吃「名字/通配」，不含层级，所以直接传名字
    local cmd = { "fd", "--type", "f", "--color", "never" }
    for _, name in ipairs(M.names) do
      cmd[#cmd + 1] = "--exclude"
      cmd[#cmd + 1] = name
    end
    for _, glob in ipairs(M.globs) do
      cmd[#cmd + 1] = "--exclude"
      cmd[#cmd + 1] = glob
    end
    return cmd
  end

  -- 两个都没有就退回 telescope 自己挑（此时只剩 Lua 模式的兜底过滤）
  return nil
end

-- 把规则推给已经在跑的插件（启动时插件还没加载，这里全部 pcall 兜住）
function M.apply()
  -- telescope：全局默认值，所有文件类 picker 都会用
  local ok_cfg, telescope_cfg = pcall(require, "telescope.config")
  if ok_cfg then
    telescope_cfg.values.file_ignore_patterns = M.lua_patterns
  end

  -- neo-tree：状态里存着 filtered_items，改完刷新一次即可，不用重开窗口
  local ok_mgr, manager = pcall(require, "neo-tree.sources.manager")
  if ok_mgr then
    local ok_state, state = pcall(manager.get_state, "filesystem")
    if ok_state and state and state.filtered_items then
      state.filtered_items.hide_by_name = M.names
      state.filtered_items.hide_by_pattern = M.globs
      pcall(manager.refresh, "filesystem")
    end
  end
end

-- 重新读配置并生效，同时给个可读的提示（顺便把来源路径打出来，方便确认读的是哪份）
function M.reload()
  M.load()
  M.apply()
  local from = M.source and vim.fn.fnamemodify(M.source, ":~:.") or "内置默认规则"
  vim.notify(
    string.format("忽略规则已重载（%s）：%d 个名字 / %d 个通配", from, #M.names, #M.globs),
    vim.log.levels.INFO
  )
end

-- 启动入口：先读一次，注册命令和目录切换时的自动重载
function M.setup()
  M.load()
  vim.api.nvim_create_user_command("VibeIgnoreReload", function()
    M.reload()
  end, { desc = "重新读取 .vscode/settings.json 的排除规则" })

  -- 换项目目录时规则可能完全不同，自动重读
  vim.api.nvim_create_autocmd("DirChanged", {
    group = vim.api.nvim_create_augroup("VibeIgnoreDirChanged", { clear = true }),
    callback = function()
      M.load()
      M.apply()
    end,
  })
end

return M