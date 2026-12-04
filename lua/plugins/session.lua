-- `nvim` with no arguments reopens the last project, with its buffers and
-- windows, using LazyVim's persistence.nvim sessions (one per folder + branch).
--
--   nvim            -> cd to the last project, restore its session
--   nvim . / file   -> unchanged
--   echo x | nvim - -> unchanged
--
-- "Last project" is the folder of the last nvim *with a screen* that quit
-- with a file from that git repo open. A quick `nvim /etc/hosts`, a commit
-- message, or a headless nvim run by some tool never replaces it (headless
-- runs don't save sessions at all). Saved in stdpath("state")/last_project.
local state = vim.fn.stdpath("state") .. "/last_project"

local function project_root(dir)
  if dir == vim.uv.os_homedir() or dir == "/" then return nil end
  local git = vim.fs.find(".git", { upward = true, path = dir, limit = 1 })[1]
  return git and dir or nil
end

-- true when a real file inside `dir` is open (not a scratch file elsewhere,
-- not a commit message)
local function has_project_files(dir)
  local prefix = vim.fs.normalize(dir) .. "/"
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    local name = vim.fs.normalize(vim.api.nvim_buf_get_name(b))
    if vim.bo[b].buflisted and vim.bo[b].buftype == "" and name:sub(1, #prefix) == prefix
      and not name:find("/.git/", 1, true)
      and not vim.tbl_contains({ "gitcommit", "gitrebase", "jj" }, vim.bo[b].filetype) then
      return true
    end
  end
end

local function last_project()
  local f = io.open(state, "r")
  if not f then return nil end
  local dir = vim.trim(f:read("*a") or "")
  f:close()
  return dir ~= "" and vim.fn.isdirectory(dir) == 1 and dir or nil
end

-- Decided once, before plugins load, so the dashboard can step aside.
local function should_restore()
  if vim.g.session_autorestore == nil then
    vim.g.session_autorestore = vim.fn.argc(-1) == 0 and not vim.tbl_contains(vim.v.argv, "--headless") and last_project() ~= nil
  end
  return vim.g.session_autorestore
end

return {
  {
    "folke/persistence.nvim",
    init = function()
      local g = vim.api.nvim_create_augroup("session_autorestore", { clear = true })
      vim.api.nvim_create_autocmd("StdinReadPre", { group = g, callback = function() vim.g.session_autorestore = false end })

      vim.api.nvim_create_autocmd("VimEnter", {
        group = g,
        callback = function()
          if not should_restore() then return end
          local dir = last_project()
          if not dir then return end
          -- Load after startup has finished, not inside VimEnter: from in
          -- there the first restored buffer got no filetype, so no
          -- treesitter highlighting and no LSP.
          vim.schedule(function()
            vim.cmd.cd(vim.fn.fnameescape(dir))
            require("persistence").load()
            -- belt and braces: any visible buffer still without a filetype
            for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
              local buf = vim.api.nvim_win_get_buf(win)
              if vim.bo[buf].filetype == "" and vim.bo[buf].buftype == "" and vim.api.nvim_buf_get_name(buf) ~= "" then
                vim.api.nvim_buf_call(buf, function() vim.cmd("filetype detect") end)
              end
            end
          end)
        end,
      })

      -- Save the session (and mark this as the last project) every 30s while
      -- you're using this nvim, instead of relying on the quit sequence.
      -- An idle nvim in another pane saves nothing, so it can't steal
      -- "last project". Override with vim.g.session_autosave_interval (ms).
      local dirty = false
      local function save_now()
        -- Scripted / headless nvims (tools, other programs) never save.
        if #vim.api.nvim_list_uis() == 0 then return false end
        local ok, p = pcall(require, "persistence")
        if not (ok and p.active()) then return false end
        -- Only when a file from this folder is open: an nvim holding just a
        -- scratch file from elsewhere must not wipe the real layout.
        local cwd = vim.fn.getcwd()
        if not has_project_files(cwd) then return false end
        pcall(p.save)
        local dir = project_root(cwd)
        if dir then
          local f = io.open(state, "w")
          if f then
            f:write(dir)
            f:close()
          end
        end
        return true
      end

      vim.api.nvim_create_autocmd(
        { "BufEnter", "BufDelete", "WinNew", "WinClosed", "WinResized", "CursorHold", "FocusGained" },
        { group = g, callback = function() dirty = true end }
      )
      local timer = assert(vim.uv.new_timer())
      local every = vim.g.session_autosave_interval or 30000
      timer:start(every, every, vim.schedule_wrap(function()
        -- not mid-command or mid-insert; try again next tick
        if not dirty or vim.fn.mode() ~= "n" or vim.fn.getcmdwintype() ~= "" then return end
        if save_now() then dirty = false end
      end))

      -- Best effort on quit too. If this nvim shouldn't save, stop
      -- persistence so its own exit hook can't write a bad session either.
      vim.api.nvim_create_autocmd("VimLeavePre", {
        group = g,
        callback = function()
          timer:stop()
          if not save_now() and package.loaded["persistence"] then require("persistence").stop() end
        end,
      })
    end,
  },
  {
    "folke/snacks.nvim",
    opts = function(_, opts)
      if should_restore() then
        opts.dashboard = vim.tbl_extend("force", opts.dashboard or {}, { enabled = false })
      end
    end,
  },
}
