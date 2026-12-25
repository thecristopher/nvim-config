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

[![Watch the 45-second Yggdrasil trailer](images/demo/clash.gif)](images/demo/yggdrasil.mp4?raw=true)

**[Watch the trailer · 45 seconds · MP4](images/demo/yggdrasil.mp4?raw=true)** · [Try it](#try-it) · [Daily workflow](#from-ticket-to-victory)

Yggdrasil brings your repository, tickets and reviews into Neovim. Every week the editor wakes up in a different world. A commit leaves a crack on the boss guarding your branch. Open a pull request and the fight ends.

## Enter Yggdrasil

The first launch of the day draws a landscape in terminal cells. The repository shapes the scene, and your commit history fills it with light. Replay the [opening](docs/guide.md#opening-reference) with `:Opening`.

![The eclipse rises over the Shadowfell in Ghostty](images/demo/opening.gif)

Press `Space j h` to open **Atlas**. Use Tab to move between your work, quests and journal, or `Space o` to switch repositories.

![Atlas in Neovim running in Ghostty with the Shadowfell theme](images/demo/atlas.png)

## Meet your companions

Aelith travels through Limgrave, Shadowheart keeps watch in the Shadowfell and Magik rules Limbo. As affinity grows, a line can start with a daydream, pause for a cough and end with a blush.

![Shadowheart, Magik and Aelith change expression mid-sentence](images/demo/companions.gif)

Open `:YggDialogue` to change how much space conversations take. [Companion Studio](docs/guide.md#voice-studio) covers generated dialogue, optional voice, caching and spending limits. The recording uses text previews with voice off.

## Every commit is a battle

A commit turns lines from your diff into an attack. A new pull request brings the two faces together just before the final blow. The boss breaks along the cracks left by the branch.

![Three finishing moves captured in Neovim](images/demo/finishers.gif)

Try a pair of [cutscenes](docs/guide.md#cinema-reference) in the matching world. These commands preview the effects without submitting work or awarding runes.

| World | Commit | Pull request |
| --- | --- | --- |
| Limgrave | `:Cutscene commit Radahn` | `:Cutscene pr Radahn` |
| Shadowfell | `:Cutscene commit Auntie Ethel` | `:Cutscene pr Auntie Ethel` |
| Limbo | `:Cutscene commit Mephisto` | `:Cutscene pr Mephisto` |

For these layered portraits, use a local Ghostty window with at least 1100 × 1120 pixels of terminal space. Smaller windows use simpler effects.

<details>
<summary>How the trailer was recorded</summary>

The silent edit uses Neovim in Ghostty on Linux. The capture session sampled the opening and battles at selected animation times and retimed them for playback. It replays the [README changes](https://github.com/thecristopher/yggdrasil/commit/09a27bbc884360f49a838f36143bfe3978f8febc) and [PR #143](https://github.com/thecristopher/yggdrasil/pull/143) across three worlds. The workspace had no connected Jira tickets. The provider picker runs locally without sending a prompt.

</details>

## Try it

With Neovim 0.11+ and Git, try Yggdrasil in a separate profile on macOS or Linux.
Review the [trial script](scripts/try.sh) and [requirements](docs/guide.md#requirements) first.

```sh
curl -fsSL https://raw.githubusercontent.com/thecristopher/yggdrasil/main/scripts/try.sh | bash
```

For a permanent install on macOS, Linux or Windows, follow the [installation guide](docs/guide.md#install). Already using this checkout? [Update the remote](docs/guide.md#existing-checkouts) and keep your local directory in place.

## From ticket to victory

Space is the leader key. Use these steps from Normal mode.

| Step | What to do |
| --- | --- |
| Pick up work | Open the [Jira queue](docs/guide.md#jira-work-queue) or choose a repository with `<leader>o`. Check out the branch you want to work on. |
| Plan | Open [Campaign](docs/guide.md#campaign-a-normal-day) with `<leader>pa`. Choose **Analyze ticket** and review the request before sending it. |
| Implement and verify | Continue with `<leader>pn`. Record the implementation, verify against the plan and run tests. |
| Commit | Inspect staging and edit the draft with `<leader>pc`. Use `:w` to save locally or Ctrl-S to submit. |
| Publish | Use `<leader>pp` to select the base, review the diff and edit the PR. Submit with Ctrl-S. |
| Follow up | Inspect [checks and review threads](docs/guide.md#git-ci-and-pull-requests) with `:CI` and the review tools. Return to the ticket for handoff. |

Use [`:YggProvider`](docs/guide.md#git-providers) to choose Claude or Codex separately for commits, PRs and reviews. For example, `:YggProvider pr ask` prompts each time you draft a PR.

![Moving through Atlas and choosing a Git provider](images/demo/workflow.gif)

<details>
<summary>More editor controls</summary>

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

</details>

## Master your craft

Daily drills come from back-to-basics, coached by the character of the week's region. Here Malenia briefs a Python exercise, and every name and place in it stays in her world.

![Malenia briefs a Python exercise](images/demo/btb_coach.png)

Then the fight opens by hand, with the statement beside it and completion off.

![The Python exercise beside its statement](images/demo/btb_exercise.png)

Feats unlock as you work and slide in above the statusline. `:Feats` keeps the showcase, and `:Wrapped` tells your year in one card, with your nemesis and the song you played the most.

![Feats and the year card](images/demo/feats.gif)

<details>
<summary>Explore the project map and milestone banners</summary>

`:Map` draws the project as the world's map: every folder is a room, red while TODOs or errors are left in it and blue once it is cleared, and `<Tab>` walks from room to room.

![The map of the project](images/demo/map.gif)

Banners land on commits, PRs, test runs and felled bosses. When you die, the code crumbles into rain behind the banner and comes back as it fades.

![Banners](images/demo/banner.gif)

</details>

## Make it yours

Whatever Apple Music or Cider is playing opens with a keypress: the cover, the lyrics and the controls.

![Now playing panel](images/demo/music.gif)

Every on and off switch lives in one panel, `:Yggdrasil`. `<CR>` flips one on the spot and a profile flips several at once, like focus, which quiets the sound and the celebrations and keeps the work.

![The settings panel and the focus profile](images/demo/switches.gif)

## Start here

Installation, daily workflows, Jira, companions, all keybindings and module references
live in the [unified English guide](docs/guide.md).

- [Install](docs/guide.md#install) and [check requirements](docs/guide.md#requirements).
- [Work with files and Git](docs/guide.md#files-and-workspaces).
- [See assigned Jira work and jump to projects](docs/guide.md#jira-work-queue).
- [Meet the companions](docs/guide.md#companions-and-rpg) and [preview Aelith motion](docs/guide.md#aelith-expression-study).
- [Run the checks](docs/guide.md#tests) and read the [release policy](docs/guide.md#release-policy).
