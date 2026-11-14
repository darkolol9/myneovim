-- Only start tailwindcss-language-server in actual Tailwind projects.
-- lspconfig's default root_dir falls back to `.git` (for Tailwind v4, which
-- has no config file), so the server attached to every TS/JS/HTML buffer in
-- any git repo and indexed the whole tree. v4 projects are still detected
-- through a package.json that depends on tailwindcss.
return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        tailwindcss = {
          root_dir = function(bufnr, on_dir)
            local util = require("lspconfig.util")
            local fname = vim.api.nvim_buf_get_name(bufnr)
            local root_files = {
              "tailwind.config.js",
              "tailwind.config.cjs",
              "tailwind.config.mjs",
              "tailwind.config.ts",
              "postcss.config.js",
              "postcss.config.cjs",
              "postcss.config.mjs",
              "postcss.config.ts",
            }
            root_files = util.insert_package_json(root_files, "tailwindcss", fname)
            local found = vim.fs.find(root_files, { path = fname, upward = true })[1]
            if found then
              on_dir(vim.fs.dirname(found))
            end
          end,
        },
      },
    },
  },
}
