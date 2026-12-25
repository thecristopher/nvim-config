<p align="center"><img src="docs/yggdrasil.png" width="144" alt=""></p>
<h1 align="center">Yggdrasil</h1>
<p align="center"><strong>An immersive development environment built on Neovim</strong></p>
<p align="center">
  <a href="docs/guide.md#install">Install</a> ·
  <a href="docs/guide.md#first-five-minutes">First five minutes</a> ·
  <a href="docs/guide.md#keys">Keys</a> ·
  <a href="docs/guide.md#commands">Commands</a> ·
  <a href="docs/guide.md#module-references">Architecture</a>
</p>

[![CI](https://github.com/thecristopher/yggdrasil/actions/workflows/ci.yml/badge.svg)](https://github.com/thecristopher/yggdrasil/actions/workflows/ci.yml)

Open a repository, follow a ticket from analysis through review and watch CI from the editor. Atlas brings your projects, active quests and next action together in one place. Each week a different world changes the scenery, palette and companion.

![Atlas in Neovim running in Ghostty with the Shadowfell theme](images/demo/atlas.png)

## Try it

With Neovim 0.11+ and Git, try Yggdrasil in a separate profile on macOS or Linux.
Review the [trial script](scripts/try.sh) and [requirements](docs/guide.md#requirements) first.

```sh
curl -fsSL https://raw.githubusercontent.com/thecristopher/yggdrasil/main/scripts/try.sh | bash
```

For a permanent install on macOS, Linux or Windows, follow the [installation guide](docs/guide.md#install). Already using this checkout? [Update the remote](docs/guide.md#existing-checkouts) and keep your local directory in place.

## Daily workflow

1. Open Atlas with `<leader>jh` or pick a repository with `<leader>o`.
2. Check out your branch. Use [Campaign](docs/guide.md#campaign-reference) to follow the ticket through implementation and verification.
3. Review the diff, run [tests](docs/guide.md#tests-and-debugging) and draft a commit with `<leader>pc`.
4. Draft the pull request with `<leader>pp`, then inspect [checks and review threads](docs/guide.md#git-ci-and-pull-requests) in Neovim.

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
- [Run the checks](docs/guide.md#tests) and read the [release policy](docs/guide.md#release-policy).
