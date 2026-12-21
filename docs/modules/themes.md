# Theme

Theme: catppuccin mocha recolored per region of the franchise in use. Color math lives in
`lua/yggdrasil/themes/actions/`, switch with `<leader>jr` or `:Region`. One region per week, so its
character keeps you company from Monday to Sunday, the same in every repo and every launch
(`of_the_week`, from the week's Monday and the franchise). Picking one with `<leader>jr`, `:Region` or
the HUD holds until the week ends (`yggdrasil_region` in state keeps the week's Monday and the name), and traveling between repos never changes it. `vim.g.yggdrasil_region` pins one
everywhere. Each region has a `character` and a `portrait` in `images/portraits/` (pre-cropped to
828x1008, three times the 276:336 box the layouts use, game art with contrast and color lifted, the
real photos in `PHOTOS` only lightly sharpened) that the hub shows when the file exists. Every
portrait carries 72 DPI in its JFIF header (`stamp_density` in `scripts/portraits.py`, checked by
`tests/yggdrasil/portraits_spec.lua`): ffmpeg wrote its pixel aspect there and snacks, which sizes images
by DPI, drew them a twentieth of their box. A region may also have a `figure`, the whole photo
(662x1186, shaped 331:593 like `FIGURE_RATIO` in `yggdrasil/hud/actions`), which views with
`SHOWS_FIGURES` draw instead of the portrait (`image_for`), like the wardrobe's mirror. The
originals live in `images/` and `scripts/portraits.py` crops them (`FACES` says where each face
sits, `FIGURES` which ones also get a figure). Adding a region means a palette in the lore's
`regions.lua`, plus its `weather` and `bosses` entries. A region may carry its own `hub_messages`,
which the HUD reads instead of the lore's so a role only speaks of its own character: every
Elizabeth role has them, and her shared lines, templates and landmarks name no character. Never hard
code hex colors in plugin specs, read `require("yggdrasil.themes").palette()` so they follow the region.
Each skin has a syntax signature (`skin.syntax`: a color, a derived name or a palette slot, and a
style per role, `italic = false` strips every italic). `yggdrasil/themes/actions.syntax` resolves it so
keyword, function and type stay apart from the error color and from each other. A function whose color is `muted` (saturation under `MUTED_FUNCTION`, the text's own gray) and whose signature gives it no style is drawn in bold, so it never reads like a variable. `derive` gives
`keyword`, `func` (under the text), `comment` (`COMMENT_CONTRAST`, 4.5 on the insert cursor line and
under the parameters), `border` and `search`, so the accent marks focus (cursor number, mode, scope,
titles) instead of every token. Every palette meets `SLOT_FLOORS` (overlay0 3.0, overlay1 4.0,
overlay2 4.5, the accent 4.5 and red 4.5 on its own error background, measured by `slot_contrast`),
so line numbers, delimiters, footers, inlay hints and error messages read in every region: lift a
slot toward the region's `text` when a new palette falls short, never touch the character's hue. The
gutter's fade stops at `GUTTER_FLOOR`. `validate.lua` checks the signature, the hue gap, the comment
contrast and the floors. `franchise_actions_spec` walks every region through every daylight phase:
the code roles read at 4.5 on every tint code sits on (cursor lines, selection, diffs, errors) and
comments at 3.5 on the selection and diffs, and every slot over its floor.

The hour lights the region (`DAYLIGHT`, `daylight`) and darkens it as the day goes on, every
phase built in OKLCH (`themes/actions/oklch.lua`, gamut mapped by lowering only the chroma) from
one main color, the region's accent (`yellow`). Each phase sets the page's lightness (`page`):
the morning (8) is the lightest, dawn (6), noon (12), afternoon (15) and the golden hour (17)
a little darker each, and the night (20) the darkest. `lit_palette` builds the neutrals on that
page with `LADDER`, each slot a lightness `lift` over the base and a share of the main color's
chroma in its hue (`PAGE_TINT` keeps the base's tint in range), so every background and gray wears
the region's color. Every accent keeps its own hue, its lightness and chroma clamped to
`ACCENT_LIGHTNESS` and `ACCENT_CHROMA`, and `readable` raises only its lightness until it reaches
`ACCENT_CONTRAST` (7.2) on the page, so the code reads the same at every hour. The night also dims
the accents by `dim`. A region writes its own night in the lore (`night = { color, palette }`):
`color` is the slot that becomes the main color instead of the accent, and `palette` slots are worn
as they are over everything derived (Shadowheart's moon turns her accent colder, Triss's grace
burns gold). After the light, `lift_to_floors` lifts any slot a leaning base sank under
`SLOT_FLOORS` toward the text. `in_tone_of` pulls a mixed color back into the page's OKLCH hue and
chroma, so HUD cards and brightened text stay in the page's tone. `validate.lua` checks each
region's night the same way it checks the region. Catppuccin compiles per franchise, region and
phase.

`:Daylight` / `<leader>jl` (or `D` on the HUD) holds a phase until midnight instead of the hour's:
`:Daylight dawn`, `morning`, `noon`, `afternoon`, `golden` or `night`, and `:Daylight auto`
lets the hour decide again. The pick lives in `yggdrasil_daylight` in state with its day
(`phase_choice_for`), so it lets go at midnight like the region. With `vim.g.yggdrasil_daylight =
false` there is no light to hold, every hour wears noon, so the command only warns and the HUD leaves the key out.

Character surface colors come from `skin.presentation.surface` palette slots. Chrome tints
floating backgrounds by 6.5% of the primary accent over `mantle`, and keeps titles and severity
text at contrast 4.5 on that surface. The quieter ornament meets 3.0. Native hover and diagnostic
floats share the surface; warnings and errors keep their semantic colors.

The theme loader selects `catppuccin-mocha` explicitly. Neovim 0.13 also ships a
`catppuccin` colorscheme, which can precede the plugin on the runtime path and ignore the
region's palette. The plugin's specific name keeps character colors and syntax in effect.
