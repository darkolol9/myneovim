-- Ruby — a dark Neovim colorscheme inspired by the Ruby programming language.
--
-- Built around Ruby red (#CC342D), set against a deep garnet-black like a
-- gemstone in a dark setting. Gold for constants (the setting), sapphire for
-- methods, emerald for strings, rose for :symbols, coral for @ivars.

vim.cmd("highlight clear")
if vim.fn.exists("syntax_on") == 1 then
  vim.cmd("syntax reset")
end
vim.o.background = "dark"
vim.o.termguicolors = true
vim.g.colors_name = "ruby"

local c = {
  -- backgrounds
  bg_deep = "#0f0b0e",
  bg_dark = "#140f13",
  bg = "#1a1418",
  bg_alt = "#211a1f",
  bg_hl = "#2b2128",
  bg_sel = "#45202c",
  border = "#3d2d38",

  -- foregrounds
  fg = "#ecdfe3",
  fg_dim = "#b8a5ad",
  fg_mute = "#8a7680",
  comment = "#75616b",
  line_nr = "#55434c",

  -- gems
  ruby = "#e0384f", -- keywords: def, class, end, do
  ruby_bright = "#ff5a6e",
  ruby_core = "#cc342d", -- the official Ruby red
  garnet = "#9e2a3c",
  rose = "#f59ab0", -- :symbols
  coral = "#f28a6b", -- @instance_vars
  gold = "#e9b764", -- Constants, numbers
  amber = "#d9924a",
  emerald = "#94d3a2", -- strings
  jade = "#5fb3a1",
  sapphire = "#7fa8f0", -- methods / functions
  amethyst = "#c49cf2", -- types / classes / modules
  topaz = "#e6d48a",
  pearl = "#d7c8ce",
}

local hl = function(group, opts)
  vim.api.nvim_set_hl(0, group, opts)
end

local groups = {
  -- Editor UI
  Normal = { fg = c.fg, bg = c.bg },
  NormalNC = { fg = c.fg, bg = c.bg },
  NormalFloat = { fg = c.fg, bg = c.bg_dark },
  NormalSB = { fg = c.fg_dim, bg = c.bg_dark },
  FloatBorder = { fg = c.garnet, bg = c.bg_dark },
  FloatTitle = { fg = c.ruby_bright, bg = c.bg_dark, bold = true },
  ColorColumn = { bg = c.bg_alt },
  Conceal = { fg = c.fg_mute },
  Cursor = { fg = c.bg, bg = c.ruby_bright },
  lCursor = { link = "Cursor" },
  CursorIM = { link = "Cursor" },
  CursorLine = { bg = c.bg_alt },
  CursorColumn = { bg = c.bg_alt },
  CursorLineNr = { fg = c.ruby_bright, bold = true },
  LineNr = { fg = c.line_nr },
  SignColumn = { fg = c.fg_mute, bg = c.bg },
  FoldColumn = { fg = c.line_nr, bg = c.bg },
  Folded = { fg = c.fg_mute, bg = c.bg_alt, italic = true },
  Directory = { fg = c.sapphire },
  EndOfBuffer = { fg = c.bg },
  VertSplit = { fg = c.border },
  WinSeparator = { fg = c.border },
  MatchParen = { fg = c.gold, bg = c.bg_hl, bold = true },
  NonText = { fg = c.line_nr },
  Whitespace = { fg = c.bg_hl },
  SpecialKey = { fg = c.line_nr },
  Visual = { bg = c.bg_sel },
  VisualNOS = { bg = c.bg_sel },
  Search = { fg = c.bg, bg = c.gold },
  IncSearch = { fg = c.bg, bg = c.ruby_bright, bold = true },
  CurSearch = { link = "IncSearch" },
  Substitute = { fg = c.bg, bg = c.coral },
  QuickFixLine = { bg = c.bg_hl, bold = true },
  Pmenu = { fg = c.fg, bg = c.bg_dark },
  PmenuSel = { bg = c.bg_sel, bold = true },
  PmenuSbar = { bg = c.bg_alt },
  PmenuThumb = { bg = c.garnet },
  PmenuKind = { fg = c.amethyst, bg = c.bg_dark },
  PmenuExtra = { fg = c.fg_mute, bg = c.bg_dark },
  WildMenu = { link = "PmenuSel" },
  StatusLine = { fg = c.fg_dim, bg = c.bg_dark },
  StatusLineNC = { fg = c.fg_mute, bg = c.bg_dark },
  TabLine = { fg = c.fg_mute, bg = c.bg_dark },
  TabLineFill = { bg = c.bg_deep },
  TabLineSel = { fg = c.fg, bg = c.bg, bold = true },
  WinBar = { fg = c.fg_dim, bg = c.bg },
  WinBarNC = { fg = c.fg_mute, bg = c.bg },
  Title = { fg = c.ruby_bright, bold = true },
  ModeMsg = { fg = c.fg_dim, bold = true },
  MoreMsg = { fg = c.emerald },
  Question = { fg = c.sapphire },
  ErrorMsg = { fg = c.ruby_bright, bold = true },
  WarningMsg = { fg = c.gold },
  SpellBad = { sp = c.ruby, undercurl = true },
  SpellCap = { sp = c.gold, undercurl = true },
  SpellLocal = { sp = c.sapphire, undercurl = true },
  SpellRare = { sp = c.amethyst, undercurl = true },

  -- Syntax
  Comment = { fg = c.comment, italic = true },
  Constant = { fg = c.gold },
  String = { fg = c.emerald },
  Character = { fg = c.emerald },
  Number = { fg = c.gold },
  Float = { fg = c.gold },
  Boolean = { fg = c.amber, bold = true },
  Identifier = { fg = c.fg },
  Function = { fg = c.sapphire },
  Statement = { fg = c.ruby },
  Conditional = { fg = c.ruby },
  Repeat = { fg = c.ruby },
  Label = { fg = c.rose },
  Operator = { fg = c.pearl },
  Keyword = { fg = c.ruby, bold = true },
  Exception = { fg = c.ruby_bright, bold = true },
  PreProc = { fg = c.amethyst },
  Include = { fg = c.ruby, italic = true },
  Define = { fg = c.ruby },
  Macro = { fg = c.coral },
  PreCondit = { fg = c.amethyst },
  Type = { fg = c.amethyst },
  StorageClass = { fg = c.ruby },
  Structure = { fg = c.amethyst },
  Typedef = { fg = c.amethyst },
  Special = { fg = c.rose },
  SpecialChar = { fg = c.topaz },
  Tag = { fg = c.ruby },
  Delimiter = { fg = c.fg_mute },
  SpecialComment = { fg = c.fg_mute, italic = true },
  Debug = { fg = c.coral },
  Underlined = { underline = true },
  Ignore = { fg = c.line_nr },
  Error = { fg = c.ruby_bright },
  Todo = { fg = c.bg, bg = c.gold, bold = true },
  Added = { fg = c.emerald },
  Changed = { fg = c.gold },
  Removed = { fg = c.ruby },

  -- Diff
  DiffAdd = { bg = "#1f3326" },
  DiffChange = { bg = "#33291c" },
  DiffDelete = { fg = c.garnet, bg = "#3a1820" },
  DiffText = { bg = "#4d3a1f" },
  diffAdded = { fg = c.emerald },
  diffRemoved = { fg = c.ruby },
  diffChanged = { fg = c.gold },

  -- Diagnostics
  DiagnosticError = { fg = c.ruby_bright },
  DiagnosticWarn = { fg = c.gold },
  DiagnosticInfo = { fg = c.sapphire },
  DiagnosticHint = { fg = c.jade },
  DiagnosticOk = { fg = c.emerald },
  DiagnosticVirtualTextError = { fg = c.ruby_bright, bg = "#2e161c" },
  DiagnosticVirtualTextWarn = { fg = c.gold, bg = "#2c2218" },
  DiagnosticVirtualTextInfo = { fg = c.sapphire, bg = "#1c1f2c" },
  DiagnosticVirtualTextHint = { fg = c.jade, bg = "#18241f" },
  DiagnosticUnderlineError = { sp = c.ruby_bright, undercurl = true },
  DiagnosticUnderlineWarn = { sp = c.gold, undercurl = true },
  DiagnosticUnderlineInfo = { sp = c.sapphire, undercurl = true },
  DiagnosticUnderlineHint = { sp = c.jade, undercurl = true },
  DiagnosticUnnecessary = { fg = c.fg_mute },

  -- LSP
  LspReferenceText = { bg = c.bg_hl },
  LspReferenceRead = { bg = c.bg_hl },
  LspReferenceWrite = { bg = c.bg_hl, underline = true },
  LspInlayHint = { fg = c.line_nr, bg = c.bg_alt, italic = true },
  LspSignatureActiveParameter = { fg = c.gold, bold = true },
  LspCodeLens = { fg = c.comment },

  -- Treesitter
  ["@variable"] = { fg = c.fg },
  ["@variable.builtin"] = { fg = c.ruby_bright, italic = true }, -- self, super
  ["@variable.parameter"] = { fg = c.pearl, italic = true },
  ["@variable.member"] = { fg = c.coral }, -- @ivar
  ["@property"] = { fg = c.coral },
  ["@constant"] = { fg = c.gold },
  ["@constant.builtin"] = { fg = c.amber, bold = true }, -- nil, true, false
  ["@constant.macro"] = { fg = c.amber },
  ["@module"] = { fg = c.amethyst },
  ["@label"] = { fg = c.rose },
  ["@string"] = { fg = c.emerald },
  ["@string.special.symbol"] = { fg = c.rose }, -- :symbol
  ["@string.regexp"] = { fg = c.topaz },
  ["@string.escape"] = { fg = c.topaz, bold = true },
  ["@string.special"] = { fg = c.topaz },
  ["@string.special.url"] = { fg = c.sapphire, underline = true },
  ["@character"] = { fg = c.emerald },
  ["@number"] = { fg = c.gold },
  ["@boolean"] = { fg = c.amber, bold = true },
  ["@type"] = { fg = c.amethyst },
  ["@type.builtin"] = { fg = c.amethyst, italic = true },
  ["@attribute"] = { fg = c.coral },
  ["@function"] = { fg = c.sapphire },
  ["@function.builtin"] = { fg = c.sapphire, italic = true }, -- puts, require
  ["@function.call"] = { fg = c.sapphire },
  ["@function.method"] = { fg = c.sapphire },
  ["@function.method.call"] = { fg = c.sapphire },
  ["@function.macro"] = { fg = c.coral },
  ["@constructor"] = { fg = c.gold },
  ["@operator"] = { fg = c.pearl },
  ["@keyword"] = { fg = c.ruby, bold = true },
  ["@keyword.function"] = { fg = c.ruby, bold = true }, -- def
  ["@keyword.operator"] = { fg = c.ruby },
  ["@keyword.import"] = { fg = c.ruby, italic = true },
  ["@keyword.return"] = { fg = c.ruby_bright, bold = true },
  ["@keyword.exception"] = { fg = c.ruby_bright, bold = true },
  ["@keyword.conditional"] = { fg = c.ruby },
  ["@keyword.repeat"] = { fg = c.ruby },
  ["@punctuation.delimiter"] = { fg = c.fg_mute },
  ["@punctuation.bracket"] = { fg = c.fg_dim },
  ["@punctuation.special"] = { fg = c.ruby }, -- #{ } interpolation
  ["@comment"] = { link = "Comment" },
  ["@comment.documentation"] = { fg = c.fg_mute, italic = true },
  ["@comment.error"] = { fg = c.bg, bg = c.ruby_bright, bold = true },
  ["@comment.warning"] = { fg = c.bg, bg = c.gold, bold = true },
  ["@comment.todo"] = { fg = c.bg, bg = c.sapphire, bold = true },
  ["@comment.note"] = { fg = c.bg, bg = c.jade, bold = true },
  ["@tag"] = { fg = c.ruby },
  ["@tag.attribute"] = { fg = c.coral, italic = true },
  ["@tag.delimiter"] = { fg = c.fg_mute },
  ["@markup.heading"] = { fg = c.ruby_bright, bold = true },
  ["@markup.heading.1"] = { fg = c.ruby_bright, bold = true },
  ["@markup.heading.2"] = { fg = c.coral, bold = true },
  ["@markup.heading.3"] = { fg = c.gold, bold = true },
  ["@markup.heading.4"] = { fg = c.emerald, bold = true },
  ["@markup.heading.5"] = { fg = c.sapphire, bold = true },
  ["@markup.heading.6"] = { fg = c.amethyst, bold = true },
  ["@markup.strong"] = { bold = true },
  ["@markup.italic"] = { italic = true },
  ["@markup.strikethrough"] = { strikethrough = true },
  ["@markup.link"] = { fg = c.sapphire },
  ["@markup.link.url"] = { fg = c.sapphire, underline = true },
  ["@markup.raw"] = { fg = c.emerald },
  ["@markup.list"] = { fg = c.ruby },
  ["@markup.quote"] = { fg = c.fg_mute, italic = true },
  ["@diff.plus"] = { fg = c.emerald },
  ["@diff.minus"] = { fg = c.ruby },
  ["@diff.delta"] = { fg = c.gold },

  -- Ruby-specific touches
  ["@variable.member.ruby"] = { fg = c.coral }, -- @ivar / @@cvar
  ["@variable.global.ruby"] = { fg = c.coral, italic = true }, -- $global
  ["@string.special.symbol.ruby"] = { fg = c.rose },
  ["@label.ruby"] = { fg = c.rose }, -- key: value
  rubySymbol = { fg = c.rose },
  rubyInstanceVariable = { fg = c.coral },
  rubyClassVariable = { fg = c.coral },
  rubyGlobalVariable = { fg = c.coral, italic = true },
  rubyConstant = { fg = c.gold },
  rubyInterpolationDelimiter = { fg = c.ruby },
  rubyBlockParameter = { fg = c.pearl, italic = true },
  erubyDelimiter = { fg = c.ruby },

  -- LSP semantic tokens
  ["@lsp.type.class"] = { fg = c.amethyst },
  ["@lsp.type.namespace"] = { fg = c.amethyst },
  ["@lsp.type.enum"] = { fg = c.amethyst },
  ["@lsp.type.interface"] = { fg = c.amethyst, italic = true },
  ["@lsp.type.parameter"] = { link = "@variable.parameter" },
  ["@lsp.type.property"] = { link = "@property" },
  ["@lsp.type.method"] = { link = "@function.method" },
  ["@lsp.type.variable"] = {},
  ["@lsp.typemod.variable.readonly"] = { fg = c.gold },
  ["@lsp.mod.deprecated"] = { strikethrough = true },

  -- Git signs
  GitSignsAdd = { fg = c.emerald },
  GitSignsChange = { fg = c.gold },
  GitSignsDelete = { fg = c.ruby },
  MiniDiffSignAdd = { fg = c.emerald },
  MiniDiffSignChange = { fg = c.gold },
  MiniDiffSignDelete = { fg = c.ruby },

  -- blink.cmp
  BlinkCmpMenu = { fg = c.fg, bg = c.bg_dark },
  BlinkCmpMenuBorder = { fg = c.garnet, bg = c.bg_dark },
  BlinkCmpMenuSelection = { bg = c.bg_sel, bold = true },
  BlinkCmpLabelMatch = { fg = c.ruby_bright, bold = true },
  BlinkCmpLabelDeprecated = { fg = c.fg_mute, strikethrough = true },
  BlinkCmpKind = { fg = c.amethyst },
  BlinkCmpKindFunction = { fg = c.sapphire },
  BlinkCmpKindMethod = { fg = c.sapphire },
  BlinkCmpKindClass = { fg = c.amethyst },
  BlinkCmpKindModule = { fg = c.amethyst },
  BlinkCmpKindVariable = { fg = c.coral },
  BlinkCmpKindField = { fg = c.coral },
  BlinkCmpKindProperty = { fg = c.coral },
  BlinkCmpKindConstant = { fg = c.gold },
  BlinkCmpKindKeyword = { fg = c.ruby },
  BlinkCmpKindSnippet = { fg = c.emerald },
  BlinkCmpKindText = { fg = c.fg_dim },
  BlinkCmpDoc = { fg = c.fg, bg = c.bg_dark },
  BlinkCmpDocBorder = { fg = c.garnet, bg = c.bg_dark },
  BlinkCmpGhostText = { fg = c.line_nr, italic = true },

  -- Snacks / picker
  SnacksPickerMatch = { fg = c.ruby_bright, bold = true },
  SnacksPickerBorder = { fg = c.garnet, bg = c.bg_dark },
  SnacksPickerTitle = { fg = c.bg, bg = c.ruby, bold = true },
  SnacksPickerPrompt = { fg = c.ruby_bright },
  SnacksPickerDir = { fg = c.fg_mute },
  SnacksDashboardHeader = { fg = c.ruby },
  SnacksDashboardIcon = { fg = c.ruby_bright },
  SnacksDashboardKey = { fg = c.gold },
  SnacksDashboardDesc = { fg = c.fg_dim },
  SnacksDashboardFooter = { fg = c.comment, italic = true },
  SnacksIndent = { fg = c.bg_hl },
  SnacksIndentScope = { fg = c.garnet },
  SnacksNotifierBorderInfo = { fg = c.sapphire },
  SnacksNotifierBorderWarn = { fg = c.gold },
  SnacksNotifierBorderError = { fg = c.ruby_bright },

  -- fzf-lua
  FzfLuaBorder = { fg = c.garnet, bg = c.bg_dark },
  FzfLuaTitle = { fg = c.bg, bg = c.ruby, bold = true },
  FzfLuaHeaderText = { fg = c.coral },
  FzfLuaHeaderBind = { fg = c.gold },

  -- Neo-tree
  NeoTreeNormal = { fg = c.fg_dim, bg = c.bg_dark },
  NeoTreeNormalNC = { fg = c.fg_dim, bg = c.bg_dark },
  NeoTreeWinSeparator = { fg = c.bg_deep, bg = c.bg_dark },
  NeoTreeRootName = { fg = c.ruby_bright, bold = true },
  NeoTreeDirectoryName = { fg = c.fg_dim },
  NeoTreeDirectoryIcon = { fg = c.ruby },
  NeoTreeFileNameOpened = { fg = c.gold },
  NeoTreeGitAdded = { fg = c.emerald },
  NeoTreeGitModified = { fg = c.gold },
  NeoTreeGitDeleted = { fg = c.ruby },
  NeoTreeGitUntracked = { fg = c.rose, italic = true },
  NeoTreeIndentMarker = { fg = c.border },

  -- Flash
  FlashLabel = { fg = c.bg, bg = c.ruby_bright, bold = true },
  FlashMatch = { fg = c.gold, bg = c.bg_hl },
  FlashCurrent = { fg = c.bg, bg = c.gold },
  FlashBackdrop = { fg = c.comment },

  -- Which-key
  WhichKey = { fg = c.ruby_bright },
  WhichKeyGroup = { fg = c.amethyst },
  WhichKeyDesc = { fg = c.fg_dim },
  WhichKeySeparator = { fg = c.comment },
  WhichKeyNormal = { bg = c.bg_dark },
  WhichKeyBorder = { fg = c.garnet, bg = c.bg_dark },

  -- Noice / notify
  NoiceCmdlinePopupBorder = { fg = c.garnet },
  NoiceCmdlineIcon = { fg = c.ruby_bright },
  NoiceCmdlinePopupTitle = { fg = c.ruby_bright },

  -- Mini / misc
  MiniIndentscopeSymbol = { fg = c.garnet },
  MiniIconsRed = { fg = c.ruby },
  MiniIconsOrange = { fg = c.amber },
  MiniIconsYellow = { fg = c.gold },
  MiniIconsGreen = { fg = c.emerald },
  MiniIconsCyan = { fg = c.jade },
  MiniIconsBlue = { fg = c.sapphire },
  MiniIconsPurple = { fg = c.amethyst },
  MiniIconsGrey = { fg = c.fg_mute },
  MiniIconsAzure = { fg = c.sapphire },
  TreesitterContext = { bg = c.bg_alt },
  TreesitterContextLineNumber = { fg = c.garnet, bg = c.bg_alt },
  TodoBgTODO = { fg = c.bg, bg = c.sapphire, bold = true },
  TodoFgTODO = { fg = c.sapphire },
  TodoBgFIX = { fg = c.bg, bg = c.ruby_bright, bold = true },
  TodoFgFIX = { fg = c.ruby_bright },
  TodoBgWARN = { fg = c.bg, bg = c.gold, bold = true },
  TodoFgWARN = { fg = c.gold },
  TodoBgNOTE = { fg = c.bg, bg = c.jade, bold = true },
  TodoFgNOTE = { fg = c.jade },
}

for group, opts in pairs(groups) do
  hl(group, opts)
end

-- Terminal palette
local term = {
  c.bg_hl, c.ruby, c.emerald, c.gold, c.sapphire, c.amethyst, c.jade, c.fg_dim,
  c.comment, c.ruby_bright, "#b4e8bf", c.topaz, "#a8c4f7", "#dcc0f8", "#8fd1c2", c.fg,
}
for i, color in ipairs(term) do
  vim.g["terminal_color_" .. (i - 1)] = color
end
