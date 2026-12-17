-- How __title__ dresses every component.
return {
  -- Nerd Font glyphs traded for an Yggdrasil Sigils sigil where the font can be drawn, like
  -- { ["󰫢"] = "grace" } (names in yggdrasil/sigils/actions)
  sigils = {},
  -- vim.o.winborder: "rounded", "double", "single", "solid" or "shadow"
  border = "rounded",
  -- wrapped around float titles
  ornament = { "◈ ", " ◈" },
  -- optional, the person under every region (yggdrasil/signature): a name, a color that never
  -- rotates, a monogram that leads every title and a kiss on every cleared room, both glyphs
  -- signature = { name = "__title__", color = "#E0457B", monogram = "\u{F0BF9}", kiss = "\u{F0C72}" },
  -- lualine separators, Powerline glyphs written as escapes so no edit strips them
  statusline = {
    section = { left = "\u{E0B0}", right = "\u{E0B2}" },
    component = { left = "\u{E0B1}", right = "\u{E0B3}" },
  },
  -- bufferline separator_style: "slant", "slope", "thick", "thin" or "padded_slant"
  tabs = "slant",
  signs = { error = "●", warn = "▲", hint = "◆", info = "◇" },
  -- statusline, tabs and notifications, one glyph per level
  icons = {
    error = "󰅚",
    warn = "󰊌",
    info = "󰋽",
    hint = "󰌶",
    debug = "󰒄",
    trace = "󰏫",
  },
  -- the cursor's guicursor shapes per mode, a blink may ride along ("ver25-blinkon500-blinkoff500")
  cursor = { normal = "block", insert = "ver25", replace = "hor20" },
  -- the small marks everywhere else: indent guides and the scope, whitespace, folds, the diff filler, the picker prompt, which-key, the scrollbar thumb and the loading spinner
  glyphs = {
    indent = "│",
    scope = "│",
    list = { tab = "→ ", trail = "·", nbsp = "␣" },
    fold = { open = "▾", close = "▸" },
    diff = "╱",
    prompt = " ",
    keys = { breadcrumb = "»", separator = "→", group = "+" },
    scrollbar = { "•" },
    spinner = { frames = { "◇", "◈", "◆", "◈" }, interval = 140 },
    -- past the end of the buffer, and the lines between windows
    eob = " ",
    split = { vert = "│", horiz = "─" },
  },
  -- the explorer: guides, expanders, folders, the marks for review threads and ground messages,
  -- and the rooms of :Map, left (errors or TODOs inside) or cleared
  tree = {
    indent = "│",
    last = "└",
    collapsed = "▸",
    expanded = "▾",
    folder = { closed = "󰉋", open = "󰝰", empty = "󰉖" },
    thread = "󰍩",
    message = "󰍩",
    left = "□",
    cleared = "■",
  },
  -- the code's own signature: each role takes a derived color (keyword, func, comment) or a palette
  -- slot, plus its style. italic = false strips every italic in the editor
  syntax = {
    keyword = { color = "keyword", style = { "bold" } },
    ["function"] = { color = "func", style = {} },
    type = { color = "lavender", style = {} },
    string = { color = "green", style = {} },
    constant = { color = "peach", style = {} },
    comment = { color = "comment", style = { "italic" } },
    property = { color = "func", style = {} },
  },
  -- the snacks picker layout, see lua/plugins/snacks.lua: "grace", "inventory", "vanity" or "default"
  picker = "default",
  -- the command line popup's glyphs
  cmdline = { icon = "󰆍", search = "󰍉" },
  -- the HUD style, see yggdrasil/hud/views: "roundtable", "inventory" or "wardrobe"
  dashboard = "roundtable",
  -- style: "shimmer", "drip" or "marquee"
  title = { text = "__title__", subtitle = "press any key", color = "#D8B45A", style = "shimmer" },
  -- the now playing panel: progress bar, dividers around the lyrics, marks around the sung line
  music = {
    bar = { done = "━", head = "◈", left = "─" },
    divider = { line = "─", gem = "◈" },
    sung = { "▸ ", " ◂" },
  },
  -- ghostty takes any Ghostty config keys, written to ~/.config/ghostty/yggdrasil, and shaders
  -- names GLSL files under shaders/ that Ghostty stacks in order
  terminal = {
    shaders = {},
    iterm_profile = "Yggdrasil __title__",
    kitty_opacity = 1.0,
    ghostty = { ["background-opacity"] = 1 },
  },
  -- the combat flourishes (yggdrasil/combat): lockon is "reticle", "laser" or "spotlight", reticle the
  -- corners that close on the symbol, then the parry's spark, the big undo's mark, the glyphs a
  -- closed fold picks from and what a modified buffer's tab carries
  combat = {
    lockon = "reticle",
    reticle = { "╭", "╮", "╯", "╰" },
    parry = "󰫢",
    rewind = "󰑟",
    seal = { "󰑺" },
    relic = "◆",
  },
}
