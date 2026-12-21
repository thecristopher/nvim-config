# Banners

`lua/yggdrasil/banner/`: confirmations for commits, PRs, `:Trial`, arrivals and long fights
with errors. Preview with `:Banner felled|great|died|grace|cleansed`.

The character's universe selects the words, frame and animation, including inside Elizabeth:

| World | Victory | Presentation |
| --- | --- | --- |
| Elden Ring | ENEMY FELLED | Gold band, staggered letters and cinematic bars |
| Resident Evil | THREAT NEUTRALIZED | Status report with a scan from left to right |
| Baldur's Gate 3 | ENCOUNTER WON | Ornamental seal revealing from the center |
| Marvel | VILLAIN DEFEATED | Comic panel with a quick entrance |
| DC | THREAT CONTAINED | Comic panel with a slower entrance |
| Fatal Fury | K.O. | Arena stripes and an immediate announcement |
| Darkstalkers | PREY VANQUISHED | Crescent seal with a slow reveal |
| Dispatch | CALL RESOLVED | Dispatch field report |

Each world also supplies defeat, major victory, arrival and cleansing. Profiles live in
`banner/actions/profiles.lua`. Unknown worlds keep their lore's `banners` and `banner_styles`.
Per-call overrides still win. Region and zone titles retain their quiet presentation.

Use `:Banner felled marvel`, `:Banner great baldurs_gate_3` or `:Banner died resident_evil`
to preview a world without changing the active character or earning rewards.

Elden Ring's defeat crumbles the code into cellular-automaton rain; `vim.g.yggdrasil_rain = false`
disables it. Resident Evil's defeat fades to black with dripping letters. Elizabeth's fallback
keeps its CUT! slate. Other worlds use their own frames without crumbling the code.
Subtitles stay below drips; defeat previews have no subtitle. Motion and banner toggles still apply.

After the world profile, a character can add `skin.presentation.banners.style` and
`skin.presentation.banners.kinds[kind]`. These can change the emblem, reveal, report label,
color or timing while retaining the world's words and rendering engine. Per-call overrides
still win. Elizabeth's profiles give Shadowheart a moon seal, Malenia a slower central bloom,
Ada a covert report and Jill a S.T.A.R.S. report. Region and zone announcements ignore the
shared personal style, keeping their quiet presentation.
