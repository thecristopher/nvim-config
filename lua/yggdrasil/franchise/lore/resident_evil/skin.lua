-- How Raccoon City dresses every component: the inventory HUD, hard double frames and solid blocks.
return {
  -- Nerd Font glyphs traded for the Yggdrasil Sigils font where it can be drawn (yggdrasil/sigils):
  -- the save room's typewriter key and a real herb
  sigils = { ["󰼭"] = "key", ["󰌪"] = "herb" },
  -- vim.o.winborder, so pickers, hovers and every Yggdrasil float wear it
  border = "double",
  -- wrapped around float titles, like the tabs of the inventory screen
  ornament = { "▐ ", " ▌" },
  statusline = {
    section = { left = "▌", right = "▐" },
    component = { left = "│", right = "│" },
  },
  -- bufferline separator_style
  tabs = "thick",
  signs = { error = "󰂧", warn = "▲", hint = "◆", info = "◇" },
  -- statusline, tabs and notifications: the ECG pulse, an alarm, the typewriter's files and a green herb
  icons = {
    error = "󰗶",
    warn = "󰀦",
    info = "󰼭",
    hint = "󰌪",
    debug = "󰒄",
    trace = "󰏫",
  },
  -- the cursor's guicursor shapes: the typewriter's caret underlines what you type
  cursor = { normal = "block", insert = "hor15", replace = "block-blinkon200-blinkoff200" },
  -- the small marks everywhere else: hard guides, a quiet dot where whitespace trails, the save room's arrows and a tape reel spinning
  glyphs = {
    indent = "┆",
    scope = "┃",
    list = { tab = "▸ ", trail = "·", nbsp = "␣" },
    fold = { open = "▼", close = "▶" },
    diff = "░",
    prompt = "▶ ",
    keys = { breadcrumb = "▶", separator = "▸", group = "▪ " },
    scrollbar = { "▀", "▄" },
    spinner = { frames = { "▖", "▘", "▝", "▗" }, interval = 100 },
    -- past the end of the buffer, and the lines between windows
    eob = " ",
    split = { vert = "║", horiz = "═" },
  },
  -- the explorer: hard guides like the map's corridors, typewriter files and rooms marked on the map
  tree = {
    indent = "┆",
    last = "└",
    collapsed = "▶",
    expanded = "▼",
    folder = { closed = "󰉋", open = "󰝰", empty = "󰉖" },
    thread = "󰍩",
    message = "󰼭",
    left = "\u{F0027}",
    cleared = "\u{F0132}",
  },
  -- the code's own signature: a typewriter writes upright, so no italics anywhere, bold keywords and
  -- types stamped on the page, strings in herb green
  syntax = {
    italic = false,
    keyword = { color = "keyword", style = { "bold" } },
    ["function"] = { color = "func", style = {} },
    type = { color = "sky", style = { "bold" } },
    string = { color = "green", style = {} },
    constant = { color = "peach", style = {} },
    comment = { color = "comment", style = {} },
    property = { color = "func", style = {} },
  },
  -- the snacks picker layout, see lua/plugins/snacks.lua: the item list beside what you examine
  picker = "inventory",
  -- the command line popup's glyphs
  cmdline = { icon = "󰌌", search = "󰍉" },
  -- which inventory the HUD draws, see yggdrasil/hud/views
  dashboard = "inventory",
  -- the title screen keeps the franchise's own colors whatever region you stand in
  title = {
    text = "RESIDENT EVIL",
    subtitle = "Enter the survival horror",
    color = "#C8202C",
    style = "drip",
    -- the subtitle typed at a typewriter, ash from the burning city falling past the worn sign
    typewriter = true,
    hint = "PRESS ANY KEY",
    particles = {
      glyphs = { "·", "˙", "·", "∙" },
      count = 34,
      direction = "down",
      tone = "overlay1",
    },
  },
  -- the now playing panel: the progress bar fills one block at a time, dividers frame the lyrics
  -- and the marks wrap the sung line
  music = {
    bar = { done = "█", head = "▶", left = "░" },
    divider = { line = "═", gem = "■" },
    sung = { "▶ ", " ◀" },
  },
  terminal = {
    -- Ghostty shaders from shaders/, only effects that leave the text alone, like the cursor trail
    shaders = { "resident_evil/cursor_laser" },
    -- Ghostty wears these once installed (brew install --cask font-monaspice-nerd-font): the mechanical Krypton reads like a typewriter at a save room,
    -- comments and other italics in the handwritten Radon, texture healing and ligatures on
    fonts = {
      family = "MonaspiceKr Nerd Font Mono",
      italic = "MonaspiceRn Nerd Font Mono",
      features = { "calt", "liga", "ss01", "ss02", "ss03", "ss04", "ss05", "ss06", "ss07", "ss08" },
    },
    -- inside Neovide (yggdrasil/neovide): the cursor fires like a railgun
    neovide = { vfx = "railgun", particle_lifetime = 0.8, particle_speed = 18.0, opacity = 0.98 },
    iterm_profile = "Yggdrasil Resident Evil",
    kitty_opacity = 0.96,
    ghostty = {
      ["font-family"] = "JetBrainsMono Nerd Font Mono",
      ["font-style"] = "SemiBold",
      ["font-size"] = 16,
      -- the Dock icon wears the franchise: the frame, the ghost in the title color and the screen
      -- as a gradient from the bottom up
      ["macos-icon"] = "custom-style",
      ["macos-icon-frame"] = "beige",
      ["macos-icon-ghost-color"] = "#E8E2D4",
      ["macos-icon-screen-color"] = "#0A0404,#3A0A0C,#C8202C",
      ["background-opacity"] = 0.96,
      ["background-blur"] = false,
    },
  },
  -- the combat flourishes (yggdrasil/combat): the laser sight on a symbol, the knife parry, the tape
  -- rewinding on a big undo, the locked doors (spade, heart, club, diamond) and the herb a modified
  -- buffer carries
  combat = {
    lockon = "laser",
    reticle = { "┏", "┓", "┛", "┗" },
    parry = "󰧻",
    rewind = "󰨛",
    seal = { "󰣑", "󰣐", "󰣎", "󰣏" },
    relic = "󰌪",
  },
}
