-- Autosave indicator in the statusline:
--   ● unsaved  -> buffer has changes the debounced autosave hasn't written yet
--   ✓ saved    -> shown for ~2s right after a write
--   (nothing)  -> clean buffer
return {
  "nvim-lualine/lualine.nvim",
  opts = function(_, opts)
    local function state()
      if vim.bo.buftype ~= "" or vim.api.nvim_buf_get_name(0) == "" then return nil end
      if vim.bo.modified then return "unsaved" end
      local last = vim.g.autosave_last_write
      if last and vim.uv.now() - last < 2000 then return "saved" end
      return nil
    end

    table.insert(opts.sections.lualine_x, 1, {
      function() return state() == "unsaved" and "● unsaved" or "✓ saved" end,
      cond = function() return state() ~= nil end,
      color = function()
        local group = state() == "unsaved" and "DiagnosticWarn" or "DiagnosticOk"
        return { fg = Snacks.util.color(group) }
      end,
    })
  end,
}
