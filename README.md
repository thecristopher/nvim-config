# Yggdrasil

[![CI](https://github.com/thecristopher/nvim-config/actions/workflows/ci.yml/badge.svg)](https://github.com/thecristopher/nvim-config/actions/workflows/ci.yml)

A Neovim config shaped like a tree whose branches are worlds. Elizabeth crosses them with you: every week you wake up together in another of its worlds, and in each one she lives as one of its own: Aelith in Limgrave, Shadowheart in the Shadowfell and Magik in Limbo. Any franchise you add as a lore folder joins the turns. The colors, the words, the sounds, the start screen, the way you travel and the way you rest all change with it.

Under the adventure it is a full daily editor: native LSP, Snacks pickers, git and PRs without leaving nvim, CI and review threads in the buffer, tests and debugging, Claude Code dressed to match, your music with its lyrics, and coached drills from [back-to-basics](https://github.com/thecristopher/back-to-basics).

[English guide](docs/guide.md) · [Keybindings](docs/guide.md#keys) · [Commands](docs/guide.md#commands)

Open the HUD with `<leader>jh`. It opens [Atlas](docs/guide.md#hud-atlas), with the week's world alive over your projects. Use `:YggHUD classic` or `:YggHUD atlas` to change the layout for this session.

See the [roadmap guide](docs/guide.md#roadmap-reference) for companion portraits, safer Git drafts, ticket workspaces, music and performance controls.

Runs on macOS, Linux and Windows, and also inside Cursor and VS Code.

It used to be called Eldentree, a name that only spoke Elden Ring. The first start after the rename moves everything the old name left behind (state, voices, snapshots, the Ghostty include, Claude Code's theme, the iTerm profiles and the sigils font), and old `vim.g.eldentree_*` switches keep working with a warning until you rename them.

## Daily workflow

| Command                      | What it opens                                                                                                           |
| ---------------------------- | ----------------------------------------------------------------------------------------------------------------------- |
| `<leader>pa` / `<leader>pn`  | [Campaign](docs/guide.md#campaign-reference) tracks your part of a ticket, including handoffs and linked reviews.       |
| `:YggStorage`                | Preview retention, check size and make a verified local backup.                                                         |
| `:YggAgents`                 | [Agent activity](docs/guide.md#agents-reference): Claude hooks and terminal observations, with reports labeled as such. |
| `:YggTask` / `:YggTasks`     | [Project tasks](docs/guide.md#tasks-reference): choose a command, inspect output and request cancellation.              |
| `:YggWorkspaceProfile focus` | [Workspace settings](docs/guide.md#settings-workspace-profile) while the project is active.                             |
| `:YggKeys`                   | [Editor mappings](docs/guide.md#leader-reference), including buffer-local shadowing.                                    |
| `:YggDialogue`               | [Companion dialogue](docs/guide.md#voice-reference) in compact, immersive or cinematic presentations.                   |
| `:YggPerformance`            | [Performance](docs/guide.md#performance-reference): module timings, memory and runtime counters.                        |

Atlas opens on [recent projects and active quests](docs/guide.md#hud-landing-screen) at startup. Each universe names its three tabs. Atlas falls back to the world's compact inventory when the window is small. The original HUDs stay available. [Companion declarations](docs/guide.md#characters-reference) share expressions and wardrobe selection without resetting existing affinity.

The commit and PR draft shortcuts, `<leader>pc` and `<leader>pp`, belong to Neovim's editor workflow. They are not requirements for external Claude or Codex CLI sessions. Agent observations do not authorize commands or award approval.

## A look around

The first start of the day builds the [world of the week](docs/guide.md#opening-reference) in your terminal, all of it text. In the Shadowfell, Shar's disc covers the moon over broken islands. In Limgrave the Erdtree grows over the hills. In Limbo a stepping disc opens and the Soulsword falls in front of it. The repo's name shapes each one, your commits fill it with leaves, souls or embers, and the days you worked leave their lights. The same scene stands over the start screen and keeps you company when you rest.

Banners land on commits, PRs, test runs and felled bosses. When you die, the code crumbles into rain behind the banner and comes back as it fades.

![Banners](images/demo/banner.gif)

`:Map` draws the project as the world's map: every folder is a room, red while TODOs or errors are left in it and blue once it is cleared, and `<Tab>` walks from room to room.

![The map of the project](images/demo/map.gif)

Feats unlock as you work and slide in above the statusline. `:Feats` keeps the showcase, and `:Wrapped` tells your year in one card, with your nemesis and the song you played the most.

![Feats and the year card](images/demo/feats.gif)

Whatever Apple Music or Cider is playing opens with a keypress: the cover, the lyrics and the controls.

![Now playing panel](images/demo/music.gif)

Every on and off switch lives in one panel, `:Yggdrasil`. `<CR>` flips one on the spot and a profile flips several at once, like focus, which quiets the sound and the celebrations and keeps the work.

![The settings panel and the focus profile](images/demo/switches.gif)

Daily drills come from back-to-basics, coached by the character of the week's region. Here Malenia briefs a Python exercise, and every name and place in it stays in her world.

![Malenia briefs a Python exercise](images/demo/btb_coach.png)

Then the fight opens by hand, with the statement beside it and completion off.

![The Python exercise beside its statement](images/demo/btb_exercise.png)

## Start here

Installation, daily workflows, Jira, companions, all keybindings and module references
live in the [unified English guide](docs/guide.md).

- [Install](docs/guide.md#install) and [check requirements](docs/guide.md#requirements).
- [Work with files and Git](docs/guide.md#files-and-workspaces).
- [See assigned Jira work and jump to projects](docs/guide.md#jira-work-queue).
- [Meet the companions](docs/guide.md#companions-and-rpg) and [preview Aelith motion](docs/guide.md#aelith-expression-study).
- [Run the checks](docs/guide.md#tests).

- test
