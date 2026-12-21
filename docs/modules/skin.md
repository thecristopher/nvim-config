# Skin

`lua/yggdrasil/skin/`: applies the franchise skin: `vim.o.winborder` (so snacks pickers, hovers and
Yggdrasil floats follow it), the cursor's shapes (`skin.cursor`, turned into `guicursor` by
`yggdrasil/themes/actions`), the small marks in `skin.glyphs` (indent guides and scope, listchars, fold
and diff fill, the lines between windows (`split`) and the mark past the end of the buffer (`eob`),
the picker prompt, which-key's icons, satellite's thumb and noice's spinner, registered as
`yggdrasil`), pushed live into each loaded plugin by `yggdrasil/skin/glyphs.lua` (every push in a pcall,
they reach into plugin internals) while the specs read them on load, diagnostic signs, lualine
separators and bufferline tabs (re-setup from their lazy specs on switch). Never hard code a float
border or a level glyph, use `require("yggdrasil.skin").border()` and `require("yggdrasil.skin").icon(level)`
(`skin.icons`, read by lualine, bufferline and every notification, snacks' own icons stay blank so
the franchise's wins), and `require("yggdrasil.skin").title(text)` for ornamented titles. Every glyph in
a lore, skin or view must exist in the Nerd Font (JetBrainsMono Nerd Font Mono): symbols the font
lacks get drawn by the terminal from another font with a different weight and size. Prefer the `md-`
Material icons (the grace is `md-star_four_points`, the petals `md-flower`). The only exception is
RE's `₧`, the merchant's currency, which has no icon. On `YggdrasilFranchise` the skin re-setups
lualine and bufferline after `forget_resolved_opts` drops lazy's cached opts, so the new franchise's
separators and tabs really apply. BMP Private Use glyphs (U+E000 to U+F8FF) get lost when written as
literal text: prefer `md-` glyphs and write a needed PUA glyph as a Lua escape (`"\u{E0BC}"`).
`tests/yggdrasil/glyphs_spec.lua` fails on any icon, glyph, sign or symbol key left `""` or `" "` outside
its allow list.

A skin may carry a `signature` (`name`, `color`, `monogram`, `kiss`): the person under every region,
like Elizabeth under her roles. `signed` in the actions lays it over whatever the region chose, after
`for_region`, so the monogram leads every title (`ornament[1]`, the region keeps the right side) and
the kiss marks every cleared room (`tree.cleared`). `yggdrasil/signature` paints `YggSignature`
(italic, the handwritten name) and `YggSignatureMark` from its color, which never rotates with the
region and is only lifted until it reads on the page. The wardrobe HUD signs under the portrait and
the light meter kisses every save. Map both glyphs in the skin's `sigils`.

Every region can dress the skin its own way with a `skin` table in its lore's `regions.lua`, naming
only the pieces it changes (its frame, the glyph on every title, the prompt and spinner, the command
line, combat, the explorer's rooms, the music bar, the syntax signature and its own `sigils`).
`for_region` in the actions lays it over the franchise's: maps merge key by key, lists and plain
values are replaced whole, so a three frame spinner never mixes with a four frame one.
`follow_region` keeps every franchise's skin as its lore wrote it and refills the lore's skin table
in place, so every module holding it reads the region's pieces, then wears the sigils again.
`yggdrasil/themes` calls it on every region change before the colors load, previews included, so the
`:Region` picker shows each region's frame while you scroll. Each character's pieces come from its
lore: for Elizabeth's roles read the region's `coach_note` first (her Psylocke is Kwannon, her Triss
is a Tarnished of his own).

Borders must be supported by every plugin: `rounded`, `double`, `single`, `solid`, `shadow` or `none`.
Franchise validation checks region borders too, since `nvim-ufo` rejects `bold`.
