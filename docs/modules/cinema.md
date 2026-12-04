# Cinema

`lua/yggdrasil/cinema/`: moments shot like a game's cutscenes, on yggdrasil/motion's clock, so they all skip
while motion is stilled. `vim.g.yggdrasil_cinema = false` turns the moments off. Pure logic lives in
`cinema/actions`, each effect in its own file:

- **Letterbox** (`letterbox.lua`): the banners in `LETTERBOX_KINDS` (felled, great) play inside two
  bars on `crust` that slide in from the top and the bottom (`letterbox_rows`, `LETTERBOX_SHARE` of
  the screen each), hold and slide out with the banner. The bars sit at zindex 240, under the
  banner's 250
- **Damage numbers** (`damage.lua`): `yggdrasil/bestiary` calls `damage(buf, kills, name_of)` when an edit
  fells diagnostics. The strongest foes (`strongest`, at most `DAMAGE_MAX`) pop their damage (`damage`,
  100 to 999 and the same for the same foe) and their name from the lore's `bestiary.enemies` right
  after the end of the cursor line, float up `DAMAGE_RISE` rows and fade, a `DAMAGE_STAGGER` apart
- **Transition** (`transition.lua`): `BufLeave` remembers the page a window shows (its visible lines,
  left column and text area), and when the same window shows another buffer (`transitions`) that page
  stays on top in a float with treesitter colors and burns away left to right: a slanted front
  (`burnt`, `BURN_SLANT`) with a ragged edge per row (`ragged_edges`) and glowing `BURN` glyphs in
  red, peach and yellow. Burnt cells turn fully see through (`YggBurnt`, `blend = 100`), so the new
  buffer shows underneath. The gutter is never covered
- **Lantern** (`lantern.lua`): `:Lantern` or `<leader>ul` leaves `LANTERN_LIT` lines either side of
  the cursor in full light and darkens the rest of the visible lines in steps (`lantern_level`,
  `LANTERN_KEEP`), above every syntax color. Off until lit, and it does not follow motion's switch
