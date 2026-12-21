# Companion registry

Expression sheets are declared in `franchise/lore/elizabeth/companions.lua`.
Other configurations can register a companion with
`require("yggdrasil.voice.characters").register({ id = "claire", name = "Claire", faces = { "neutral", "happy" } })`.
The corresponding files are under `images/companions/claire/`. Use
`:Companion Claire happy` to preview an installed portrait. Unknown or missing
images still fall back to text during dialogue. Registration does not change lore,
voice scripts, memories or affinity.

Outfits declare their folder, unlock predicate and existing state filename.
Triss keeps her original `:TrissOutfit` command, 90 affinity requirement and state.

## Story declarations

`yggdrasil.voice.story_registry` separates narrative lines from the director.
A trusted configuration can call `register({ name = "My Companion", writing =
{ third = "Try the small step first." }, scenes = {} })` with its own original
lines. The director ignores unregistered names; missing special lines fall
back to the normal voice system. Set `chapters = true` to opt into three-page
continuity and `margin_from` to name a particular story partner. A character
may declare a `handoff_suffix` to select a special handoff line when another
companion follows them. The original three roles keep their current writing,
story links and memory keys. No approval or wardrobe data is migrated.

The editor's visual identity belongs to the region's `skin.presentation`, independently of
expression sheets. Elizabeth's twelve roles each declare chrome vocabulary, popup captions,
mode and save timing, and banner details in `franchise/lore/elizabeth/presentation.lua`.
They combine with the existing palette, syntax signature, frame, glyphs and terminal effects.
See [Skin](skin.md) for the fields and a configuration example.

The same profiles now declare visible surfaces: tactical scan reports, central seals,
flower strokes, hexes, diagonal blades, wings and embers. They shape notifications, shared
panels, statusline separators and condition instruments, command popup placement and picker
composition. Preview the current character with `:YggUiPreview`.
