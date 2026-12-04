-- Waypoints: marks that remember *what* you marked, not just where.
--
--   * anchored with extmarks, so they follow edits; when a file changes on
--     disk they re-anchor by the line's text, then by the symbol's name
--   * labels are handed out for you (home row first)
--   * one list per project root + git branch, saved as JSON in stdpath("data")
--   * gutter letter, end-of-line hint, lualine counter, floating dock
--
-- Keys (see lua/plugins/waypoints.lua): m<Space> toggle, ' dock, ]' [' cycle,
-- <leader>fw picker.

local M = {}

local api = vim.api
local ns = api.nvim_create_namespace("waypoints")
local dock_ns = api.nvim_create_namespace("waypoints_dock")

-- j/k move in the dock, J/K reorder, r renames, x drops, q closes: never labels.
local LABELS = vim.split("asdfghlwetyuiopzcvbnm", "")

M.opts = {
  virt_text = true, -- "◆ a  symbol" at the end of the marked line
  sign_priority = 15,
}

local S = {
  list = {}, -- { key, file, line, text, sym, name?, stale?, moved? }
  cwd = nil,
  root = nil,
  branch = nil,
  head = nil, -- path of the HEAD file we watch for branch switches
  head_mtime = nil,
  by_id = {}, -- [buf] = { [extmark id] = wp }
  last = nil, -- index of the last waypoint jumped to (for cycling)
}

---------------------------------------------------------------------------
-- project / branch / storage
---------------------------------------------------------------------------

local function read_file(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return s
end

local function git_head(root)
  local git = root .. "/.git"
  local st = vim.uv.fs_stat(git)
  if not st then return nil end
  if st.type == "file" then -- worktree / submodule: "gitdir: <path>"
    local dir = (read_file(git) or ""):match("gitdir:%s*(%S+)")
    if not dir then return nil end
    if not dir:match("^/") then dir = root .. "/" .. dir end
    git = dir
  end
  return git .. "/HEAD"
end

local function read_branch(head)
  local s = head and read_file(head)
  if not s then return "_" end
  return s:match("ref: refs/heads/(%S+)") or s:sub(1, 12) -- detached: short sha
end

local function store_path()
  local dir = vim.fn.stdpath("data") .. "/waypoints"
  vim.fn.mkdir(dir, "p")
  local id = (S.root .. "@" .. S.branch):gsub("[/\\:]", "%%")
  return dir .. "/" .. id .. ".json"
end


---------------------------------------------------------------------------
-- helpers
---------------------------------------------------------------------------

local function norm(path) return vim.fs.normalize(vim.fn.fnamemodify(path, ":p")) end
local function trim(s) return (s or ""):gsub("^%s+", ""):gsub("%s+$", "") end

local function buf_file(buf)
  local name = api.nvim_buf_get_name(buf)
  if name == "" or vim.bo[buf].buftype ~= "" then return nil end
  return norm(name)
end

local function line_text(buf, row) -- row is 1-based
  return api.nvim_buf_get_lines(buf, row - 1, row, false)[1] or ""
end

local function label_of(wp) return wp.name or wp.sym end

-- Name of the code symbol around a line, via treesitter; falls back to the
-- line's own text.
local FN_TYPES = { "function", "method", "arrow", "lambda", "closure" }
local DEF_TYPES = { "class", "struct", "interface", "impl", "trait", "enum", "module", "type_alias" }

local function matches(t, list)
  for _, p in ipairs(list) do
    if t:find(p, 1, true) then return true end
  end
end

local function symbol_at(buf, row)
  local text = line_text(buf, row)
  local col = (text:find("%S") or 1) - 1
  local ok, node = pcall(vim.treesitter.get_node, { bufnr = buf, pos = { row - 1, col }, ignore_injections = false })
  while ok and node do
    local t = node:type()
    -- `foo()`, `obj:method` are uses, not definitions
    if t:find("call", 1, true) or (t:find("expression", 1, true) and not t:find("^function") and not t:find("lambda") and not t:find("closure")) then
      t = ""
    end
    local is_fn, is_def = matches(t, FN_TYPES), matches(t, DEF_TYPES)
    if is_fn or is_def then
      local name = node:field("name")[1]
      -- anonymous: `const foo = () => {}`, `M.foo = function() end`,
      -- `router.post("/x", function() end)`: take the name from up to 3 parents
      local p = node:parent()
      for _ = 1, 3 do
        if name or not p then break end
        name = p:field("name")[1] or p:field("left")[1] or p:field("key")[1]
        if not name and p:type():find("assignment") then name = p:named_child(0) end
        p = p:parent()
      end
      if name then
        local s = vim.treesitter.get_node_text(name, buf):gsub("%s+", " ")
        if #s <= 60 then return is_fn and (s .. "()") or s end
      end
    end
    node = node:parent()
  end
  local s = trim(text)
  return #s > 48 and (s:sub(1, 47) .. "…") or (s ~= "" and s or ("line " .. row))
end

---------------------------------------------------------------------------
-- extmarks
---------------------------------------------------------------------------

local function mark_opts(wp)
  local o = {
    sign_text = wp.key,
    sign_hl_group = "WaypointSign",
    priority = M.opts.sign_priority,
    invalidate = true,
    undo_restore = true,
  }
  if M.opts.virt_text then
    o.virt_text = { { "  ◆ " .. wp.key .. "  " .. label_of(wp), "WaypointVirt" } }
    o.virt_text_pos = "eol"
  end
  return o
end

local function place(buf, wp)
  local n = api.nvim_buf_line_count(buf)
  wp.line = math.max(1, math.min(wp.line, n))
  local o = mark_opts(wp)
  if wp._buf == buf and wp._id then o.id = wp._id end
  local id = api.nvim_buf_set_extmark(buf, ns, wp.line - 1, 0, o)
  wp._buf, wp._id = buf, id
  S.by_id[buf] = S.by_id[buf] or {}
  S.by_id[buf][id] = wp
end

local function unplace(wp)
  if wp._buf and api.nvim_buf_is_valid(wp._buf) then
    pcall(api.nvim_buf_del_extmark, wp._buf, ns, wp._id)
    if S.by_id[wp._buf] then S.by_id[wp._buf][wp._id] = nil end
  end
  wp._buf, wp._id = nil, nil
end

-- Read live positions back from the extmarks.
local function sync(buf)
  for _, wp in ipairs(S.list) do
    if wp._buf and (buf == nil or wp._buf == buf) and api.nvim_buf_is_valid(wp._buf) then
      local pos = api.nvim_buf_get_extmark_by_id(wp._buf, ns, wp._id, { details = true })
      if pos[1] then
        wp.line = pos[1] + 1
        wp.stale = pos[3] and pos[3].invalid or nil
        if not wp.stale then wp.text = trim(line_text(wp._buf, wp.line)) end
      end
    end
  end
end

-- Find where a waypoint lives now: same line, else the nearest line with the
-- same text, else the nearest line mentioning the symbol.
local function reanchor(buf, wp)
  local lines = api.nvim_buf_get_lines(buf, 0, -1, false)
  local n = #lines
  local L = math.max(1, math.min(wp.line, n))
  if not wp.text or trim(lines[L]) == wp.text then return end

  local function nearest(pred)
    for d = 0, n do
      for _, r in ipairs({ L - d, L + d }) do
        if r >= 1 and r <= n and pred(lines[r]) then return r end
      end
    end
  end

  local r = wp.text ~= "" and nearest(function(l) return trim(l) == wp.text end)
  if not r and wp.sym then
    local bare = wp.sym:gsub("%(%)$", ""):match("[%w_]+$")
    if bare and #bare > 2 then
      local pat = "%f[%w_]" .. vim.pesc(bare) .. "%f[^%w_]"
      r = nearest(function(l) return l:find(pat) ~= nil end)
    end
  end
  if r then
    wp.line, wp.moved, wp.stale = r, (r ~= wp.line) or nil, nil
  else
    wp.line, wp.stale = L, true
  end
end

local function attach(buf)
  local file = buf_file(buf)
  if not file or not api.nvim_buf_is_loaded(buf) then return end
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  S.by_id[buf] = {}
  for _, wp in ipairs(S.list) do
    if wp.file == file then
      if wp._buf == buf then wp._id = nil end
      reanchor(buf, wp)
      place(buf, wp)
    end
  end
end

local function attach_all()
  for _, buf in ipairs(api.nvim_list_bufs()) do
    attach(buf)
  end
end

---------------------------------------------------------------------------
-- load / save
---------------------------------------------------------------------------

function M.save()
  if not S.root then return end
  sync()
  local out = {}
  for _, wp in ipairs(S.list) do
    out[#out + 1] = { key = wp.key, file = wp.file, line = wp.line, text = wp.text, sym = wp.sym, name = wp.name }
  end
  local path = store_path()
  if #out == 0 then
    os.remove(path)
    return
  end
  local f = io.open(path, "w")
  if f then
    f:write(vim.json.encode({ v = 1, list = out }))
    f:close()
  end
end

local function load()
  for _, wp in ipairs(S.list) do
    unplace(wp)
  end
  S.list, S.last = {}, nil
  local s = read_file(store_path())
  local ok, data = pcall(vim.json.decode, s or "")
  if ok and type(data) == "table" and type(data.list) == "table" then
    S.list = data.list
  end
  attach_all()
end

local function mtime(path)
  local st = path and vim.uv.fs_stat(path)
  return st and (st.mtime.sec .. "." .. st.mtime.nsec)
end

-- The project is the git repo of the cwd (or the cwd itself). Switch lists
-- when it or the branch changes. Usually costs one stat of .git/HEAD.
local function check_context()
  local cwd = vim.uv.cwd()
  if cwd == S.cwd and mtime(S.head) == S.head_mtime then return end
  local git = vim.fs.find(".git", { upward = true, path = cwd, limit = 1 })[1]
  local root = git and vim.fs.dirname(git) or cwd
  local head = git_head(root)
  local branch = read_branch(head)
  S.cwd, S.head_mtime = cwd, mtime(head)
  if root == S.root and branch == S.branch then
    S.head = head
    return
  end
  if S.root then M.save() end
  S.root, S.head, S.branch = root, head, branch
  load()
end

---------------------------------------------------------------------------
-- actions
---------------------------------------------------------------------------

local function wp_at(buf, row)
  if buf == 0 then buf = api.nvim_get_current_buf() end
  for _, m in ipairs(api.nvim_buf_get_extmarks(buf, ns, { row - 1, 0 }, { row - 1, -1 }, {})) do
    local wp = S.by_id[buf] and S.by_id[buf][m[1]]
    if wp then return wp end
  end
end

local function index_of(wp)
  for i, w in ipairs(S.list) do
    if w == wp then return i end
  end
end

local function free_label()
  local used = {}
  for _, wp in ipairs(S.list) do
    used[wp.key] = true
  end
  for _, k in ipairs(LABELS) do
    if not used[k] then return k end
  end
end

function M.toggle()
  check_context()
  local buf, row = api.nvim_get_current_buf(), api.nvim_win_get_cursor(0)[1]
  local file = buf_file(buf)
  if not file then return vim.notify("Waypoints: not a file buffer", vim.log.levels.WARN) end

  local wp = wp_at(buf, row)
  if wp then
    unplace(wp)
    table.remove(S.list, index_of(wp))
    vim.notify("◆ removed " .. wp.key, vim.log.levels.INFO, { title = "Waypoints" })
  else
    local key = free_label()
    if not key then return vim.notify("Waypoints: all labels used", vim.log.levels.WARN) end
    wp = { key = key, file = file, line = row, text = trim(line_text(buf, row)), sym = symbol_at(buf, row) }
    table.insert(S.list, wp)
    place(buf, wp)
    vim.notify("◆ " .. key .. "  " .. wp.sym, vim.log.levels.INFO, { title = "Waypoints" })
  end
  M.save()
end

function M.jump(wp)
  if not wp then return end
  sync()
  vim.cmd("normal! m'") -- keep <C-o> working
  if buf_file(0) ~= wp.file then
    if not vim.uv.fs_stat(wp.file) then
      return vim.notify("Waypoints: " .. wp.file .. " is gone", vim.log.levels.WARN)
    end
    vim.cmd.edit(vim.fn.fnameescape(wp.file))
  end
  if wp._buf ~= api.nvim_get_current_buf() then attach(api.nvim_get_current_buf()) end
  local line = math.min(wp.line, api.nvim_buf_line_count(0))
  api.nvim_win_set_cursor(0, { line, 0 })
  vim.cmd("normal! ^zv")
  wp.moved = nil
  S.last = index_of(wp)
end

function M.cycle(dir)
  check_context()
  local n = #S.list
  if n == 0 then return vim.notify("Waypoints: none yet, drop one with m<Space>", vim.log.levels.INFO) end
  sync()
  local here = wp_at(0, api.nvim_win_get_cursor(0)[1])
  local i = (here and index_of(here)) or S.last or (dir > 0 and 0 or 1)
  M.jump(S.list[(i - 1 + dir) % n + 1])
end

function M.rename(wp)
  vim.ui.input({ prompt = "Waypoint " .. wp.key .. ": ", default = label_of(wp) }, function(s)
    if s == nil then return end
    s = trim(s)
    wp.name = (s ~= "" and s ~= wp.sym) and s or nil
    if wp._buf and api.nvim_buf_is_valid(wp._buf) then place(wp._buf, wp) end
    M.save()
  end)
end

function M.clear()
  check_context()
  for _, wp in ipairs(S.list) do
    unplace(wp)
  end
  S.list = {}
  M.save()
end

---------------------------------------------------------------------------
-- dock
---------------------------------------------------------------------------

local dock = { win = nil, buf = nil }

local function close_dock()
  if dock.win and api.nvim_win_is_valid(dock.win) then api.nvim_win_close(dock.win, true) end
  dock.win = nil
end

local function relpath(file)
  local r = S.root and vim.fs.relpath and vim.fs.relpath(S.root, file)
  return r or vim.fn.fnamemodify(file, ":~:.")
end

local function render_dock(cursor_idx)
  local buf = dock.buf
  local rows, hls = {}, {}
  local wsym, wpath = 0, 0
  local items = {}
  for _, wp in ipairs(S.list) do
    local it = { wp = wp, sym = label_of(wp), path = relpath(wp.file) .. ":" .. wp.line }
    it.tag = wp.stale and "stale" or (wp.moved and "re-anchored") or ""
    wsym = math.max(wsym, api.nvim_strwidth(it.sym))
    wpath = math.max(wpath, api.nvim_strwidth(it.path))
    items[#items + 1] = it
  end
  wsym = math.min(wsym, 40)
  for i, it in ipairs(items) do
    local sym = it.sym
    if api.nvim_strwidth(sym) > wsym then sym = vim.fn.strcharpart(sym, 0, wsym - 1) .. "…" end
    local pad = (" "):rep(wsym - api.nvim_strwidth(sym))
    local line = "  " .. it.wp.key .. "   " .. sym .. pad .. "   " .. it.path
    local path_col = #line - #it.path
    if it.tag ~= "" then line = line .. "  " .. it.tag end
    rows[i] = line .. " "
    hls[#hls + 1] = { i - 1, 1, 4, "WaypointKey" }
    hls[#hls + 1] = { i - 1, path_col, path_col + #it.path, "WaypointPath" }
    if it.tag ~= "" then hls[#hls + 1] = { i - 1, #line - #it.tag, #line, "WaypointTag" } end
  end
  if #rows == 0 then rows = { "  No waypoints yet. Press m<Space> on a line to drop one.  " } end

  vim.bo[buf].modifiable = true
  api.nvim_buf_set_lines(buf, 0, -1, false, rows)
  vim.bo[buf].modifiable = false
  api.nvim_buf_clear_namespace(buf, dock_ns, 0, -1)
  for _, h in ipairs(hls) do
    api.nvim_buf_set_extmark(buf, dock_ns, h[1], h[2], { end_col = h[3], hl_group = h[4] })
  end
  if #items == 0 then api.nvim_buf_set_extmark(buf, dock_ns, 0, 0, { end_col = #rows[1], hl_group = "Comment" }) end

  local width = 0
  for _, r in ipairs(rows) do
    width = math.max(width, api.nvim_strwidth(r))
  end
  local footer = " ⏎/letter jump · x drop · r rename · J/K move · q close "
  width = math.max(width, api.nvim_strwidth(footer) + 2, 44)
  width = math.min(width, vim.o.columns - 4)
  local height = math.min(#rows, vim.o.lines - 6)
  local title = " ◆ Waypoints · " .. vim.fs.basename(S.root) .. "  " .. S.branch .. " "
  local cfg = {
    relative = "editor",
    width = width,
    height = height,
    row = 1,
    col = vim.o.columns - width - 3,
    border = "rounded",
    title = { { title, "WaypointTitle" } },
    title_pos = "left",
    footer = { { footer, "WaypointPath" } },
    footer_pos = "right",
    style = "minimal",
  }
  if dock.win and api.nvim_win_is_valid(dock.win) then
    api.nvim_win_set_config(dock.win, cfg)
  else
    cfg.noautocmd = true
    dock.win = api.nvim_open_win(buf, true, cfg)
    vim.wo[dock.win].cursorline = true
    vim.wo[dock.win].winhighlight = "NormalFloat:WaypointNormal,FloatBorder:WaypointBorder,CursorLine:WaypointCursor"
  end
  if #items > 0 then api.nvim_win_set_cursor(dock.win, { math.max(1, math.min(cursor_idx or 1, #items)), 0 }) end
end

function M.dock()
  check_context()
  if dock.win and api.nvim_win_is_valid(dock.win) then return close_dock() end
  sync()

  -- start the cursor on the waypoint nearest to where we are
  local file, row = buf_file(0), api.nvim_win_get_cursor(0)[1]
  local start, best = S.last, math.huge
  for i, wp in ipairs(S.list) do
    if wp.file == file and math.abs(wp.line - row) < best then
      start, best = i, math.abs(wp.line - row)
    end
  end

  if not (dock.buf and api.nvim_buf_is_valid(dock.buf)) then
    dock.buf = api.nvim_create_buf(false, true)
    vim.bo[dock.buf].bufhidden = "hide"
    vim.bo[dock.buf].filetype = "waypoints"
    local b = dock.buf
    local function cur()
      return S.list[api.nvim_win_get_cursor(0)[1]]
    end
    local function map(lhs, fn) vim.keymap.set("n", lhs, fn, { buffer = b, nowait = true, silent = true }) end
    local function go(wp)
      close_dock()
      M.jump(wp)
    end
    for _, k in ipairs(LABELS) do
      map(k, function()
        for _, wp in ipairs(S.list) do
          if wp.key == k then return go(wp) end
        end
      end)
    end
    map("<CR>", function() go(cur()) end)
    for _, k in ipairs({ "q", "<Esc>", "'" }) do
      map(k, close_dock)
    end
    map("x", function()
      local i = api.nvim_win_get_cursor(0)[1]
      local wp = S.list[i]
      if not wp then return end
      unplace(wp)
      table.remove(S.list, i)
      M.save()
      render_dock(i)
    end)
    map("r", function()
      local wp, i = cur(), api.nvim_win_get_cursor(0)[1]
      if not wp then return end
      close_dock()
      M.rename(wp)
      vim.schedule(function()
        if not dock.win then
          M.dock()
          pcall(api.nvim_win_set_cursor, dock.win, { i, 0 })
        end
      end)
    end)
    local function move(d)
      local i = api.nvim_win_get_cursor(0)[1]
      local j = i + d
      if not S.list[i] or not S.list[j] then return end
      S.list[i], S.list[j] = S.list[j], S.list[i]
      M.save()
      render_dock(j)
    end
    map("J", function() move(1) end)
    map("K", function() move(-1) end)
    api.nvim_create_autocmd("WinLeave", { buffer = b, callback = close_dock })
  end
  render_dock(start)
end

---------------------------------------------------------------------------
-- picker / statusline
---------------------------------------------------------------------------

function M.pick()
  check_context()
  sync()
  local items = {}
  for i, wp in ipairs(S.list) do
    items[#items + 1] = {
      idx = i,
      wp = wp,
      file = wp.file,
      pos = { wp.line, 0 },
      text = wp.key .. " " .. label_of(wp) .. " " .. relpath(wp.file),
    }
  end
  Snacks.picker.pick({
    title = "Waypoints",
    items = items,
    format = function(item)
      return {
        { " " .. item.wp.key .. " ", "WaypointKey" },
        { "  " },
        { label_of(item.wp) },
        { "  " .. relpath(item.wp.file) .. ":" .. item.wp.line, "WaypointPath" },
      }
    end,
    preview = "file",
    confirm = function(picker, item)
      picker:close()
      if item then M.jump(item.wp) end
    end,
  })
end

-- For lualine: "◆ a · 2/5" on a waypoint line, "◆ 5" elsewhere.
function M.status()
  local n = #S.list
  if n == 0 or vim.bo.buftype ~= "" then return "" end
  local wp = wp_at(0, api.nvim_win_get_cursor(0)[1])
  if wp then return "◆ " .. wp.key .. " · " .. (index_of(wp) or "?") .. "/" .. n end
  return "◆ " .. n
end

---------------------------------------------------------------------------
-- setup
---------------------------------------------------------------------------

local function highlights()
  local function get(name, attr)
    local h = api.nvim_get_hl(0, { name = name, link = false })
    return h[attr]
  end
  local accent = get("Special", "fg") or get("Function", "fg")
  local bg = get("Normal", "bg")
  local float = get("NormalFloat", "bg") or bg
  local set = function(n, v)
    v.default = true
    api.nvim_set_hl(0, n, v)
  end
  set("WaypointSign", { fg = accent, bold = true })
  set("WaypointVirt", { link = "Comment" })
  set("WaypointKey", { fg = bg or 0, bg = accent, bold = true })
  set("WaypointPath", { link = "Comment" })
  set("WaypointTag", { link = "DiagnosticWarn" })
  set("WaypointTitle", { fg = accent, bg = float, bold = true })
  set("WaypointNormal", { link = "NormalFloat" })
  set("WaypointBorder", { link = "FloatBorder" })
  set("WaypointCursor", { link = "Visual" })
end

function M.setup(opts)
  if M._setup then return end
  M._setup = true
  M.opts = vim.tbl_deep_extend("force", M.opts, opts or {})
  highlights()

  local g = api.nvim_create_augroup("waypoints", { clear = true })
  api.nvim_create_autocmd("ColorScheme", { group = g, callback = highlights })
  api.nvim_create_autocmd({ "BufEnter", "FocusGained", "DirChanged" }, {
    group = g,
    callback = function() check_context() end,
  })
  api.nvim_create_autocmd("BufReadPost", { -- also fires when a changed file is reloaded
    group = g,
    callback = function(ev) attach(ev.buf) end,
  })
  api.nvim_create_autocmd({ "BufReadPre", "FileChangedShell" }, { -- remember positions before a reload
    group = g,
    callback = function(ev) sync(ev.buf) end,
  })
  api.nvim_create_autocmd("BufUnload", {
    group = g,
    callback = function(ev)
      sync(ev.buf)
      for _, wp in ipairs(S.list) do
        if wp._buf == ev.buf then wp._buf, wp._id = nil, nil end
      end
      S.by_id[ev.buf] = nil
    end,
  })
  api.nvim_create_autocmd({ "BufWritePost", "VimLeavePre" }, { group = g, callback = function() M.save() end })

  api.nvim_create_user_command("Waypoints", function() M.dock() end, { desc = "Open the waypoint dock" })
  api.nvim_create_user_command("WaypointsClear", function() M.clear() end, { desc = "Drop every waypoint in this project/branch" })

  check_context()
end

return M
