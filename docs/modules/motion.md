# Motion

`lua/yggdrasil/motion/`: shared animation engine (tween, ambient loop, highlight fades) on one clock: a
single timer wakes for whoever is due next, beats count from the same epoch so rhythms that share a
period land on the same frame, and it stops when nothing is due. `<leader>um` or `:Motion` stills
everything, the plugins that animate on their own included (`vim.g.snacks_animate` for snacks scroll
and indent, `vim.g.minianimate_disable`, smear's `enabled`), ambient loops stop while unfocused (unless
`motion.loop` gets `unfocused = true`, like the rest's veil, which begins while another app is in
front) and a replaying macro jumps every tween to its last frame. `DURATIONS` (`quick` 220 ms,
`settle` 320 ms) are the shared lengths, and `vim.g.yggdrasil_motion_pace` (0.25 to 1, `paced` in its
actions) quickens every tween at once. It never slows one down, since modules close their floats on
their own timers. Indent guides are snacks.indent, the region's
rainbow in `YggIndent1..6` and the scope in `YggIndentScope` (catppuccin `custom_highlights`),
drawn only on visible lines: indent-blankline recomputed its scope on every cursor move and was the
biggest cost of moving around. `yggdrasil.utils.refresh_statusline()` folds every call in the same tick
into one repaint, so never call `lualine.refresh` directly. The code area stays calm: indent guides
in one quiet tone with only the scope in the accent and no scope animation, rainbow only on
brackets, treesitter context at most 2 lines following the topline on the panel color with a thin
underline instead of a separator row, blame a few spaces after the code after 1.5 s, and `o`/`O`
never continuing a comment.

`skin.presentation.motion` gives each character its own `mode_ms`, `fade_ms`, `save_ms` and
mode reveal `easing`. Chrome passes those durations through the same tween and highlight fade
APIs, so the global motion switch, pace and macro handling apply to every profile.

Character surfaces use finite tweens for notification ornaments, panel entrances and save
instruments. A center motif opens horizontally; tactical and diagonal motifs enter from the
side. Notification bodies remain readable throughout. `:Motion` settles active surfaces at
rest, and closed or replaced surfaces discard their old frames. These effects add no ambient
loop or independent animation timer.
