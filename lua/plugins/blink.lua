-- tmux uses Ctrl+Space as its prefix, so open the completion menu with Ctrl+x.
return {
  "saghen/blink.cmp",
  opts = {
    keymap = {
      ["<C-space>"] = false,
      ["<C-x>"] = { "show", "show_documentation", "hide_documentation" },
    },
  },
}
