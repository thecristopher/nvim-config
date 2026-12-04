# Combat

`lua/yggdrasil/combat/`: the small flourishes that answer what you just did, drawn from the lore's
`skin.combat` and run on yggdrasil/motion's clock (all of them skip while motion is stilled,
`vim.g.yggdrasil_combat = false` turns them off):

- **Lock on**: `yggdrasil/dive` arms it before F12 (definition, declaration, type definition,
  implementation, the mouse's definition) and the first move into a normal buffer within `ARM_MS`
  locks on to the symbol there (`word_at`, like `<cword>`). `lockon` picks the look: `reticle` (four
  one cell floats with the lore's `reticle` corners closing in, `reticle_box` and `corner_cells`),
  `laser` (a red dot sweeping in from the window's edge, `laser_col`, and the symbol glowing red) or
  `spotlight` (the symbol lit warm and fading)
- **Parry**: `yggdrasil/bestiary` calls `parry(buf)` when an edit clears a diagnostic, the cursor line
  flashes with the lore's `parry` glyph
- **Rewind**: an undo or redo (`travelled` reads the undo tree before and after) of `BIG_UNDO` lines
  or more lights them bottom up (`rewound_to`) and leaves the `rewind` glyph on top for a moment
- **Pulse**: the search match the cursor lands on (`searchcount`, only while `hlsearch` is on) glows
  and fades back to `CurSearch` as the theme set it
- **Coin**: `<leader>ghs` in normal mode sends the lore's currency flying from the cursor to the rune
  counter (`coin_at`, an arc)
- **Pickup**: a push slides a toast in at the bottom left in the lore's `pickup.obtained` line

Closed folds wear one of the lore's `seal` glyphs (`seal_for` picks the same one for the same line,
so Raccoon City's locked doors cycle spade, heart, club and diamond), and bufferline marks a modified
buffer with the lore's `relic`. `:checkhealth yggdrasil` asks every lore for its `skin.combat`.
