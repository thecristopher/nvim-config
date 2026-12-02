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
focused). The first pass is the franchise's ambience (Elden Ring's breathing gold bloom, Resident
Evil's security monitor, Elizabeth's follow spot with dust in its beam) and the last one draws the
cursor trail from Ghostty's cursor uniforms (embers, a laser sight, floating hearts), lit in the
cursor's own color so it follows the mode and the region. A trail only plays on jumps of at least 1.5
cell heights. While the shader draws the trail smear-cursor steps aside (`draws_cursor_trail`). The
shaders follow motion's switch, so `<leader>um` and an expedition take them off, and
`vim.g.eldentree_shaders = false` turns them off for good. Turning them on or off is a Ghostty reload,
which drops the images of every tab like any other reload.
