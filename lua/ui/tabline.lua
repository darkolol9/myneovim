-- A flat tabline of open buffers: the current file is "cut out" of a darker
-- strip in the editor's own background, with an accent underline. Colours come
-- from the active colorscheme, so it follows every theme.
--
-- Shows: file icon, name (parent dir added when two files share a name),
-- ● when modified, ◆ when the file has waypoints. Click a tab to open it,
-- middle-click to close it.
local M = {}
local api = vim.api

local SIDEBARS = { ["neo-tree"] = true, snacks_layout_box = true, NvimTree = true, snacks_picker_list = true }

local function hl()
  local function get(name, attr) return api.nvim_get_hl(0, { name = name, link = false })[attr] end
  local bg = get("Normal", "bg")
  local fg = get("Normal", "fg")
  local dim = get("Comment", "fg")
  local accent = get("Special", "fg") or get("Function", "fg")
  local fill = get("TabLineFill", "bg") or get("StatusLine", "bg") or get("NormalFloat", "bg")
  if fill == bg then fill = get("CursorLine", "bg") or fill end
  local set = function(n, v) api.nvim_set_hl(0, n, v) end
  set("TablineFill", { bg = fill })
  set("TablineItem", { fg = dim, bg = fill })
  set("TablineSel", { fg = fg, bg = bg, bold = true, underline = true, sp = accent })
  set("TablineSelMod", { fg = get("DiagnosticWarn", "fg"), bg = bg, underline = true, sp = accent })
  set("TablineMod", { fg = get("DiagnosticWarn", "fg"), bg = fill })
  set("TablineSelWp", { fg = accent, bg = bg, underline = true, sp = accent })
  set("TablineWp", { fg = accent, bg = fill })
  set("TablineMore", { fg = accent, bg = fill, bold = true })
end

local icons_ok, icons
local function icon(name)
  if icons_ok == nil then icons_ok, icons = pcall(require, "mini.icons") end
  if not icons_ok then return nil end
  local ok, ic, group = pcall(icons.get, "file", name)
  if ok then return ic, group end
end

-- icon highlight on the right background, cached per (group, selected)
local icon_hl = {}
local function icon_group(group, sel)
  local key = group .. (sel and "S" or "")
  if not icon_hl[key] then
    local fg = api.nvim_get_hl(0, { name = group, link = false }).fg
    local bg = api.nvim_get_hl(0, { name = sel and "TablineSel" or "TablineItem", link = false }).bg
    local name = "TablineIcon" .. key:gsub("[^%w]", "")
    api.nvim_set_hl(0, name, { fg = fg, bg = bg, underline = sel or nil, sp = sel and api.nvim_get_hl(0, { name = "TablineSel" }).sp or nil })
    icon_hl[key] = name
  end
  return icon_hl[key]
end

local function has_waypoints(buf)
  local wp = package.loaded["waypoints"]
  if not wp then return false end
  local ns = api.nvim_get_namespaces()["waypoints"]
  return ns and #api.nvim_buf_get_extmarks(buf, ns, 0, -1, { limit = 1 }) > 0
end

local function sidebar_width()
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    local buf = api.nvim_win_get_buf(win)
    if SIDEBARS[vim.bo[buf].filetype] and api.nvim_win_get_position(win)[2] == 0 then
      local w = api.nvim_win_get_width(win)
      if w < vim.o.columns then return w + 1 end
    end
  end
  return 0
end

function M.render()
  local cur = api.nvim_get_current_buf()
  local bufs = {}
  for _, b in ipairs(api.nvim_list_bufs()) do
    if vim.bo[b].buflisted and (api.nvim_buf_get_name(b) ~= "" or b == cur) then bufs[#bufs + 1] = b end
  end

  -- names, with the parent dir added for duplicates
  local base, count = {}, {}
  for _, b in ipairs(bufs) do
    local n = api.nvim_buf_get_name(b)
    base[b] = n == "" and "[No Name]" or vim.fn.fnamemodify(n, ":t")
    count[base[b]] = (count[base[b]] or 0) + 1
  end

  local items, cur_i = {}, 1
  for i, b in ipairs(bufs) do
    local sel = b == cur
    if sel then cur_i = i end
    local name = base[b]
    if count[name] > 1 then name = vim.fn.fnamemodify(api.nvim_buf_get_name(b), ":h:t") .. "/" .. name end
    local g = sel and "%#TablineSel#" or "%#TablineItem#"
    local parts, width = { g, "  " }, 2
    local ic, ic_group = icon(base[b])
    if ic then
      parts[#parts + 1] = "%#" .. icon_group(ic_group, sel) .. "#" .. ic .. " " .. g
      width = width + api.nvim_strwidth(ic) + 1
    end
    parts[#parts + 1] = name:gsub("%%", "%%%%")
    width = width + api.nvim_strwidth(name)
    if vim.bo[b].modified then
      parts[#parts + 1] = (sel and "%#TablineSelMod#" or "%#TablineMod#") .. " ●" .. g
      width = width + 2
    end
    if has_waypoints(b) then
      parts[#parts + 1] = (sel and "%#TablineSelWp#" or "%#TablineWp#") .. " ◆" .. g
      width = width + 2
    end
    parts[#parts + 1] = "  "
    width = width + 2
    items[i] = { text = "%" .. b .. "@v:lua.TablineClick@" .. table.concat(parts) .. "%X", width = width }
  end

  -- keep the current tab visible when they don't all fit
  local pad = sidebar_width()
  local room = vim.o.columns - pad - 2
  local first, last, used = cur_i, cur_i, items[cur_i] and items[cur_i].width or 0
  while true do
    local grew = false
    if items[last + 1] and used + items[last + 1].width <= room then
      last, used, grew = last + 1, used + items[last + 1].width, true
    end
    if items[first - 1] and used + items[first - 1].width <= room then
      first, used, grew = first - 1, used + items[first - 1].width, true
    end
    if not grew then break end
  end

  local out = { "%#TablineFill#", (" "):rep(pad) }
  if first > 1 then out[#out + 1] = "%#TablineMore#‹" end
  for i = first, last do
    out[#out + 1] = items[i].text
  end
  if last < #items then out[#out + 1] = "%#TablineMore#›" end
  out[#out + 1] = "%#TablineFill#%="
  return table.concat(out)
end

function _G.TablineClick(buf, _, button)
  if not api.nvim_buf_is_valid(buf) then return end
  if button == "m" then
    if Snacks and Snacks.bufdelete then Snacks.bufdelete(buf) else pcall(vim.cmd.bdelete, buf) end
  else
    api.nvim_set_current_buf(buf)
  end
end

function M.setup()
  local function refresh()
    icon_hl = {}
    hl()
  end
  local g = api.nvim_create_augroup("ui_tabline", { clear = true })
  api.nvim_create_autocmd("ColorScheme", { group = g, callback = refresh })
  api.nvim_create_autocmd("VimEnter", { group = g, once = true, callback = refresh }) -- after the startup colorscheme
  hl()
  vim.o.showtabline = 2
  vim.o.tabline = "%!v:lua.require'ui.tabline'.render()"
end

return M
