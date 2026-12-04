# Resize

`lua/yggdrasil/resize/`: resizing every window. Hovering a border with a window across it lights it and
draws a handle the mouse drags through (the statusline under the lowest window never gets one),
placed from the window's geometry so it rides the border while it moves. `<leader>sw` / `:Resize`
lights the borders hjkl will move and moves them (shift for bigger steps, `=` resets), `<leader>se`
/ `:ResizeReset` puts the tree and the Claude panel at their defaults and equalizes the rest. The
tree stays between `TREE_MIN` and `TREE_MAX` whatever moved it, except while Claude is fullscreen.

When the terminal changes size the layout waits `SETTLE_MS` for it to hold still. A Ghostty reload
lays its fonts out again and can bounce the size and back, and nvim hands the columns around on the
way (the Claude panel at the edge squashed to one and grown back wider). So when the size settles
where it started, the splits go back to the sizes they had before (kept on `WinResized`, `WinNew`,
`WinClosed` and `TabEnter`) as long as they are the same windows, and only a real new size resets
the layout.
