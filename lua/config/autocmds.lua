-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua

-- Debounced autosave.
-- The old version ran `silent! wall` on *every* TextChanged, so each dd/p/u
-- in normal mode hit the disk and fired BufWritePost -> nvim-lint, gitsigns,
-- LSP didSave and any external file watcher (vite/tsc/etc). On big projects
-- that is the main source of lag. Now we wait until the buffer has been idle
-- for AUTOSAVE_MS and write once.
local AUTOSAVE_MS = 1000
local timer = vim.uv.new_timer()

local function save_all()
  -- don't write while the user is still typing in insert mode
  if vim.fn.mode():match("^[iRc]") then
    timer:start(AUTOSAVE_MS, 0, vim.schedule_wrap(save_all))
    return
  end
  vim.cmd("silent! wall")
end

vim.api.nvim_create_autocmd({ "InsertLeave", "TextChanged" }, {
  group = vim.api.nvim_create_augroup("autosave_debounced", { clear = true }),
  pattern = "*",
  callback = function(ev)
    if not vim.bo[ev.buf].modifiable or vim.bo[ev.buf].buftype ~= "" then
      return
    end
    timer:stop()
    timer:start(AUTOSAVE_MS, 0, vim.schedule_wrap(save_all))
  end,
})

-- Save immediately when leaving a buffer or the terminal loses focus, so the
-- debounce never loses work.
vim.api.nvim_create_autocmd({ "BufLeave", "FocusLost", "VimLeavePre" }, {
  group = "autosave_debounced",
  pattern = "*",
  callback = function()
    timer:stop()
    vim.cmd("silent! wall")
  end,
})

-- Live-reload buffers changed outside Neovim (e.g. by Claude).
-- CursorHold only fires once per idle period, so if you just sit and watch,
-- edits never show up. Instead watch each file with inotify (fs_event) and
-- run :checktime on change. With 'autoread' an unmodified buffer reloads
-- silently; if you have unsaved edits Neovim prompts instead of clobbering.
-- The watcher is re-armed after each event because tools often write via
-- temp-file + rename, which kills an inode watch.
local watch_group = vim.api.nvim_create_augroup("live_reload", { clear = true })
local watchers = {}

local function unwatch(buf)
  local w = watchers[buf]
  if w then
    w:stop()
    if not w:is_closing() then w:close() end
    watchers[buf] = nil
  end
end

local function watch(buf)
  unwatch(buf)
  if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "" then return end
  local path = vim.api.nvim_buf_get_name(buf)
  if path == "" or not vim.uv.fs_stat(path) then return end
  local w = vim.uv.new_fs_event()
  if not w then return end
  watchers[buf] = w
  w:start(path, {}, vim.schedule_wrap(function(err)
    if err or not vim.api.nvim_buf_is_valid(buf) then return unwatch(buf) end
    -- small delay lets the writer finish (and any rename land) before reading
    vim.defer_fn(function()
      if not vim.api.nvim_buf_is_valid(buf) then return end
      vim.api.nvim_buf_call(buf, function() vim.cmd("silent! checktime") end)
      watch(buf)
    end, 50)
  end))
end

vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "BufFilePost" }, {
  group = watch_group,
  callback = function(ev) watch(ev.buf) end,
})
vim.api.nvim_create_autocmd({ "BufDelete", "BufWipeout" }, {
  group = watch_group,
  callback = function(ev) unwatch(ev.buf) end,
})
-- fallback for anything the watcher misses
vim.api.nvim_create_autocmd({ "FocusGained", "CursorHold", "CursorHoldI" }, {
  group = watch_group,
  command = "silent! checktime",
})
for _, b in ipairs(vim.api.nvim_list_bufs()) do
  if vim.api.nvim_buf_is_loaded(b) then watch(b) end
end

-- Mark lines changed by external reloads (see lua/utils/reload_diff.lua).
require("utils.reload_diff").setup()

-- Remember when the last write happened, for the autosave statusline
-- indicator in lua/plugins/lualine.lua.
vim.api.nvim_create_autocmd("BufWritePost", {
  group = "autosave_debounced",
  callback = function()
    vim.g.autosave_last_write = vim.uv.now()
    -- repaint now, and again once the "saved" flash has expired
    pcall(function() require("lualine").refresh() end)
    vim.defer_fn(function() pcall(function() require("lualine").refresh() end) end, 2100)
  end,
})
