-- bootstrap lazy.nvim, LazyVim and your plugins
require("config.lazy")

-- The colorscheme is restored by LazyVim's `colorscheme` option, see
-- lua/plugins/colorscheme.lua and lua/utils/persist.lua.

-- helper tool to make transparent background
-- require("utils.bg").clear_bg()

-- The desktop theme is applied by utils/persist.lua at startup, and only when
-- it is newer than the theme you last picked in nvim. themer looks for the
-- line below to know nvim is hooked up, so it stays, commented out:
-- pcall(dofile, vim.fn.expand("~/.config/themer/current/nvim.lua")) -- themer: follow the desktop theme
