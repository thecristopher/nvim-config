# Settings

`lua/yggdrasil/settings/`: every on and off switch Yggdrasil reads from `vim.g.yggdrasil_*`, in one panel.
`:Yggdrasil` or `<leader>jo` opens it, `<CR>` or `<Space>` flips the switch under the cursor and its
module follows at once (motion fires `User YggdrasilMotion`, the boss refreshes, the terminal
dresses again). `:Yggdrasil <switch>` flips one without the panel.

`SWITCHES` in its actions lists them by group, and a spec fails when one names a switch no module
reads. A switch marked `restart` (sigils, daylight, claude_ui) is read once at startup, the panel
tags it `next start`.

Choices are kept in `yggdrasil_settings.json` in state and set at startup, before any other module
(`settings` is first in `ORDER`). A switch init.lua sets itself is pinned: init.lua keeps the last
word, the panel tags it `init.lua`, and a flip lasts only the session.

Profiles flip several switches at once (`PROFILES`): `focus` (no sound, voices or celebrations),
`pairing` (quiet and plain for a shared screen) and `demo` (everything on). `:Yggdrasil profile
<name>`, `<leader>jp` or `p` in the panel wears one, and what it changed is kept in `before` so
`:Yggdrasil profile off` brings every switch back. Wearing a second profile keeps the first one's
`before`. An expedition still hushes sound and motion on its own, on top of any profile.

`:checkhealth yggdrasil` reports each visual layer under "Visual layers" (animations, cursor trail
shaders, the sigils font, the backdrop, Neovide), and why it is off when it is.

The performance profiles are `cinematic`, `balanced` and `battery`. Use
`:Yggdrasil profile auto` for session-only power switching. See the
[power controls](roadmap.md#automatic-power-switching).
