-- How the journey dresses every component: thin square frames like a map's, dotted trails for guides,
-- hearts for what is cleared, the portal in the title and her signature in every world. Each region
-- lays its own frame, glyphs and sigils over these.
return {
  -- Nerd Font glyphs traded for the Yggdrasil Sigils font where it can be drawn (yggdrasil/sigils):
  -- a drawn heart, a sparkle, her monogram and her kiss
  sigils = {
    ["󰋑"] = "heart",
    ["󰆥"] = "sparkle",
    ["\u{F0BF9}"] = "monogram",
    ["\u{F0C72}"] = "kiss",
  },
  -- who she is in every world (yggdrasil/signature): her name signed under
  -- the portrait, a lipstick color that never rotates with the region, the monogram that leads every
  -- title and the kiss on every cleared room and every save
  signature = {
    name = "Elizabeth",
    color = "#E0457B",
    monogram = "\u{F0BF9}",
    kiss = "\u{F0C72}",
  },
  -- vim.o.winborder, so pickers, hovers and every Yggdrasil float wear it
  border = "single",
  -- wrapped around float titles
  ornament = { "󰋑 ", " 󰋑" },
  -- rounded pills
  statusline = {
    section = { left = "\u{E0B4}", right = "\u{E0B6}" },
    component = { left = "\u{E0B5}", right = "\u{E0B7}" },
  },
  -- bufferline separator_style
  tabs = "slope",
  -- the gutter wears the same marks as everything in icons, so a warning looks like one everywhere
  signs = { error = "󰋔", warn = "󰈸", hint = "󰏫", info = "󰆥" },
  -- statusline, tabs, tree and notifications: a broken heart, a flame, her crown and a quill
  icons = {
    error = "󰋔",
    warn = "󰈸",
    info = "󰆥",
    hint = "󰏫",
    debug = "󰒄",
    trace = "󰋚",
  },
  -- the cursor's guicursor shapes: it blinks like a campfire
  cursor = {
    normal = "block-blinkwait900-blinkon600-blinkoff300",
    insert = "ver25-blinkwait700-blinkon500-blinkoff250",
    replace = "hor20",
  },
  -- the small marks everywhere else: dotted guides like a trail on a map, hearts for folds and the
  -- prompt, and a moon waxing and waning while servers load
  glyphs = {
    indent = "┊",
    scope = "│",
    list = { tab = "› ", trail = "∙", nbsp = "␣" },
    fold = { open = "󰋑", close = "󰋕" },
    diff = "╱",
    prompt = "󰋑 ",
    keys = { breadcrumb = "󰋕", separator = "›" },
    scrollbar = { "◉" },
    spinner = { frames = { "○", "◔", "◕", "●", "◕", "◔" }, interval = 140 },
    -- past the end of the buffer, and the lines between windows
    eob = " ",
    split = { vert = "┊", horiz = "┈" },
  },
  -- the explorer: a trail of dotted guides, quills for notes and hearts that fill once a room is cleared
  tree = {
    indent = "┊",
    last = "╰",
    collapsed = "▸",
    expanded = "▾",
    folder = { closed = "󰉋", open = "󰝰", empty = "󰉖" },
    thread = "󰍩",
    message = "󰏫",
    -- errors left in a folder wear the region's own glyph, a folder with only TODOs an empty box
    left = "󰋕",
    todo = "󰄱",
    cleared = "󰋑",
  },
  -- the code's own signature: keywords in her pinks, bold functions, strings
  -- and comments in a soft italic like a travel journal
  syntax = {
    keyword = { color = "pink", style = {} },
    ["function"] = { color = "func", style = { "bold" } },
    type = { color = "mauve", style = {} },
    string = { color = "green", style = { "italic" } },
    constant = { color = "peach", style = {} },
    comment = { color = "comment", style = { "italic" } },
    property = { color = "rosewater", style = {} },
  },
  -- the snacks picker layout, see lua/plugins/snacks.lua
  picker = "default",
  -- the command line popup's glyphs: a compass, and a lens for searching
  cmdline = { icon = "󰆋", search = "󰍉" },
  -- which inventory the HUD draws, see yggdrasil/hud/views, the one
  -- behind a screen too small for the Atlas
  dashboard = "roundtable",
  -- the title screen keeps the franchise's own colors whatever world you stand in
  title = {
    text = "YGGDRASIL",
    subtitle = "Many worlds, one road",
    color = "#F2B36B",
    style = "shimmer",
    -- the week's world is written under the name (title.actions.billing), light rises off the tree
    hint = "press any key, take her hand",
    particles = { glyphs = { "✦", "·", "✧", "·" }, count = 22, direction = "up" },
  },
  -- the now playing panel: the progress bar runs like a ribbon, a heart keeps the time
  music = {
    bar = { done = "━", head = "󰋑", left = "─" },
    divider = { line = "─", gem = "󰋑" },
    sung = { "▸ ", " ◂" },
  },
  terminal = {
    -- Ghostty shaders from shaders/, only effects that leave the text alone, like the cursor trail
    shaders = { "elizabeth/cursor_hearts" },
    -- Ghostty wears these once installed (brew install --cask font-monaspice-nerd-font): the warm grotesque of Argon,
    -- comments and other italics in the handwritten Radon, texture healing and ligatures on
    fonts = {
      family = "MonaspiceAr Nerd Font Mono",
      italic = "MonaspiceRn Nerd Font Mono",
      features = { "calt", "liga", "ss01", "ss02", "ss03", "ss04", "ss05", "ss06", "ss07", "ss08" },
    },
    -- inside Neovide (yggdrasil/neovide): every jump lands with a sonic boom, like a portal snapping shut
    neovide = { vfx = "sonicboom", particle_lifetime = 1.0, particle_speed = 10.0, opacity = 0.92 },
    iterm_profile = "Yggdrasil Elizabeth",
    kitty_opacity = 0.92,
    ghostty = {
      ["font-family"] = "JetBrainsMono Nerd Font Mono",
      ["font-style"] = "Medium",
      ["font-size"] = 16,
      -- the Dock icon wears the franchise: the frame, the ghost in the title color and the screen
      -- as a gradient from the bottom up
      ["macos-icon"] = "custom-style",
      ["macos-icon-frame"] = "plastic",
      ["macos-icon-ghost-color"] = "#F2B36B",
      ["macos-icon-screen-color"] = "#14081A,#5A1A4A,#E0609A",
      ["background-opacity"] = 0.88,
      ["background-blur"] = 14,
    },
  },
  -- the combat flourishes (yggdrasil/combat): a reticle finding a symbol, a heart for a parry, time
  -- turning back on a big undo, a seal on a closed fold and a heart on a modified buffer
  -- what flies out of the statusline's heart when she approves (yggdrasil/approval/heart)
  approval = { flies = { "󰋑", "󰋕" } },
  combat = {
    lockon = "reticle",
    reticle = { "┌", "┐", "┘", "└" },
    parry = "󰋑",
    rewind = "󰋚",
    seal = { "◈" },
    relic = "󰋑",
  },
}
