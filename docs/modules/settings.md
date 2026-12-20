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

## Workspace profile

`:YggWorkspaceProfile focus` assigns an existing profile to the active Git
worktree (or working directory outside Git) for this Neovim session.
`:YggWorkspaceProfile` reports the assignment and `:YggWorkspaceProfile off`
removes it. Changing the active directory, tab or window follows the active
working directory, restoring the preceding settings when leaving a configured
workspace. These switches are editor-wide while the workspace is active, not
simultaneous per-window settings.

Workspace profiles skip pinned and restart-only switches. They do not write
project files, persist settings or alter agent permissions. Manually flipping a
switch or selecting a normal settings profile clears workspace assignments so
that the explicit choice wins. An assigned workspace profile stops automatic
power switching.

### Remember profiles between launches

Set `vim.g.yggdrasil_workspace_profiles_persist = true` in local options to
remember assignments made through `:YggWorkspaceProfile`. With this option,
`off` also removes the current project's saved assignment. The state file
contains hashed project paths and known profile names only. It is not read
from projects themselves. Disabling the option leaves saved assignments on
disk but does not load them.

A normal switch flip or global profile selection still clears the active
workspace overlays for the current session. Saved assignments are not deleted
by that temporary override and will apply again at the next launch.
