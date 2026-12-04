-- Our own flat tabline (lua/ui/tabline.lua) replaces bufferline.
-- LazyVim's <S-h>/<S-l>/[b/]b fall back to :bprevious/:bnext without it,
-- and <Tab>/<S-Tab> are mapped in config/keymaps.lua.
return {
  { "akinsho/bufferline.nvim", enabled = false },
  {
    name = "ui-tabline",
    dir = vim.fn.stdpath("config") .. "/lua/ui",
    virtual = true, -- the module is already on the rtp via the config dir
    lazy = false,
    config = function() require("ui.tabline").setup() end,
  },
}
