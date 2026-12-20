# Claude panel

`lua/yggdrasil/claude_panel/`: the claudecode side panel (`DEFAULT_SHARE` of the editor). `<leader>acF` /
`:ClaudeFullscreen` lets it take the whole editor (the rest folds to its border, `winwidth` drops to
1) and hides the HUD portrait, again to put the layout back with `yggdrasil/resize`. While fullscreen,
focus that lands on a collapsed window (a float closing, a picker looking for its main window) goes
back to Claude so it never gets squeezed, and a new split ends fullscreen and resets the layout
(`on_focus` in its actions). Going fullscreen travels there through the franchise's fog, door or curtain (`yggdrasil.fog.roll`), named
like the panel, unless `vim.g.yggdrasil_summon = false`. `fullscreen()` does the same for the open
panel without toggling, which is how the summoning menu's agent layout opens it (see
[summon](summon.md)). Hiding the panel while fullscreen gives the folded windows their room back.
