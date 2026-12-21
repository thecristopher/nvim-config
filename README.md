# Yggdrasil

[![CI](https://github.com/thecristopher/nvim-config/actions/workflows/ci.yml/badge.svg)](https://github.com/thecristopher/nvim-config/actions/workflows/ci.yml)

A Neovim config shaped like a tree whose branches are worlds. Every week it wakes up in a different one: the Lands Between, Raccoon City, or any franchise you add as a lore folder. The colors, the words, the sounds, the start screen, the way you travel and the way you rest all change with it.

Under the costume it is a full daily editor: native LSP, Snacks pickers, git and PRs without leaving nvim, CI and review threads in the buffer, tests and debugging, Claude Code dressed to match, your music with its lyrics, and coached drills from [back-to-basics](https://github.com/thecristopher/back-to-basics).

[English guide](docs/guide.md) · [Keybindings](docs/guide.md#keys) · [Commands](docs/guide.md#commands)

Open the HUD with `<leader>jh`. Elizabeth uses [Atlas](docs/guide.md#hud-atlas) with one expressive avatar. Elden Ring keeps the Roundtable and Resident Evil keeps its attaché case. Use `:YggHUD classic` or `:YggHUD atlas` to change the current franchise’s layout for this session.

See the [roadmap guide](docs/guide.md#roadmap-reference) for companion portraits, safer Git drafts, ticket workspaces, music and performance controls.

Runs on macOS, Linux and Windows, and also inside Cursor and VS Code.

It used to be called Eldentree, a name that only spoke Elden Ring. The first start after the rename moves everything the old name left behind (state, voices, snapshots, the Ghostty include, Claude Code's theme, the iTerm profiles and the sigils font), and old `vim.g.eldentree_*` switches keep working with a warning until you rename them.

![Malenia](images/portraits/malenia.jpg)

## Daily workflow

| Command | What it opens |
| --- | --- |
| `<leader>pa` / `<leader>pn` | [Campaign](docs/guide.md#campaign-reference) tracks your part of a ticket, including handoffs and linked reviews. |
| `:YggStorage` | Preview retention, check size and make a verified local backup. |
| `:YggAgents` | [Agent activity](docs/guide.md#agents-reference): Claude hooks and terminal observations, with reports labeled as such. |
| `:YggTask` / `:YggTasks` | [Project tasks](docs/guide.md#tasks-reference): choose a command, inspect output and request cancellation. |
| `:YggWorkspaceProfile focus` | [Workspace settings](docs/guide.md#settings-workspace-profile) while the project is active. |
| `:YggKeys` | [Editor mappings](docs/guide.md#leader-reference), including buffer-local shadowing. |
| `:YggDialogue` | [Companion dialogue](docs/guide.md#voice-reference) in compact, immersive or cinematic presentations. |
| `:YggPerformance` | [Performance](docs/guide.md#performance-reference): module timings, memory and runtime counters. |

Atlas opens on [recent projects and active quests](docs/guide.md#hud-landing-screen) at startup. Each universe names its three tabs. Atlas falls back to the world's compact inventory when the window is small. The original HUDs stay available. [Companion declarations](docs/guide.md#characters-reference) share expressions and wardrobe selection without resetting existing affinity.

The commit and PR draft shortcuts, `<leader>pc` and `<leader>pp`, belong to Neovim's editor workflow. They are not requirements for external Claude or Codex CLI sessions. Agent observations do not authorize commands or award approval.

## A look around

The title screen, once a day per franchise and on every switch.

![Elden Ring title screen](images/demo/title.gif)

The start screen is an inventory. Elden Ring opens the Roundtable Hold with its tabs, the item grid and your Sites of Grace.

![Elden Ring HUD](images/demo/hud.gif)

On Resident Evil days it is the STATUS screen, with Claire, her DATA and the COMMAND menu.

![Resident Evil inventory](images/demo/hud_re.gif)

Banners land on commits, PRs, test runs and felled bosses. When you die, the code crumbles into rain behind the banner and comes back as it fades.

![Banners](images/demo/banner.gif)

`:Map` draws the project as the world's map: every folder is a room, red while TODOs or errors are left in it and blue once it is cleared, and `<Tab>` walks from room to room.

![The map of the project](images/demo/map.gif)

Feats unlock as you work and slide in above the statusline. `:Feats` keeps the showcase, and `:Wrapped` tells your year in one card, with your nemesis and the song you played the most.

![Feats and the year card](images/demo/feats.gif)

Whatever Apple Music or Cider is playing sits in the statusline, with the cover and the lyrics a keypress away.

![Now playing panel](images/demo/music.gif)

Every on and off switch lives in one panel, `:Yggdrasil`. `<CR>` flips one on the spot and a profile flips several at once, like focus, which quiets the sound and the celebrations and keeps the work.

![The settings panel and the focus profile](images/demo/switches.gif)

Daily drills come from back-to-basics, coached by the character of the week's region. Here Claire briefs the exercise, a Bedrock one here, and every name and place in it stays in Raccoon City.

![Claire briefs a Bedrock exercise](images/demo/btb_re_coach.png)

Then the fight opens by hand, with the statement beside it and completion off.

![The Bedrock exercise beside its statement](images/demo/btb_re_exercise.png)

On Elden Ring days it is Malenia, and the exercises live in the Lands Between.

![Malenia briefs a Python exercise](images/demo/btb_coach.png)

![The Python exercise beside its statement](images/demo/btb_exercise.png)

## Start here

Installation, daily workflows, Jira, companions, all keybindings and module references
live in the [unified English guide](docs/guide.md).

- [Install](docs/guide.md#install) and [check requirements](docs/guide.md#requirements).
- [Work with files and Git](docs/guide.md#files-and-workspaces).
- [See assigned Jira work and jump to projects](docs/guide.md#jira-work-queue).
- [Meet Scarlet Witch](docs/guide.md#companions-and-rpg) and [preview Triss motion](docs/guide.md#triss-expression-study).
- [Run the checks](docs/guide.md#tests).
