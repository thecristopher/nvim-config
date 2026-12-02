# Sigils

`lua/core/sigils/`: the franchises' own marks drawn as real glyphs in `fonts/EldentreeSigils.otf`,
one cell wide, from U+10E000 in the Supplementary Private Use Area B, which no Nerd Font uses.
`scripts/sigils.py` draws them from polygons (grace, ring, rune, herb, drop, key, heart, mask,
sparkle, then one per character: rot_flower, crescent, flame, wing, badge, butterfly, tiara,
eclipse, blade, disc, gem, fan, always added at the end so the earlier codepoints never move) and builds the font with fontTools (`python3 -m pip install fonttools`). `NAMES` in its
actions keeps the same order, and a spec reads the script to hold both lists together.

Each skin's `sigils`, and each region's (merged over its franchise's), maps a Nerd Font glyph to a sigil (`{ ["󰫢"] = "grace" }`). When the terminal is
Ghostty and the font is in `~/Library/Fonts` or `/Library/Fonts` (`./scripts/install.sh` copies it
there), `wear` trades that glyph for the sigil in every string of the skin, once per lore and
before core/skin dresses anything, so the prompt, the level icons, the command line and every other
place that used the glyph draw the sigil. Anywhere else the skin keeps its Nerd Font glyphs, so the
skins still only name glyphs the Nerd Font has. core/terminal maps the range to the font with
`font-codepoint-map` (`codepoint_map`), which Ghostty only reads for new tabs.
`vim.g.eldentree_sigils = false` keeps the Nerd Font glyphs.
