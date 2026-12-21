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

A region's `skin.presentation` dresses the shared UI with its character's words and timing.
`skin.chrome()` merges `presentation.chrome` over the franchise's vocabulary, and
`skin.presentation()` resolves the settings without changing the lore. Elizabeth's twelve
roles declare their profiles in `franchise/lore/elizabeth/presentation.lua`, referenced by
`regions.lua`. Other franchises keep their existing presentation unless they declare one.

```lua
skin = {
  presentation = {
    chrome = {
      modes = { normal = "READY", insert = "ENGAGE" },
      notify = { info = "All clear", error = "Critical condition" },
      cmdline = "Radio command",
      search = "Sweep the room",
    },
    motion = { mode_ms = 70, fade_ms = 110, save_ms = 480, easing = "out_cubic" },
    notify = { title_pos = "left", caption = "S.T.A.R.S." },
    banners = { style = { label = "S.T.A.R.S. / TACTICAL REPORT", letter_ms = 120 } },
  },
}
```

Every field is optional. Maps merge with the franchise's words; shared motion defaults are
150 ms for the mode reveal, 220 ms for its color fade and 740 ms for the save glint.
`title_pos` is `left`, `center` or `right`; the caption signs the popup footer, with the time
kept beside it for warnings and errors. The shared motion switch and pace still apply.
`banners.style` dresses celebrations; `banners.kinds` overrides individual kinds. Explicit
per-call banner fields win last. Region and zone announcements keep their quiet timings
unless named in `banners.kinds`. Preview a character with `:Region`, then `:Banner felled`.

`presentation.surface` controls the visible character treatment. Elizabeth's roles declare
one alongside their vocabulary. `motif` selects `scan`, `seal`, `bloom`, `hex`, `slash`,
`wings` or `ember`; `mark` is the character's glyph. `accent` and `secondary` name palette
slots. Floating backgrounds take a small tint of the accent; titles and semantic colors
are lifted toward the palette's text when needed for contrast.

`border` names a supported native border. `separators` selects `flat`, `round`, `pointed`
or `slant` statusline sections. `enter_ms` controls panel entrances and notification
ornaments. Notifications retain their complete message below two masthead rows; the
ornament animates without concealing text, and links retain their correct rows.

`command_row` is a screen percentage, `command_width` a minimum width in cells. The command
popup gains breathing room except in tactical profiles and short terminals. `picker`
selects `inventory`, `grace` or `vanity`; `picker_width`, `picker_height` and `preview_width`
are fractions. Below 120 columns, pickers retain their vertical fallback.

`states` may name `fine`, `changed`, `saved`, `warning` and `error`. The statusline draws a
condition instrument with the character's motif, folds or drains it with diagnostics and
fills it briefly after a save. Errors and warnings take precedence over save feedback.
It appears from 100 columns, with a compact instrument below 130. Its colors retain severity.

`:YggUiPreview` opens a live character card and sample notification. Configure these fields
in the region's skin. Set `vim.g.yggdrasil_character_ui = false` before startup to retain
the earlier geometry and state mechanics. `:Motion` stills entrances and ornaments at their
finished frame. Other franchises keep their current surfaces unless they opt in with a profile.
