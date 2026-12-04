-- Colorscheme persistence.
--
-- Two things can choose the colorscheme:
--   * you, in nvim (<leader>uC or :colorscheme) -> saved to stdpath("state")/colorscheme
--   * the desktop theme (themer)                -> ~/.config/themer/current/nvim.lua
-- At startup the one changed most recently wins, so a theme picked in nvim
-- sticks until you change the desktop theme again.
local M = {}

local state_file = vim.fn.stdpath("state") .. "/colorscheme"
local themer_file = vim.fn.expand("~/.config/themer/current/nvim.lua")

local function mtime(path)
  local st = vim.uv.fs_stat(path)
  return st and (st.mtime.sec + st.mtime.nsec / 1e9) or -1
end

local function read(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return s
end

function M.save_colorscheme(name)
  if not name or name == "" then return end
  if (read(state_file) or "") == name then return end
  vim.fn.mkdir(vim.fn.stdpath("state"), "p")
  local file = io.open(state_file, "w")
  if file then
    file:write(name)
    file:close()
  end
end

function M.load_colorscheme()
  local saved = vim.trim(read(state_file) or "")
  local themer = (read(themer_file) or ""):match('colorscheme,%s*"([^"]+)"')
  local name = saved
  if themer and (saved == "" or mtime(themer_file) > mtime(state_file)) then name = themer end
  if name == "" or not pcall(vim.cmd.colorscheme, name) then pcall(vim.cmd.colorscheme, "nightingale") end

  -- Remember any later switch (:colorscheme, the picker, themer's live update).
  -- Debounced so the picker's live previews don't each write the file.
  local timer = assert(vim.uv.new_timer())
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("persist_colorscheme", { clear = true }),
    callback = function(ev)
      timer:stop()
      timer:start(1500, 0, vim.schedule_wrap(function()
        if vim.g.colors_name == ev.match then M.save_colorscheme(ev.match) end
      end))
    end,
  })
end

return M
