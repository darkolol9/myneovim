-- Highlight lines that changed when a buffer is reloaded from disk
-- (e.g. after Claude edits a file you have open).
--
-- We keep a snapshot of each buffer's on-disk contents (taken on read and on
-- write). When the buffer is read again (autoread reload, :checktime, :e),
-- the new contents are diffed against the snapshot and the changed hunks are
-- marked: green bar = added, yellow bar = changed, red ▁ = lines deleted.
-- Marks stay until you enter insert mode in that buffer, or until the next
-- reload. ]c-style jumping: use `]R` / `[R`.
local M = {}

local ns = vim.api.nvim_create_namespace("reload_diff")
local snapshots = {} ---@type table<integer, string>
local MAX_LINES = 20000
local diff = (vim.text and vim.text.diff) or vim.diff

local function buf_text(buf)
  return table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n") .. "\n"
end

local function is_file_buf(buf)
  return vim.api.nvim_buf_is_valid(buf)
    and vim.bo[buf].buftype == ""
    and vim.api.nvim_buf_get_name(buf) ~= ""
    and vim.api.nvim_buf_line_count(buf) <= MAX_LINES
end

function M.clear(buf)
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
end

local function mark(buf, hunks)
  M.clear(buf)
  local last = vim.api.nvim_buf_line_count(buf)
  local added, changed, deleted = 0, 0, 0
  for _, h in ipairs(hunks) do
    local _, count_a, start_b, count_b = h[1], h[2], h[3], h[4]
    if count_b == 0 then
      -- pure deletion: start_b is the line *before* the removed block
      deleted = deleted + count_a
      local row = math.max(0, math.min(start_b, last) - 1)
      vim.api.nvim_buf_set_extmark(buf, ns, row, 0, {
        sign_text = "▁",
        sign_hl_group = "ReloadDiffDelete",
        virt_text = { { ("  -%d line%s"):format(count_a, count_a == 1 and "" or "s"), "ReloadDiffDelete" } },
        virt_text_pos = "eol",
      })
    else
      local kind = count_a == 0 and "Add" or "Change"
      if count_a == 0 then added = added + count_b else changed = changed + count_b end
      for l = start_b, start_b + count_b - 1 do
        vim.api.nvim_buf_set_extmark(buf, ns, l - 1, 0, {
          sign_text = "▎",
          sign_hl_group = "ReloadDiff" .. kind,
          line_hl_group = "ReloadDiff" .. kind .. "Line",
          priority = 5,
        })
      end
    end
  end
  return added, changed, deleted
end

local function on_read(buf)
  if not is_file_buf(buf) then
    snapshots[buf] = nil
    return
  end
  local new = buf_text(buf)
  local old = snapshots[buf]
  snapshots[buf] = new
  if not old or old == new then return end

  local hunks = diff(old, new, { result_type = "indices", algorithm = "histogram" })
  if not hunks or #hunks == 0 then return end
  local a, c, d = mark(buf, hunks)

  local parts = {}
  if a > 0 then parts[#parts + 1] = "+" .. a end
  if c > 0 then parts[#parts + 1] = "~" .. c end
  if d > 0 then parts[#parts + 1] = "-" .. d end
  vim.notify(
    ("%s  %s"):format(vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":~:."), table.concat(parts, " ")),
    vim.log.levels.INFO,
    { title = "Reloaded from disk" }
  )
end

local function jump(dir)
  local buf = vim.api.nvim_get_current_buf()
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  local marks = vim.api.nvim_buf_get_extmarks(buf, ns, 0, -1, {})
  local rows, prev = {}, nil
  for _, m in ipairs(marks) do
    -- collapse consecutive lines into hunk starts
    if prev == nil or m[2] > prev + 1 then rows[#rows + 1] = m[2] end
    prev = m[2]
  end
  if #rows == 0 then return vim.notify("No reload changes in this buffer", vim.log.levels.INFO) end
  local target
  if dir > 0 then
    for _, r in ipairs(rows) do if r > row then target = r break end end
    target = target or rows[1]
  else
    for i = #rows, 1, -1 do if rows[i] < row then target = rows[i] break end end
    target = target or rows[#rows]
  end
  vim.api.nvim_win_set_cursor(0, { target + 1, 0 })
end

local function set_hl()
  local function link(name, to) vim.api.nvim_set_hl(0, name, { link = to, default = true }) end
  link("ReloadDiffAdd", "Added")
  link("ReloadDiffChange", "Changed")
  link("ReloadDiffDelete", "Removed")
  link("ReloadDiffAddLine", "DiffAdd")
  link("ReloadDiffChangeLine", "DiffChange")
end

function M.setup()
  set_hl()
  local group = vim.api.nvim_create_augroup("reload_diff", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = set_hl })
  vim.api.nvim_create_autocmd("BufReadPost", {
    group = group,
    callback = function(ev) on_read(ev.buf) end,
  })
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = group,
    callback = function(ev)
      if is_file_buf(ev.buf) then snapshots[ev.buf] = buf_text(ev.buf) end
    end,
  })
  vim.api.nvim_create_autocmd("InsertEnter", {
    group = group,
    callback = function(ev) M.clear(ev.buf) end,
  })
  vim.api.nvim_create_autocmd("BufWipeout", {
    group = group,
    callback = function(ev) snapshots[ev.buf] = nil end,
  })
  -- buffers already open when this loads (autocmds.lua runs on VeryLazy)
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(b) and is_file_buf(b) and not vim.bo[b].modified then
      snapshots[b] = buf_text(b)
    end
  end

  vim.keymap.set("n", "]R", function() jump(1) end, { desc = "Next reload change" })
  vim.keymap.set("n", "[R", function() jump(-1) end, { desc = "Prev reload change" })
end

return M
