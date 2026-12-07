-- How Elizabeth dresses every component: a dressing room. Square frames like a stage set, tabs that
-- slope like a curtain's edge, a vanity mirror ringed with bulbs and her name on a marquee.
return {
  -- Nerd Font glyphs traded for the Yggdrasil Sigils font where it can be drawn (yggdrasil/sigils):
  -- a drawn heart and the spotlight's sparkle
  sigils = { ["󰋑"] = "heart", ["󰆥"] = "sparkle" },
  -- vim.o.winborder, so pickers, hovers and every Yggdrasil float wear it
  border = "single",
  -- wrapped around float titles
  ornament = { "󰋑 ", " 󰋑" },
  -- rounded pills, like the bulbs around her mirror
  statusline = {
    section = { left = "\u{E0B4}", right = "\u{E0B6}" },
    component = { left = "\u{E0B5}", right = "\u{E0B7}" },
  },
  -- bufferline separator_style
  tabs = "slope",
  signs = { error = "󰋔", warn = "▲", hint = "◆", info = "◇" },
  -- statusline, tabs and notifications: a broken heart, the drama masks, her crown and a lipstick
  icons = {
    error = "󰋔",
    warn = "󰴂",
    info = "󰆥",
    hint = "󱎵",
    debug = "󰒄",
    trace = "󰏫",
  },
  -- the cursor's guicursor shapes: it blinks like the bulbs around her mirror
  cursor = {
    normal = "block-blinkwait900-blinkon600-blinkoff300",
    insert = "ver25-blinkwait700-blinkon500-blinkoff250",
    replace = "hor20",
  },
  -- the small marks everywhere else: dotted guides like a hem, hearts for folds and the prompt, and the mirror's bulbs chasing while servers load
  glyphs = {
    indent = "┊",
    scope = "│",
    list = { tab = "› ", trail = "∙", nbsp = "␣" },
    fold = { open = "󰋑", close = "󰋕" },
    diff = "╱",
    prompt = "󰋑 ",
    keys = { breadcrumb = "󰋕", separator = "›", group = "󰋑 " },
    scrollbar = { "◉" },
    spinner = { frames = { "◉○○", "○◉○", "○○◉", "○◉○" }, interval = 160 },
    -- past the end of the buffer, and the lines between windows
    eob = " ",
    split = { vert = "┊", horiz = "┈" },
  },
  -- the explorer: a hem of dotted guides, lipstick notes and hearts that fill once a room is cleared
  tree = {
    indent = "┊",
    last = "╰",
    collapsed = "▸",
    expanded = "▾",
    folder = { closed = "󰉋", open = "󰝰", empty = "󰉖" },
    thread = "󰍩",
    message = "󱎵",
    left = "󰋕",
    cleared = "󰋑",
  },
  -- the code's own signature: keywords in her pinks, bold functions like names in lights, strings
  -- and comments in a soft italic like lines of a script
  syntax = {
    keyword = { color = "pink", style = {} },
    ["function"] = { color = "func", style = { "bold" } },
    type = { color = "mauve", style = {} },
    string = { color = "green", style = { "italic" } },
    constant = { color = "peach", style = {} },
    comment = { color = "comment", style = { "italic" } },
    property = { color = "rosewater", style = {} },
  },
  -- the snacks picker layout, see lua/plugins/snacks.lua: the preview is the vanity mirror
  picker = "vanity",
  -- the command line popup's glyphs: her staff, and the crown for searching
  cmdline = { icon = "󱡄", search = "󰆥" },
  -- which inventory the HUD draws, see yggdrasil/hud/views: her dressing room, the mirror between racks
  dashboard = "wardrobe",
  -- the title screen keeps the franchise's own colors whatever stage you stand on
  title = {
    text = "ELIZABETH",
    subtitle = "Every role, one heart",
    color = "#F2B36B",
    style = "marquee",
    -- the marquee bills tonight's role under her name, glitter falls from the rigging
    header = "Now showing",
    billing = true,
    hint = "press any key, curtain up",
    particles = { glyphs = { "✦", "·", "✧", "·" }, count = 22, direction = "down" },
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
    -- Ghostty wears these once installed (brew install --cask font-monaspice-nerd-font): the warm grotesque of Argon reads like a playbill,
    -- comments and other italics in the handwritten Radon, texture healing and ligatures on
    fonts = {
      family = "MonaspiceAr Nerd Font Mono",
      italic = "MonaspiceRn Nerd Font Mono",
      features = { "calt", "liga", "ss01", "ss02", "ss03", "ss04", "ss05", "ss06", "ss07", "ss08" },
    },
    -- inside Neovide (yggdrasil/neovide): every jump lands with a sonic boom, like a spotlight snapping on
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
  -- the combat flourishes (yggdrasil/combat): the follow spot finding a symbol, a heart for a parry, the
  -- film rewinding on a big undo, the cut scene on a closed fold and a heart on a modified buffer
  combat = {
    lockon = "spotlight",
    reticle = { "┌", "┐", "┘", "└" },
    parry = "󰋑",
    rewind = "󰈰",
    seal = { "󰆐" },
    relic = "󰋑",
  },
}
