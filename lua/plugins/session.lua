-- `nvim` with no arguments reopens the last project, with its buffers and
-- windows, using LazyVim's persistence.nvim sessions (one per folder + branch).
--
--   nvim            -> cd to the last project, restore its session
--   nvim . / file   -> unchanged
--   echo x | nvim - -> unchanged
--
-- "Last project" is the folder of the last nvim that quit with a real file
-- open inside a git repo (so a quick `nvim /etc/hosts` or a git commit
-- message doesn't replace it). Saved in stdpath("state")/last_project.
local state = vim.fn.stdpath("state") .. "/last_project"

local function project_root(dir)
  if dir == vim.uv.os_homedir() or dir == "/" then return nil end
  local git = vim.fs.find(".git", { upward = true, path = dir, limit = 1 })[1]
  return git and dir or nil
end

local function has_file_buffers()
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[b].buflisted and vim.bo[b].buftype == "" and vim.api.nvim_buf_get_name(b) ~= ""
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
        nested = true, -- so restored buffers get filetype, treesitter, LSP
        callback = function()
          if not should_restore() then return end
          local dir = last_project()
          if not dir then return end
          vim.cmd.cd(vim.fn.fnameescape(dir))
          require("persistence").load()
        end,
      })

      vim.api.nvim_create_autocmd("VimLeavePre", {
        group = g,
        callback = function()
          local ok, p = pcall(require, "persistence")
          if not (ok and p.active()) or not has_file_buffers() then return end
          local dir = project_root(vim.fn.getcwd())
          if not dir then return end
          local f = io.open(state, "w")
          if f then
            f:write(dir)
            f:close()
          end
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
