-- How the Lands Between dress every component: soft rounded frames, gold ornaments, a quiet statusline.
return {
  -- Nerd Font glyphs traded for the Yggdrasil Sigils font where it can be drawn (yggdrasil/sigils):
  -- the grace becomes a drawn guidance of grace
  sigils = { ["󰫢"] = "grace" },
  -- vim.o.winborder, so pickers, hovers and every Yggdrasil float wear it
  border = "rounded",
  -- wrapped around float titles
  ornament = { "◈ ", " ◈" },
  -- slanted edges, cut like the tabs above them
  statusline = {
    section = { left = "\u{E0BC}", right = "\u{E0BA}" },
    component = { left = "\u{E0BD}", right = "\u{E0BB}" },
  },
  -- bufferline separator_style
  tabs = "slant",
  -- the gutter stays empty, tiny-inline-diagnostic speaks for the errors
  signs = { error = " ", warn = " ", hint = " ", info = " " },
  -- statusline, tabs and notifications: death, a warning, the grace's guidance and the rot's bloom
  icons = {
    error = "󰚌",
    warn = "󰀪",
    info = "󰫢",
    hint = "󰧰",
    debug = "󰒄",
    trace = "󰏫",
  },
  -- the cursor's guicursor shapes: a thin blade while writing
  cursor = { normal = "block", insert = "ver25", replace = "hor20" },
  -- the small marks everywhere else: dashed guides like a golden thread, the grace at the prompt and a gem that turns while servers load
  glyphs = {
    indent = "╎",
    scope = "│",
    list = { tab = "› ", trail = "·", nbsp = "␣" },
    fold = { open = "󰅀", close = "󰅂" },
    diff = "╱",
    prompt = "󰫢 ",
    keys = { breadcrumb = "›", separator = "→", group = "◇ " },
    scrollbar = { "◆" },
    spinner = { frames = { "◇", "◈", "◆", "◈" }, interval = 140 },
    -- past the end of the buffer, and the lines between windows
    eob = " ",
    split = { vert = "│", horiz = "─" },
  },
  -- the explorer: golden threads, the grace on ground messages and rooms lit once cleared
  tree = {
    indent = "│",
    last = "╰",
    collapsed = "󰅂",
    expanded = "󰅀",
    folder = { closed = "󰉋", open = "󰝰", empty = "󰉖" },
    thread = "󰍩",
    message = "󰫢",
    left = "◇",
    cleared = "◆",
  },
  -- the code's own signature: gold italic keywords like an inscription, functions a step under the
  -- text, lavender types, comments in a quiet italic
  syntax = {
    keyword = { color = "keyword", style = { "italic" } },
    ["function"] = { color = "func", style = {} },
    type = { color = "lavender", style = { "italic" } },
    string = { color = "green", style = {} },
    constant = { color = "peach", style = {} },
    comment = { color = "comment", style = { "italic" } },
    property = { color = "func", style = {} },
  },
  -- the snacks picker layout, see lua/plugins/snacks.lua: results over the prompt like a grace menu
  picker = "grace",
  -- the command line popup's glyphs
  cmdline = { icon = "󰫢", search = "◎" },
  -- which inventory the HUD draws, see yggdrasil/hud/views
  dashboard = "roundtable",
  -- the title screen keeps the franchise's own colors whatever region you stand in
  title = {
    text = "ELDEN RING",
    subtitle = "Arise now, ye Tarnished",
    color = "#D8B45A",
    style = "shimmer",
    -- the subtitle set between rules like a line of lore, embers of grace rising around the ring
    gem = "◈",
    hint = "Press any button",
    particles = { glyphs = { "·", "∙", "•", "·" }, count = 26, direction = "up" },
  },
  -- the now playing panel: the progress bar runs like a gold thread, dividers frame the lyrics
  -- and the marks wrap the sung line
  music = {
    bar = { done = "━", head = "◈", left = "─" },
    divider = { line = "─", gem = "◈" },
    sung = { "▸ ", " ◂" },
  },
  terminal = {
    -- Ghostty shaders from shaders/, only effects that leave the text alone, like the cursor trail
    shaders = { "elden_ring/cursor_embers" },
    -- Ghostty wears these once installed (brew install --cask font-monaspice-nerd-font): the slab serif of Xenon reads like an inscription,
    -- comments and other italics in the handwritten Radon, texture healing and ligatures on
    fonts = {
      family = "MonaspiceXe Nerd Font Mono",
      italic = "MonaspiceRn Nerd Font Mono",
      features = { "calt", "liga", "ss01", "ss02", "ss03", "ss04", "ss05", "ss06", "ss07", "ss08" },
    },
    -- inside Neovide (yggdrasil/neovide): golden motes rise from the cursor like the grace's light
    neovide = { vfx = "pixiedust", particle_lifetime = 1.6, particle_speed = 6.0, opacity = 0.94 },
    iterm_profile = "Yggdrasil Elden Ring",
    kitty_opacity = 0.93,
    ghostty = {
      ["font-family"] = "JetBrainsMono Nerd Font Mono",
      ["font-style"] = "Light",
      ["font-size"] = 16,
      -- the Dock icon wears the franchise: the frame, the ghost in the title color and the screen
      -- as a gradient from the bottom up
      ["macos-icon"] = "custom-style",
      ["macos-icon-frame"] = "chrome",
      ["macos-icon-ghost-color"] = "#D8B45A",
      ["macos-icon-screen-color"] = "#0E0A06,#3A2A12,#8A6A2A",
      ["background-opacity"] = 0.90,
      ["background-blur"] = 8,
    },
  },
  -- the combat flourishes (yggdrasil/combat): the lock on reticle closing on a symbol, the parry's spark,
  -- the time ripple of a big undo, the seal on a closed fold and the relic a modified buffer carries
  combat = {
    lockon = "reticle",
    reticle = { "╭", "╮", "╯", "╰" },
    parry = "󰫢",
    rewind = "󰑟",
    seal = { "󰑺" },
    relic = "◆",
  },
}
