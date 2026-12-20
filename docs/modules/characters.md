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
