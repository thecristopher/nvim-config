# Terminal

`lua/yggdrasil/terminal/`: OSC 11 paints the terminal background with the region base, iTerm switches to
the skin's profile when `vim.g.yggdrasil_iterm_profiles = true` (profiles in
`terminal/iterm/Yggdrasil.json`), Kitty takes `kitty_opacity` with `vim.g.yggdrasil_kitty_remote =
true`, Ghostty reloads `~/.config/ghostty/yggdrasil` written from the skin's `ghostty` table (macOS
AppleScript, `vim.g.yggdrasil_ghostty_config = true`), only when the file changes. Each nvim leaves
its pid in `yggdrasil_ghostty/` in state and only the last one to leave empties the file. After a
reload `User YggdrasilTerminalSettled` fires and the HUD portraits draw again, sending the image
anew. A reload drops the images of every tab, so the nvim that reloads leaves its pid in
`yggdrasil_ghostty_settled` in state and every other nvim dressing Ghostty polls it and fires the
event too. `:Opacity [90|skin]` or `<leader>uo` overrides the skin's opacity in Kitty and Ghostty,
saved in `yggdrasil_opacity` in state. Any opacity under 1 also writes `background-opacity-cells = true`
(`with_cell_opacity`): Ghostty keeps cells with their own background opaque by default, so every
float on `mantle` read darker than the body around it, which lets the desktop through. The Ghostty file is written atomically (a temp file and a
rename), a suspend only resets OSC 11, and quitting waits at most 500 ms for the reload.

Ghostty also wears the skin's `shaders`: GLSL files under `shaders/<franchise>/` (any franchise's
folder, a character can borrow another's trail), stacked in order as
repeated `custom-shader` lines with `custom-shader-animation = true` (they only run while Ghostty is
focused). Shaders never touch the text at rest: a bloom, scanlines or color fringing made the code
look blurry, so only the cursor trail stays, drawn from Ghostty's cursor uniforms (embers, a laser
sight, floating hearts) in the cursor's own color so it follows the mode and the region. A trail only
plays on jumps of at least 1.5 cell heights. While the shader draws the trail smear-cursor steps
aside (`draws_cursor_trail`). The shaders follow motion's switch, so `<leader>um` and an expedition
take them off, and `vim.g.yggdrasil_shaders = false` turns them off for good. Turning them on or off
is a Ghostty reload, which drops the images of every tab like any other reload.

Every character wears its own trail, scene, font and Neovide particles through `terminal` in its
region's skin (`yggdrasil/skin` merges it over the franchise's, the `ghostty` table and the rest stay):
Malenia's scarlet rot petals falling, Ranni's glintstone stars, Maliketh's black flame, Claire's
sparks off the asphalt, Leon's laser sight, Ada's grappling hook, Wanda's chaos braiding the path,
Shadowheart's dark moon opening where the cursor lands, Psylocke's katana cut with the psychic
butterfly, Magik's stepping discs, Raven's feathers and Mai's fan fire, with Morrigan wearing the hearts and Malevola the fire. The trails share their
helpers by copy (Ghostty has no includes) and all follow the same rules: the cursor's color, jumps
of 1.5 cells or more, and a box around the jump outside which every pixel returns at once.

Each skin's `ghostty` table also dresses the Dock icon (`macos-icon = custom-style` with the
franchise's frame, ghost color and screen gradient). `progress(state, fraction)` sets Ghostty's own
progress bar (`progress_bar`, OSC 9;4) and `notify_desktop(title, body)` posts a desktop notification
(`desktop_notification`, OSC 777, semicolons and control characters turned into spaces), both only
in the terminals of `NATIVE_PROGRESS` and `DESKTOP_NOTIFICATIONS`. `focused()` tells whether the
terminal is in front. Quitting clears the bar.

Ghostty also hangs the backdrop behind the cells (`with_backdrop`, `background-image` with
`cover`): `yggdrasil/backdrop` paints the scene the skin's `terminal.backdrop` names (the franchise's own
when it names none) as an SVG with the region's palette (`backdrop/actions` `SCENES`: the Elden
Ring's broken arcs in a faint golden haze, rain and a red emergency light, velvet curtains, and one
per character, like the rot in bloom, Ranni's moon, the station's beams of light, Shar's dark moon,
the Danger Room's grid, Limbo's stepping disc, Makai's full moon with its bats and castle or the city under Malevola's hellfire),
every bright piece kept at the edges so the middle where the code sits stays plain, signed in the
bottom right corner when the skin carries a signature (`signed`: the name in its color and the
skin's handwritten italic font, like a print), and renders it once
with `rsvg-convert` into `yggdrasil_backdrop/` in state, named after the franchise, the region and
the SVG's hash. The first time it renders in the background and dresses Ghostty when it lands. The body
keeps its background: Ghostty's opacity reaches every cell (`with_cell_opacity`), so the backdrop
shows through that opacity, and every effect that blends (banners, fog, drift, the pixel sprite)
mixes with the page instead of with black, which a cleared body made them do. Only Kitty, which has
no such setting, clears the body's background (`body_groups`) while its chosen opacity is under 1. A region preview (`themes.previewing`)
never reloads Ghostty, only the region that stays does. `vim.g.yggdrasil_backdrop = false` turns it
off.

Each skin can name its `fonts` (`family`, `italic`, `features`): Monaspace patched with Nerd Fonts
(`font-monaspice-nerd-font` in the Brewfile), Xenon for Elden Ring, Krypton for Resident Evil and
Argon for Elizabeth, with the handwritten Radon for italics and texture healing plus ligatures on.
`with_fonts` only swaps a family in when its files are in `~/Library/Fonts` or `/Library/Fonts`
(`font_file_prefix`), so a machine without them keeps the skin's JetBrains Mono.
