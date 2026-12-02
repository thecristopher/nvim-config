# Terminal

`lua/core/terminal/`: OSC 11 paints the terminal background with the region base, iTerm switches to
the skin's profile when `vim.g.eldentree_iterm_profiles = true` (profiles in
`terminal/iterm/Eldentree.json`), Kitty takes `kitty_opacity` with `vim.g.eldentree_kitty_remote =
true`, Ghostty reloads `~/.config/ghostty/eldentree` written from the skin's `ghostty` table (macOS
AppleScript, `vim.g.eldentree_ghostty_config = true`), only when the file changes. Each nvim leaves
its pid in `eldentree_ghostty/` in state and only the last one to leave empties the file. After a
reload `User EldentreeTerminalSettled` fires and the HUD portraits draw again, sending the image
anew. A reload drops the images of every tab, so the nvim that reloads leaves its pid in
`eldentree_ghostty_settled` in state and every other nvim dressing Ghostty polls it and fires the
event too. `:Opacity [90|skin]` or `<leader>uo` overrides the skin's opacity in Kitty and Ghostty,
saved in `eldentree_opacity` in state. The Ghostty file is written atomically (a temp file and a
rename), a suspend only resets OSC 11, and quitting waits at most 500 ms for the reload.

Ghostty also wears the skin's `shaders`: GLSL files under `shaders/<franchise>/`, stacked in order as
repeated `custom-shader` lines with `custom-shader-animation = true` (they only run while Ghostty is
focused). Shaders never touch the text at rest: a bloom, scanlines or color fringing made the code
look blurry, so only the cursor trail stays, drawn from Ghostty's cursor uniforms (embers, a laser
sight, floating hearts) in the cursor's own color so it follows the mode and the region. A trail only
plays on jumps of at least 1.5 cell heights. While the shader draws the trail smear-cursor steps
aside (`draws_cursor_trail`). The shaders follow motion's switch, so `<leader>um` and an expedition
take them off, and `vim.g.eldentree_shaders = false` turns them off for good. Turning them on or off
is a Ghostty reload, which drops the images of every tab like any other reload.

Each skin's `ghostty` table also dresses the Dock icon (`macos-icon = custom-style` with the
franchise's frame, ghost color and screen gradient). `progress(state, fraction)` sets Ghostty's own
progress bar (`progress_bar`, OSC 9;4) and `notify_desktop(title, body)` posts a desktop notification
(`desktop_notification`, OSC 777, semicolons and control characters turned into spaces), both only
in the terminals of `NATIVE_PROGRESS` and `DESKTOP_NOTIFICATIONS`. `focused()` tells whether the
terminal is in front. Quitting clears the bar.

Ghostty also hangs the franchise's backdrop behind the cells (`with_backdrop`, `background-image`
with `cover`): `core/backdrop` paints a scene per franchise as an SVG with the region's palette
(`backdrop/actions`: the Elden Ring's broken arcs in a faint golden haze in the top right corner,
rain and a red emergency light, velvet curtains with a faint glow on the floor),
every bright piece kept at the edges so the middle where the code sits stays plain, and renders it once
with `rsvg-convert` into `eldentree_backdrop/` in state, named after the franchise, the region and
the SVG's hash. The first time it renders in the background and dresses Ghostty when it lands. While
a backdrop shows the body clears its background like a see through opacity does
(`follow_backdrop`), and loses it when the backdrop goes. A region preview (`themes.previewing`)
never reloads Ghostty, only the region that stays does. `vim.g.eldentree_backdrop = false` turns it
off.

Each skin can name its `fonts` (`family`, `italic`, `features`): Monaspace patched with Nerd Fonts
(`font-monaspice-nerd-font` in the Brewfile), Xenon for Elden Ring, Krypton for Resident Evil and
Argon for Elizabeth, with the handwritten Radon for italics and texture healing plus ligatures on.
`with_fonts` only swaps a family in when its files are in `~/Library/Fonts` or `/Library/Fonts`
(`font_file_prefix`), so a machine without them keeps the skin's JetBrains Mono.
