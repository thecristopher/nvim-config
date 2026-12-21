# Yggdrasil

[![CI](https://github.com/thecristopher/nvim-config/actions/workflows/ci.yml/badge.svg)](https://github.com/thecristopher/nvim-config/actions/workflows/ci.yml)

A Neovim config shaped like a tree whose branches are worlds. Every week it wakes up in a different one: the Lands Between, Raccoon City, or any franchise you add as a lore folder. The colors, the words, the sounds, the start screen, the way you travel and the way you rest all change with it.

Under the costume it is a full daily editor: native LSP, Snacks pickers, git and PRs without leaving nvim, CI and review threads in the buffer, tests and debugging, Claude Code dressed to match, your music with its lyrics, and coached drills from [back-to-basics](https://github.com/thecristopher/back-to-basics).

[Guía rápida en español](docs/guia.md) · [Keybindings](#keys) · [Commands](#commands)

Open the HUD with `<leader>jh`. Elizabeth uses [Atlas](docs/modules/hud.md#atlas) with one expressive avatar. Elden Ring keeps the Roundtable and Resident Evil keeps its attaché case. Use `:YggHUD classic` or `:YggHUD atlas` to change the current franchise’s layout for this session.

See the [roadmap guide](docs/modules/roadmap.md) for companion portraits, safer Git drafts, ticket workspaces, music and performance controls.

Runs on macOS, Linux and Windows, and also inside Cursor and VS Code.

It used to be called Eldentree, a name that only spoke Elden Ring. The first start after the rename moves everything the old name left behind (state, voices, snapshots, the Ghostty include, Claude Code's theme, the iTerm profiles and the sigils font), and old `vim.g.eldentree_*` switches keep working with a warning until you rename them.

![Malenia](images/portraits/malenia.jpg)

## Daily workflow

| Command | What it opens |
| --- | --- |
| `<leader>pa` / `<leader>pn` | [Campaign](docs/modules/campaign.md) tracks your part of a ticket, including handoffs and linked reviews. |
| `:YggStorage` | Preview retention, check size and make a verified local backup. |
| `:YggAgents` | [Agent activity](docs/modules/agents.md): Claude hooks and terminal observations, with reports labeled as such. |
| `:YggTask` / `:YggTasks` | [Project tasks](docs/modules/tasks.md): choose a command, inspect output and request cancellation. |
| `:YggWorkspaceProfile focus` | [Workspace settings](docs/modules/settings.md#workspace-profile) while the project is active. |
| `:YggKeys` | [Editor mappings](docs/modules/leader.md), including buffer-local shadowing. |
| `:YggDialogue` | [Companion dialogue](docs/modules/voice.md) in compact, immersive or cinematic presentations. |
| `:YggPerformance` | [Performance](docs/modules/performance.md): module timings, memory and runtime counters. |

Atlas opens on [recent projects and active quests](docs/modules/hud.md#landing-screen) at startup. Each universe names its three tabs. Atlas falls back to the world's compact inventory when the window is small. The original HUDs stay available. [Companion declarations](docs/modules/characters.md) share expressions and wardrobe selection without resetting existing affinity.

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

## Requirements

- Neovim 0.11 or newer (0.12 recommended)
- git
- A [Nerd Font](https://www.nerdfonts.com/) in your terminal
- The `tree-sitter` CLI, which builds the parsers
- Optional: `ripgrep` and `fd` for faster pickers, and `gh` for PRs, CI and review threads
- Optional: Claude Code or Codex CLI for drafts and reviews. Pick one per operation with [`:YggProvider`](docs/modules/git.md#providers).
- Optional: a GitHub Copilot account for inline suggestions. Run `:Copilot auth` once, the first use downloads Copilot's language server

## Install

To try it first without touching your own config, run it under its own `NVIM_APPNAME`. Its plugins and state live apart from `~/.config/nvim`, and `--clean` removes all of it.

```sh
curl -fsSL https://raw.githubusercontent.com/thecristopher/nvim-config/main/scripts/try.sh | bash
# later: ./scripts/try.sh --clean (or the same curl with "bash -s -- --clean")
```

To keep it, back up any existing config first, then clone this repo where Neovim looks for its config.

```sh
# macOS and Linux
git clone https://github.com/thecristopher/nvim-config ~/.config/nvim
```

```powershell
# Windows
git clone https://github.com/thecristopher/nvim-config $env:LOCALAPPDATA\nvim
```

Launch `nvim` and lazy.nvim bootstraps itself and installs every plugin on the first run. Mason installs the language servers.

On a new Mac, `./scripts/install.sh` does the rest in one go: it installs every tool in the `Brewfile` (ripgrep, fd, gh, lazygit, chafa, ImageMagick and the Nerd Font among them), links `~/.config/nvim` to the clone when nothing is there yet, and installs each plugin at the version `lazy-lock.json` pins. Without Homebrew it lists what is missing instead. `:checkhealth yggdrasil` then says what each missing tool would unlock.

Every option is a global with the `yggdrasil_` prefix (`vim.g.yggdrasil_sound = false`, `vim.g.yggdrasil_franchise = "resident_evil"`), set them in `lua/yggdrasil/options.lua`, or in `lua/yggdrasil/options_local.lua` (git ignores it) for the ones only your machine wants.

The on and off ones also live in one panel: `:Yggdrasil` or `<leader>jo` lists every switch by group, `<CR>` flips one on the spot and the choice is kept for the next start. A switch you set in `init.lua` keeps the last word and shows as pinned. Profiles flip several at once. Choose `cinematic`, `balanced` or `battery` to control background work and effects. The `focus` profile drops the sound, voices and celebrations, `pairing` goes quiet and plain for a shared screen, `demo` turns everything on, and `off` puts every switch back (`:Yggdrasil profile <name>`, `<leader>jp` or `p` in the panel). See [docs/modules/settings.md](docs/modules/settings.md).

## The worlds

| Module                 | What it does                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| ---------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `yggdrasil/franchise`  | Picks the world for the week, rotating between Elden Ring, Resident Evil and Elizabeth every Monday. `:Franchise` or `<leader>jf` switches until the week ends, `vim.g.yggdrasil_franchise` pins one. Each lore also picks its `mechanics`, so Resident Evil travels through doors, gets stalked instead of dueling, shows a health ECG, rests at a typewriter and ranks every run, and Elizabeth closes a stage curtain between projects, fights villains who steal the scene by mending one broken heart per fix, keeps a heartbeat in the statusline, rests in the afternoon sun and opens a dressing room HUD. Every lore also says things its own way in `lines.lua`: the HUD's labels, hints and greetings, and what the commit and PR helpers, `:Review` and `:Trial` say while Claude works, often with the region's character in the line (Elden Ring inscribes your commit, Resident Evil types it on the typewriter, Elizabeth learns your lines). A lore with `opt_in = true` (Elizabeth's) only plays where `vim.g.yggdrasil_opt_in` names it, set in `lua/yggdrasil/options_local.lua`, which git ignores |
| `yggdrasil/themes`     | Catppuccin Mocha recolored per region (three in Elden Ring, three in Resident Evil, twelve in Elizabeth, one per role). One region per week, the same in every repo and every launch. Picking another with `<leader>jr` or `:Region` holds until the week ends, and traveling between repos never changes it. `vim.g.yggdrasil_region` pins one                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| `yggdrasil/skin`       | Dresses components per franchise: float borders, gutter signs, statusline separators and tabs. Elden Ring is rounded and ornate, Resident Evil wears the inventory's double frames, Elizabeth square stage frames with rounded pills and a vanity picker                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| `yggdrasil/chrome`     | The editor speaks the franchise: the mode badge says ROAM or SURVIVE and fades into the next mode, line numbers fade away from the cursor, notifications arrive titled Radio, Danger or Omen with the hour, pickers take an inventory or grace layout, and the command line becomes a Typewriter or an Incantation                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| `yggdrasil/title`      | A title screen in big block letters (a shimmer, a drip, or Elizabeth's marquee of chasing bulbs) once a day per franchise and on every switch, `:Title` shows it again, `vim.g.yggdrasil_title = false` skips it                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| `yggdrasil/terminal`   | Paints the terminal around nvim with the region's background, and switches iTerm profiles, Kitty opacity or the Ghostty font and opacity per franchise. `:Opacity [90\|skin]` or `<leader>uo` picks your own opacity, kept until set back to `skin`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| `yggdrasil/sound`      | Plays the franchise's sounds for titles, doors, deaths, the merchant and the HUD (see [Sounds](#sounds))                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| `yggdrasil/motion`     | The shared animation engine, one clock for every animation so they move on the same frame. `<leader>um` or `:Motion` stills everything, ambient loops stop while nvim is unfocused, and `vim.g.yggdrasil_motion_pace` (0.25 to 1) makes every animation quicker at once                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| `yggdrasil/drift`      | The region's weather drifts through the empty rows under the last line of prose and in empty buffers, never over code. `vim.g.yggdrasil_drift = false` turns it off                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| `yggdrasil/pixel`      | The region's 8 bit sprite pops at the top right on saves and banners, `:Pixel` previews it                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| `yggdrasil/whitespace` | Trims trailing whitespace on save, only on the lines you changed                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |

### Borrowing the engine

The worlds, the games and the screens also work inside another config, installed as a plugin next to snacks.nvim, and `require("yggdrasil").setup({ only = { ... } })` takes just the modules you want. Here, `vim.g.yggdrasil_modules = { skip = { "music" } }` turns modules off. The versioned Lua API exposes module health and documented event subscriptions without starting additional modules. See [docs/modules/engine.md](docs/modules/engine.md).

### Your own world

Each franchise is a folder in `lua/yggdrasil/franchise/lore/<name>/`, found on its own with nothing to register: `regions.lua` holds the palettes, `skin.lua` how components look, and `init.lua` the bosses, weather, banners, words, coach and mechanics. `:Franchise new Silent Hill` copies the template into a new folder, and `:checkhealth yggdrasil` lists what it still needs (missing words, bosses, weather, portraits, palette contrast).

## The start screen

| Module              | What it does                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| ------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `yggdrasil/hud` | Elizabeth opens Atlas with a companion and a project panel. Elden Ring pairs the Inventory and Chest. Resident Evil opens the STATUS screen and COMMAND menu. |
| `yggdrasil/hub` | Classic layouts use shimmer, regional weather and a typed message. Atlas uses a brief light sweep over the logo. |
| `yggdrasil/palette` | `<leader><leader>` (or `?` on the HUD) lists everything Yggdrasil does, each with its key                                                                                                                                                                                                                                                                                                                                                          |

## Fighting your code

| Module                   | What it does                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| ------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `yggdrasil/boss`         | The region's boss arrives with a health bar at moments you can see coming: a new branch of work, merge conflicts and the final level of a back-to-basics path. Each step lands a hit, the last one fells it. In Resident Evil the boss is a stalker that walks closer and backs off with every hit. In Elizabeth the villain steals the scene: every hit owed is a broken heart and each one mends it. `:Boss` or `<leader>ub`                                                                                                                                                                                   |
| `yggdrasil/branch_fight` | Creating a `feature/`, `bugfix/`, `hotfix/`, `dev/` or `develop/` branch calls the region's boss. Its first commit, its first push and its PR (`<leader>pp`) each land a hit, and the PR fells it. The bar only shows at those moments, the fights live in `yggdrasil_branch_fights.json` in state                                                                                                                                                                                                                                                                                                               |
| `yggdrasil/conflicts`    | Merge conflicts fight back: a buffer with conflict markers brings Godrick the Grafted (Uroboros in Resident Evil) to the boss bar, each conflict resolved lands a hit and the header counts the conflicted files left in the repo                                                                                                                                                                                                                                                                                                                                                                                |
| `yggdrasil/banner`       | Elden Ring style banners fired by commits, PRs, test runs, new projects, region changes and long fights with errors. `:Banner felled\|great\|died\|grace\|cleansed`                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| `yggdrasil/voice`        | The character of the week's region speaks up when tests pass or fail, CI finishes, a push lands or a boss falls, in their own dialogue box at the bottom center, never in the notification stack, and only one speaks at a time. Lines live in each lore's `voices.lua`, written from the sheets in `docs/voices/`, and roles cast with a Fish Audio voice say them out loud (cached takes first, `:Voice` shows the studio). Every character has one, Claire and Malenia with a soft spot for you, and `:checkhealth yggdrasil` asks each region for every moment. `vim.g.yggdrasil_voice = false` silences them |
| `yggdrasil/approval`     | The week's character keeps count of how you work, and her approval moves her through her arc. Shadowheart starts the week loyal to Shar and Triss sworn to the Two Fingers, and if your green tests, pushes and PRs win them over, Shadowheart turns to Selûne and Triss to the Dark Moon, and each ends it as yours. Each stage has its own lines and voice takes, and `:Approval` shows where you stand                                                                                                                                                                                                        |
| `yggdrasil/bestiary`     | Every kind of error or warning you clear by editing is a foe felled, named from the franchise's enemies by its code. `:Bestiary` / `<leader>jb` shows which ones you fight the most in the repo                                                                                                                                                                                                                                                                                                                                                                                                                  |
| `yggdrasil/deed`         | A new PR is celebrated for what it solved, not for its branch's name: the draft says whether it ships a fix, a feature, a release or polish and what it did, the character names it out loud, and a release or a big change earns the great banner                                                                                                                                                                                                                                                                                                                                                               |
| `yggdrasil/ladder`       | A week of bosses for a region that has one, gentler on Monday and deadlier by Friday (Shadowheart's climbs from Auntie Ethel to Viconia DeVir, Triss's from Margit to Gideon Ofnir), each with its own voice to enter, taunt, kill you and fall. Failures cut your health, successes mend it, zero is YOU DIED and a revival. `:Ladder`                                                                                                                                                                                                                                                                          |
| `yggdrasil/runes`        | Statusline rune tally (pesetas in Resident Evil, where the Merchant greets every 10,000). Saves and banners pay out, dying leaves a bloodstain                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| `yggdrasil/results`      | Ranks each run from S to D by fixes and saves, and the Resident Evil STATUS panel shows the last one. A run counts only the time you were active: a gap of more than 5 minutes between two moves, edits or focuses is a break                                                                                                                                                                                                                                                                                                                                                                                    |
| `yggdrasil/chronicle`    | `:Chronicle` / `<leader>jc`: the last 20 weeks as a grid, each day lit by its run's rank and your commits in the repo                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| `yggdrasil/feats`        | Twelve feats you unlock once and keep (your first foe, a week in a row, an S rank, a 3 AM save, four hours in one run...). Each one slides in as a toast with the franchise's sound, `:Feats` / `<leader>ja` shows the showcase. A full year after your first day the cycle rises (Journey 2, New Game Plus 2, Encore 2) and the region's boss comes back carrying it                                                                                                                                                                                                                                            |
| `yggdrasil/wrapped`      | `:Wrapped [year]` / `<leader>jw`: the year in one card, hours, days, ranks, your best day, your nemesis and the feats you unlocked and the song you played the most while working. `s` saves it as a PNG in `~/Pictures/Yggdrasil`. The first start of each week tells how the last one went, `:Wrapped week` tells it again                                                                                                                                                                                                                                                                                     |
| `yggdrasil/season`       | Halloween brings Resident Evil and rising embers, the end of December snows, New Year sparkles, and the day in `vim.g.yggdrasil_anniversary = "MM-DD"` brings Elizabeth and hearts. A choice made with `:Franchise` still wins. `vim.g.yggdrasil_seasons = false` turns them off                                                                                                                                                                                                                                                                                                                                 |
| `yggdrasil/expedition`   | `:Expedition [minutes]` / `<leader>je`: a focus block. Sounds, animations and quiet notifications step aside, the statusline counts down and the end ranks the block on its own                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| `yggdrasil/trial`        | `:Trial` / `<leader>TT` runs the project's tests in the background and announces the verdict                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| `yggdrasil/ecg`          | Resident Evil's statusline ECG: Fine, Caution or Danger from the buffer's diagnostics                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| `yggdrasil/heartbeat`    | A statusline heart: calm on a clean buffer, racing as errors pile up, broken at Danger                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| `yggdrasil/lightmeter`   | Elizabeth's statusline light meter: the needle on zero for a clean buffer, blown with errors, a kiss on every save                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| `yggdrasil/map`          | `:Map` / `<leader>jm` shows every folder as a room, red while errors or TODOs are left in it, blue once cleared                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| `yggdrasil/zones`        | The first time you walk into a folder each day, it is announced like a new area                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| `yggdrasil/rest`         | After 5 idle minutes in normal mode the editor rests at a Site of Grace, at a Safe Room typewriter in Resident Evil, or under the afternoon sun through the blinds in Elizabeth. A keyboard key wakes it (the mouse never does), `:Rest` rests now                                                                                                                                                                                                                                                                                                                                                               |

### Combat flourishes

Every world answers the small things in its own way. F12 locks on to where it lands with a closing reticle in the Lands Between, a laser sight in Raccoon City and a follow spot on Elizabeth's stage. An edit that clears a diagnostic parries it, an undo of several lines rewinds them on screen, the search match you land on pulses, a staged hunk tosses a rune, peseta or heart to the counter, and a push slides in an "Obtained" toast. Closed folds wear a seal (Raccoon City's locked doors cycle the four card suits) and a modified buffer's tab carries a relic. The mode badge turns its name over letter by letter. `vim.g.yggdrasil_combat = false` turns the flourishes off.

## Git, CI and pull requests

| Module               | What it does                                                                                                                                                                                                                                                      |
| -------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `yggdrasil/git`      | Quick branch, pull, push, merge, stash and undo keys under `<leader>g`, plus the related change staging `<leader>pc` uses. lazygit (`<leader>gg`) covers the rest                                                                                                 |
| Commits and PRs | `<leader>pc` previews staging and drafts a commit. `<leader>pp` previews the branch diff and drafts a PR. Both follow [your style guide](#your-own-style-guide). `:w` saves locally and Ctrl-S submits. |
| `yggdrasil/review`   | `:Review [number\|url]` / `<leader>pr` asks the selected provider to analyze any PR's diff into a float, `d` opens the diff per file                                                                                                                                                 |
| `yggdrasil/ci`       | The branch's CI run in the statusline in the franchise's words, asked to `gh` in the background. A run that finishes while you work fires the felled or the died banner, `:CI` / `<leader>gi` opens it                                                            |
| `yggdrasil/threads`  | The open review threads of the branch's PR sit at the end of their lines. `<leader>mc` lists them, `<leader>mo` opens the conversation and `<leader>mr` resolves it on GitHub after asking                                                                        |
| `yggdrasil/phantom`  | `<leader>gw` shows who last wrote the line as a phantom: blue for others, gold for your past self                                                                                                                                                                 |
| `yggdrasil/messages` | Elden Ring style messages left on lines of code, kept per repo. `<leader>mw` writes one, `<leader>md` erases it, `<leader>ml` lists them all                                                                                                                      |

## Moving around

| Module            | What it does                                                                                                                                                                                                                                                                                                                                                           |
| ----------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `yggdrasil/repos` | A background repo scanner, the Sites of Grace project picker (`<leader>fp`) and automatic project root. Traveling keeps the session of the repo you leave and restores the one you arrive at, files with unsaved changes are never closed (`vim.g.yggdrasil_project_sessions = false` turns it off). Switching branch with `<leader>gb` keeps a session per branch too |
| `yggdrasil/fog`   | The fog wall that rolls over the editor when you travel, `:Fog` or `<leader>uf`. In Resident Evil `yggdrasil/door` takes over: the screen goes dark and a door creaks open. In Elizabeth `yggdrasil/shutter` closes the camera's iris, announces the project and opens with the flash                                                                                                |
| `yggdrasil/find`  | The pickers that need more than one Snacks call: recent files per repo (`<C-a>` flips to everywhere) and branches with their sessions                                                                                                                                                                                                                                  |
| `yggdrasil/dive`  | F12 family: go to definition, Glance peek, references and F2 rename. `K` hover docs arrive dressed as item descriptions                                                                                                                                                                                                                                                |
| `yggdrasil/links` | Ctrl+click opens the link under the mouse in a terminal, `<leader>to` opens the last one any terminal printed, like the dev server's localhost                                                                                                                                                                                                                         |

`:OpenFolder` opens the file tree at a folder you pick, and `:BrowseFolders` walks folders with hjkl, Enter travels to a repo.

## Claude Code

Claude Code can wear Yggdrasil too. One command wires it into `~/.claude/settings.json`, keeping everything already there and a backup of the settings from before (`settings.json.yggdrasil.bak`):

```sh
nvim -l claude/install.lua --dry-run   # list what would change
nvim -l claude/install.lua
```

- **Statusline**: the model on top and both usage limits below it as the game's bars (FP and stamina in the Lands Between, AMMO and HERBS in Raccoon City). The branch, the song, the region, the runes and the ECG stay in the editor's statusline right under it, so Claude Code keeps its room
- **Theme**: nvim rewrites `~/.claude/themes/yggdrasil.json` from the region's palette on every region or franchise change, and Claude Code reloads it on the spot. Restart Claude Code once after the first install so it sees the new themes folder
- **Spinner verbs**: every franchise's `claude.verbs`, like "Seeking grace" or "Combining herbs"
- **Sounds**: grace when Claude finishes, died when it fails, the fog wall or the door when it asks for permission

### The panel

`<leader>acc` summons Claude the franchise's way. With no Claude running it offers a menu first (a new conversation, the last one, a past one, or plan mode), then the panel slides in while the summon sign rises, the radio crackles or the clapperboard snaps. Claude's hooks tell the editor what it does over `$NVIM`, so the panel follows along:

- **Crown**: the panel's winbar says what Claude is doing in the world's words ("Pondering", "Checking the files", "Reading the script"), with the permission mode's sigil, the context left as an estus flask, a typewriter page or a reel, one spirit ash, partner or mask per helper alive, the tasks done, the model and the cost. A compaction drinks the flask, spends an ink ribbon or changes the reel
- **Aura**: the border beside the panel breathes in the region's accent, reads Fine, Caution or Danger like the ECG, or warms up under stage lights with a red tally while a command rolls
- **Trail**: every edit glows where it landed, keeps a mark in the sign column until the next prompt and lights the file in the tree. `<leader>acj` walks the turn's changes, and an edit about to land on a buffer you have not saved warns first
- **Quest**: when Claude plans its work in tasks, the region's boss walks on and every task done lands a hit
- **Loot**: a turn of 20 seconds or more ends on a card with the files, lines, tools, helpers and time
- **Forge**: `<leader>aci` opens a float to write a long prompt in (on a selection it starts with an at mention of those lines), `<C-s>` sends it as one paste
- **Arena**: `<leader>acF` travels into fullscreen through the fog, the door or the curtain
- `<leader>acp` jumps to Claude's prompt when it waits for an answer

`vim.g.yggdrasil_summon = false` leaves the panel plain. The hooks only run for the tools the panel shows and take a few milliseconds each.

Inside nvim, `<leader>acl` sends the function under the cursor to Claude, `<leader>ace` types an ask to fix the buffer's diagnostics into its prompt so you can add to it before sending, and `<leader>acr` / `<leader>acC` start Claude on a past conversation or the last one.

Every AI lives under `<leader>a`, one letter per tool: `<leader>ac` is Claude and `<leader>ao` is Codex. `<leader>aoo` opens Codex beside the code through [sidekick.nvim](https://github.com/folke/sidekick.nvim), `<leader>aob`, `<leader>aos` and `<leader>aol` send it the file, the selection or the function, `<leader>aoe` asks it to fix the diagnostics and `<leader>aop` picks one of sidekick's prompts.

Codex runs inline with `--no-alt-screen` so you can scroll back through the conversation with the mouse or trackpad, just like in Claude. For keyboard navigation, press `Ctrl-\` then `Ctrl-n` to enter Normal mode and `i` to resume typing.

`YGGDRASIL_CLAUDE_SOUND=0` mutes the sounds, and `vim.g.yggdrasil_claude_ui = false` stops nvim from touching the theme. Organizations that set `allowManagedHooksOnly` keep the sound hooks from running, the rest still works.

### Your own style guide

Claude follows one style guide in this config: `.claude/commands/my-style.md`. It is loaded into every Claude Code session opened here, it backs `/my-style`, and `<leader>pc` / `<leader>pp` send it to Claude when drafting commits and PRs.

It is Cristopher's guide, so replace that file with yours and everything follows it. To use it outside this repo too, link it as a global command:

```sh
ln -sf ~/.config/nvim/.claude/commands/my-style.md ~/.claude/commands/my-style.md
```

## Music

`yggdrasil/music` puts the song playing in Cider (macOS, Windows, Linux) or Apple Music (macOS, Windows) in the statusline. `<leader>o` or a click on it opens the now playing panel: the album cover beside the song, artist and album, a two row equalizer, the progress bar, and the lyrics from LRCLIB swept karaoke style. `p` plays or pauses, `n` and `b` skip, `l` shows or hides the lyrics and `j` / `k` scroll the ones without timing. `:Music [playpause|next|previous]` controls it without the panel.

Cider needs its API on in Settings > Connectivity, and `vim.g.yggdrasil_cider_token` when it asks for a token (nvim warns once when Cider refuses it). On Windows, Apple Music is read through the system media controls with Windows PowerShell. `vim.g.yggdrasil_lyrics = false` starts with the lyrics hidden, `vim.g.yggdrasil_music = false` turns it all off.

## back-to-basics

`yggdrasil/btb` brings [back-to-basics](https://github.com/thecristopher/back-to-basics) in: daily drills by hand, coached by the character of the week's region on a stage with their portrait: Claire, Malenia and Ada by their own persona, anyone else (Leon, Wesker, Mohg, Maliketh...) summoned by btb the first time they coach.

- `b` on the HUD or `<leader>kk` starts the lesson, `<leader>kb` opens the library of lessons fought so far
- Saving runs the tests, and failing ones land on your solution as warnings on the line they broke
- Hints are sold by the franchise's merchant and cost runes
- Clean solves fell the enemy, level ups bring the great banner, and the pass that ends the day closes it with a rank
- `<leader>kd` opens your solution beside the reference with Claude's review on the lines it names
- `<leader>km` / `:BtbPath` draws every track as a map of levels, `<leader>kC` / `:BtbConcepts` the concepts as rooms

Needs the clone in `~/Documents/GitHub/back-to-basics` or `vim.g.yggdrasil_btb_dir`.

## The editor underneath

Plugin specs live in `lua/plugins/`, one file per concern, managed by lazy.nvim.

- **LSP** through native `vim.lsp.config` and mason, servers in `lua/plugins/lsp.lua`. Treesitter runs on its `main` branch, nvim-lint runs only the linters that are installed
- **Pickers** are all Snacks: files, grep, recent, branches, the palette and Sites of Grace
- **Completion** with blink for the LSP, paths and snippets, while Copilot writes ahead as ghost text: `<Tab>` takes it, `<M-w>` a word, `<M-a>` a line, `<M-]>` / `<M-[>` cycle and `<C-]>` dismisses. After an edit Copilot also guesses the next one (copilot-lsp), and `<Tab>` in normal mode jumps there and applies it. Inside a back-to-basics exercise Copilot stays quiet, blink only completes function and method names from the LSP and signature help stays hidden
- **Tests** with neotest (vitest, jest, pytest, plenary) under `<leader>T`, while `:Trial` owns the whole suite verdict
- **Debugging** with nvim-dap and dap-view, F5/F9/F10/F11 plus `<leader>D`. js-debug and debugpy come from mason
- **Editing**: quicker.nvim makes the quickfix list editable (change a line, `:w` writes it back), yanky.nvim keeps a yank history, grug-far finds and replaces across the project, multicursor adds cursors, nvim-ufo folds with a hidden line tally, and spell checks English and Spanish in markdown, commits and text
- **Snapshots**: `<leader>cp` / `:Snapshot` saves the buffer or selection as a framed PNG in the region's colors and copies it
- **Inside Cursor or VS Code** only the allow listed editing plugins load
- **`:InsertTrace`** logs every exit from insert mode with the keys right before it, for when something keeps kicking you out

A few classics from ThePrimeagen's setup live here too: cloak.nvim masks `.env` values so secrets never show on a shared screen or a snapshot, `<leader>cw` replaces the word under the cursor across the file, `<leader>cx` makes the file executable, `:VimBeGood` trains your motions, and `<leader>ur` makes it rain. Dying makes it rain on its own, `vim.g.yggdrasil_rain = false` keeps the code standing.

### Terminals

Everything works in iTerm. A few extras are worth turning on:

- **Fonts per franchise in iTerm.** Link the profiles once, then add `vim.g.yggdrasil_iterm_profiles = true` to `lua/yggdrasil/options.lua`. Elden Ring switches to JetBrains Mono Light with a light blur, Resident Evil to SemiBold with no transparency.

  ```sh
  ln -s ~/.config/nvim/terminal/iterm/Yggdrasil.json ~/Library/Application\ Support/iTerm2/DynamicProfiles/
  ```

- **Fonts per franchise in Ghostty.** nvim writes the franchise's font, opacity and blur to `~/.config/ghostty/yggdrasil` and asks Ghostty to reload it (macOS, through AppleScript). Include it once from your Ghostty config, the `?` keeps Ghostty quiet while the file does not exist yet. Reloading applies to every Ghostty window, and leaving the last nvim empties the file so Ghostty goes back to its own look, while other nvims still open keep it. `vim.g.yggdrasil_ghostty_config = false` turns it off.
- **Shaders per franchise in Ghostty.** The same file adds the franchise's GLSL cursor trail from `shaders/`: embers, a laser sight or floating hearts on every jump, never touching the text at rest. They follow `<leader>um`, and `vim.g.yggdrasil_shaders = false` turns them off.

  ```
  config-file = ?~/.config/ghostty/yggdrasil
  ```

- **A scene behind the code.** In Ghostty the franchise hangs its own backdrop behind the editor: the Elden Ring's broken arcs in a golden haze, rain under a red emergency light, or velvet curtains at both sides of the stage, painted with the region's colors and rendered once with `rsvg-convert`. `vim.g.yggdrasil_backdrop = false` turns it off.
- **The Dock and the window speak too.** Ghostty's Dock icon wears the franchise's frame and colors, its own progress bar follows every long wait and a desktop notification tells you when one ends while you are in another app.
- **Fonts and sigils.** With `font-monaspice-nerd-font` installed each franchise writes in its own Monaspace (Xenon, Krypton or Argon) with handwritten Radon italics, and the Yggdrasil Sigils font (`fonts/`, copied by `./scripts/install.sh`) draws the franchise's own marks, a grace, a herb, a heart, where the Nerd Font glyphs were.
- **Cutscenes.** Big banners play inside letterbox bars, every diagnostic an edit fells pops its damage and its name, opening another buffer burns the old page away, and `:Lantern` leaves only the lines around the cursor in the light.
- **The light of the hour.** Dawn, the golden hour and the night lean the editor's backgrounds toward their own color and the change crossfades in slowly, the text always keeps its contrast.
- **Neovide.** Run it in Neovide and the cursor throws pixiedust, fires a railgun or lands with a sonic boom per franchise, with blurred floats that cast shadows.
- **Real image portraits.** Ghostty, Kitty and WezTerm speak the kitty graphics protocol, so the HUD shows the portraits as actual pictures instead of chafa's half blocks. The portraits are JPEG, so snacks needs ImageMagick to convert them (`brew install imagemagick`), without it they stay in chafa. Ghostty is the closest to iTerm in feel: `brew install --cask ghostty`.

Portraits in `images/portraits/` are 828x1008 crops of the originals in `images/`, sharp enough for terminals that draw real pixels on a dense screen, with contrast and color lifted on the game art so it also survives half block rendering, while real photos (`PHOTOS`) keep their own color and only get a touch of sharpening. `python3 scripts/portraits.py` builds them with the face centered, from where `FACES` says it sits in each original, pass names to rebuild only those. A region whose portrait is missing simply shows the HUD without art.

### Sounds

Some sounds are clips from the games, the rest are made from scratch by `python3 scripts/sounds.py` out of synthesized tones and noise, with ffmpeg for the echo. Run it again after tweaking a recipe, or pass a franchise to rebuild only that one. `:Sound died` previews any of them.

To use your own instead, drop audio files into `sounds/elden_ring/`, `sounds/resident_evil/` or `sounds/elizabeth/`, named after the moment they belong to: `title`, `door`, `fog`, `curtain`, `rest`, `boss`, `merchant`, `felled`, `great`, `died`, `grace`, `cleansed`, `region`, `zone`, `phantom`, `continue`, `summon` (the spirit calling bell that opens back-to-basics' coach stage), `comfort`, `bought`, `welcome`, `weapon` (clips kept on disk, back-to-basics lessons no longer play them), `expedition` (the last sound before an expedition goes quiet), `trophy` (a feat unlocked, built here for every world), and the inventory HUD's `hud_open`, `hud_close`, `hud_move`, `hud_select`, `hud_back`. Variants like `died_2.wav` take turns. `python3 scripts/sounds.py --import ~/Downloads/clip.mp3 elden_ring bought` brings one in trimmed and leveled like the rest, and `--clips` finishes every clip again. Every sound plays at 60% volume (`VOLUME` in `yggdrasil/sound/actions`). Missing files stay quiet, `vim.g.yggdrasil_sound = false` silences everything.

### Portrait credits

The Resident Evil portraits are fan art and photography by their own authors, used here with love and full credit to them.

| Portrait | Region           | Author         |
| -------- | ---------------- | -------------- |
| Claire   | Raccoon City     | Artist pending |
| Leon     | RPD              | Artist pending |
| Ada      | Saddler's Island | Artist pending |

## Keys

Leader is `<Space>`, local leader is `\`. `<leader><leader>` shows the Yggdrasil ones with their keys at any time.

### Journey, toggles and windows

Every leader key lives in one list, `lua/yggdrasil/leader/actions/init.lua`, grouped by what it does. Its specs fail when a key is bound twice or would make another wait for the timeout, and which-key and the palette read their groups from it.

| Key                        | Action                                                                         |
| -------------------------- | ------------------------------------------------------------------------------ |
| `<leader><leader>`         | Command palette: everything Yggdrasil does, each with its key (`?` on the HUD) |
| `<leader>jh`               | Open the inventory HUD                                                         |
| `<leader>jm`               | Project map                                                                    |
| `<leader>jb`               | Bestiary of the repo                                                           |
| `<leader>jc`               | Chronicle of the weeks you fought                                              |
| `<leader>ja`               | Feats, unlocked or locked                                                      |
| `<leader>cB` | Boss Rush for diagnostics across loaded project files |
| `<leader>cT` | Time Travel through the Git history of a function or selection |
| `<leader>jO` | [Spirit Operations](docs/modules/roadmap.md#spirit-operations) across projects. Pin one task with Space and compare with `c` on another. |
| `<leader>jg` | [Spirit Summons](docs/modules/roadmap.md#spirit-summons) for Claude and Codex in separate Git worktrees. Press `i` to integrate selected hunks. |
| `<leader>jS` | Skill Tree for optional Vim movement practice |
| `<leader>jw`               | The year card (Wrapped)                                                        |
| `<leader>je`               | Start or end an expedition (focus block)                                       |
| `<leader>jd`               | Open the desk                                                                  |
| `<leader>jf`               | Choose this week's franchise                                                   |
| `<leader>jr`               | Choose a region theme                                                          |
| `<leader>jR`               | Next region theme                                                              |
| `<leader>ji`               | Choose a photo for the classic HUD                                           |
| `<leader>jl`               | Hold dawn, day, golden hour or night until midnight, or follow the hour        |
| `<leader>jt`               | Title screen                                                                   |
| `<leader>jo`               | Settings: every switch in one panel                                            |
| `<leader>jp`               | Choose a profile, follow power with auto or restore previous settings                           |
| `<leader>w` / `W`          | Save / save all                                                                |
| `<leader>q` / `Q`          | Quit / force quit all                                                          |
| `<leader>bd` / `bo` / `bD` | Delete this buffer / the others / all of them                                  |
| `<leader>o`                | Now playing panel with the album cover and lyrics                              |
| `<leader>um`               | Toggle animations                                                              |
| `<leader>uf`               | Toggle fog walls                                                               |
| `<leader>ub`               | Toggle boss fights                                                             |
| `<leader>uo`               | Choose the terminal opacity (Kitty, Ghostty)                                   |
| `<leader>ul`               | Lantern: only the lines around the cursor stay lit                             |
| `<leader>uw` / `us` / `uL` | Toggle wrap / spell / relative numbers                                         |
| `<leader>ud` / `ui`        | Toggle diagnostics / inlay hints                                               |
| `<leader>un` / `uN`        | Dismiss notifications / notification history                                   |
| `<leader>uR`               | Toggle auto root                                                               |
| `<leader>ur`               | Make it rain                                                                   |
| `<leader>sv` / `sh`        | Split vertical / horizontal                                                    |
| `<leader>sc` / `so`        | Close this window / close the others                                           |
| `<leader>sw`               | Resize mode: hjkl move the lit borders                                         |
| `<leader>sz`               | Zoom the window                                                                |
| `<leader>se`               | Reset the layout (tree and Claude at their defaults)                           |

### Finding and moving

| Key                         | Action                                                                                                                                           |
| --------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------ |
| `<leader>fp`                | Sites of Grace. Enter travels, `<C-f>` `<C-g>` `<C-o>` travel and open files, grep or recent                                                     |
| `<leader>ff` / `<leader>fa` | Smart find (open buffers, recent and repo files, the ones you use most first) / all files, hidden and ignored too. `file:line` jumps to the line |
| `<leader>fr`                | Recent files in this repo, `<C-a>` flips to everywhere                                                                                           |
| `<leader>f.`                | Resume the last picker where you left it                                                                                                         |
| `<leader>fu`                | Undo history                                                                                                                                     |
| `<leader>fy`                | Yank history                                                                                                                                     |
| `<leader>fR`                | Find and replace in the project (grug-far), works on a selection too                                                                             |
| `<leader>fF`                | Find and replace in this file                                                                                                                    |
| `<leader>Ss` / `<leader>SS` | Restore this folder's session / pick one (`Sl` last, `Sd` stop saving)                                                                           |
| `<leader>to`                | Open the last link a terminal printed, like the dev server's localhost                                                                           |
| `<C-LeftMouse>`             | In a terminal, open the link under the mouse                                                                                                     |

### Code

| Key                         | Action                                                                                                                          |
| --------------------------- | ------------------------------------------------------------------------------------------------------------------------------- |
| `F12`                       | Go to definition                                                                                                                |
| `F2`                        | Rename symbol                                                                                                                   |
| `K`                         | Hover docs, dressed as an item description                                                                                      |
| `<leader>xd`                | Diagnostic float                                                                                                                |
| `<leader>xQ`                | Toggle the quickfix list, editable (quicker)                                                                                    |
| `<leader>c>` / `<leader>c<` | Swap the parameter with the next or previous one                                                                                |
| `<leader>TT`                | Run the whole suite (Trial), `<leader>T` holds neotest's single runs                                                            |
| `<leader>cp`                | Snapshot the buffer or selection as a PNG                                                                                       |
| `<leader>cx`                | Make this file executable                                                                                                       |
| `<leader>cj`                | Split a one line table, call or array into lines, or join it back (treesj)                                                      |
| `<leader>cd`                | Databases (dadbod), with tables and columns completed in SQL buffers                                                            |
| `<leader>cw`                | Replace the word under the cursor in this file (`<C-w>` clears the prefilled word)                                              |
| `<leader>uc` / `<leader>uC` | Toggle the `.env` cloak, or peek one line                                                                                       |
| `[y` / `]y`                 | Right after a paste, swap it for the older or newer yank                                                                        |
| `x` / `c` / `p` in visual   | Never touch the clipboard: only a yank or a `d` cut lands in it, and pasting over a selection twice pastes the same thing twice |
| `<C-n>`                     | Add a cursor on the next match (multicursor)                                                                                    |
| `<A-Up>` / `<A-Down>`       | Add a cursor above or below                                                                                                     |
| `<leader>Ma`                | Add a cursor on every match                                                                                                     |
| `<leader>mw` / `md` / `ml`  | Write a message on this line / erase it / list every message in the repo                                                        |

While several cursors are active, `n` / `N` add the next or previous match, `q` / `Q` skip one, `<Left>` / `<Right>` switch the main cursor and `<Esc>` clears them.

### Git, CI and PRs

| Key                         | Action                                                      |
| --------------------------- | ----------------------------------------------------------- |
| `<leader>pa` | Select a quest or open the skill catalogue |
| `<leader>pn` | Continue the active quest |
| `<leader>js` | Choose any skill |
| `<leader>pc` | Preview staged hunks or files and draft a commit. Ctrl-S commits |
| `<leader>pp` | Draft a PR. Ctrl-S creates or updates it |
| `<leader>pr`                | The selected provider reviews a PR's diff                                  |
| `<leader>gb`                | Switch branch, the files of each branch come back with it   |
| `<leader>gN`                | New branch (pick a prefix, type a name)                     |
| `<leader>gj`                | Pull                                                        |
| `<leader>gk`                | Push (sets upstream the first time, never forces)           |
| `<leader>gm`                | Merge the base branch into this one                         |
| `<leader>gM`                | Switch to the base branch and pull                          |
| `<leader>ga`                | Stage related changes (skips .env, logs, swap files)        |
| `<leader>gz`                | Stash everything, untracked included                        |
| `<leader>gZ`                | Pop the latest stash                                        |
| `<leader>gu`                | Undo the last unpushed commit, keep its changes staged      |
| `<leader>gi`                | Open the branch's CI run                                    |
| `<leader>gw`                | Who wrote this line (phantom)                               |
| `<leader>mc` / `mo` / `mr`  | PR review threads / open the one on this line / resolve it  |
| `<leader>gg`                | Lazygit, colored by the region                              |
| `<leader>gl` / `<leader>gL` | Search commits / lazygit log                                |
| `<leader>gs` / `<leader>gS` | Changed files / stashes                                     |
| `<leader>gd` / `<leader>gf` | Diffview / this file's history                              |

Inside a toggleterm terminal, the bar at the top lists the quick git keys. Press `<Esc>` and then `<Space>g` to use them.

### back-to-basics

| Key          | Action                             |
| ------------ | ---------------------------------- |
| `<leader>kk` | Lesson with the coach              |
| `<leader>kb` | Lesson library                     |
| `<leader>kd` | Your solution beside the reference |
| `<leader>km` | The path as a map of levels        |
| `<leader>kC` | The concept map                    |

### Tests and debugging

| Key                         | Action                                |
| --------------------------- | ------------------------------------- |
| `<leader>Tt`                | Run the nearest test (neotest)        |
| `<leader>Tf`                | Run every test in this file           |
| `<leader>Td`                | Debug the nearest test                |
| `<leader>Ts`                | Test summary                          |
| `<leader>To`                | Output of the test under the cursor   |
| `<leader>Tw`                | Rerun this file on every save         |
| `]T` / `[T`                 | Next or previous failed test          |
| `F5`                        | Start or continue debugging           |
| `Shift F5`                  | Stop debugging                        |
| `F9`                        | Toggle breakpoint                     |
| `F10` / `F11` / `Shift F11` | Step over, into, out                  |
| `<leader>DB`                | Conditional breakpoint                |
| `<leader>Dp`                | Log point                             |
| `<leader>Dv`                | Toggle the debug view                 |
| `<leader>Dw`                | Watch the expression under the cursor |

On macOS, F11 shows the desktop unless "Use F1, F2, etc. keys as standard function keys" is on. `<leader>Di` steps into without it.

## Commands

| Command                                        | Action                                                                    |
| ---------------------------------------------- | ------------------------------------------------------------------------- |
| `:Franchise [elden_ring\|resident_evil]`       | Switch this week's franchise                                              |
| `:Quest [ticket role ref]` | Select a responsibility or search its history |
| `:QuestNext` | Choose the next step for the active ticket |
| `:YggStorage` | Inspect retention, preview cleanup or back up local history |
| `:YggHUD [atlas\|global\|classic]` | Open or switch the current franchise’s dashboard |
| `:YggDialogue` | Choose a companion dialogue presentation |
| `:YggAgents` | Inspect session agent activity |
| `:YggTask` / `:YggTasks` | Run an explicit project task or inspect its history |
| `:YggKeys` | Inspect effective editor mappings |
| `:YggWorkspaceProfile [name\|off]` | Report, assign or remove a session workspace profile |
| `:YggMemories` | Open companion memories |
| `:YggProvider` | Choose a provider for Git operations |
| `:Franchise new <name>`                        | Create a new franchise from the template                                  |
| `:checkhealth yggdrasil`                       | The tools, every franchise and which visual layers show here, and why not |
| `:Yggdrasil [switch\|profile <name\|off>]`     | The settings panel, flip one switch, or wear a profile                    |
| `:Region`                                      | Switch region theme                                                       |
| `:Opacity [90\|skin]`                          | Override the terminal opacity, or go back to the skin's                   |
| `:Title`                                       | Show the franchise's title screen                                         |
| `:Hud`                                         | Open the inventory HUD                                                    |
| `:Sound <event>`                               | Preview one of the franchise's sounds                                     |
| `:Banner felled\|great\|died\|grace\|cleansed` | Fire a banner                                                             |
| `:Motion`                                      | Toggle animations                                                         |
| `:Fog`                                         | Walk through a fog wall                                                   |
| `:Rest`                                        | Rest at a Site of Grace now                                               |
| `:Pixel`                                       | Preview the region's 8 bit sprite                                         |
| `:Voice [status\|live\|local\|write\|...]`     | The voice studio (status, live, local, write, last, ban, export)          |
| `:Boss`                                        | Toggle boss fights                                                        |
| `:Approval`                                    | How the week's character feels about you                                  |
| `:Ladder`                                      | The week's bosses, your health and today's deaths                         |
| `:Bestiary`                                    | The foes felled in this repo                                              |
| `:Expedition [minutes\|stop]`                  | A quiet focus block with its own rank                                     |
| `:Chronicle`                                   | The weeks you fought, as a grid                                           |
| `:Season <name\|off>`                          | Bring a season (halloween, winter, new_year, anniversary) for the session |
| `:Feats [preview]`                             | Every feat, or a preview of the unlock toast                              |
| `:YggWrapped[!] [YYYY-MM]` | Music and development recap. Use ! for this project |
| `:Wrapped [year\|week]`                        | The year in one card (`s` saves a PNG), or last week                      |
| `:Trial`                                       | Run the project's tests                                                   |
| `:Summon`                                      | Open Claude's panel, with the summoning menu when it is not running       |
| `:Forge`                                       | Write a long prompt for Claude in a float                                 |
| `:Trail`                                       | Walk the lines Claude changed this turn                                   |
| `:ClaudeFullscreen`                            | Let Claude's panel take the whole editor, or put the layout back          |
| `:Resize` / `:ResizeReset`                     | Move the window's borders with hjkl / put the layout back                 |
| `:Map`                                         | Open the project map                                                      |
| `:Repos` / `:ReposRescan`                      | Browse or rescan known repositories                                       |
| `:OpenFolder`                                  | Open the file tree at a folder you pick                                   |
| `:BrowseFolders`                               | Walk folders with hjkl, Enter travels to a repo                           |
| `:Review [number\|url]`                        | The selected provider reviews a PR's diff                                                |
| `:CI`                                          | Open the branch's CI run                                                  |
| `:Threads`                                     | Open review threads of the PR                                             |
| `:Phantom`                                     | Who wrote the line under the cursor                                       |
| `:Inscribe` / `:Inscriptions`                  | Write a message on this line / list them all                              |
| `:Snapshot`                                    | Save a framed PNG of the buffer or range                                  |
| `:Music [playpause\|next\|previous]`           | Control Cider or Apple Music without the panel                            |
| `:BtbPath`                                     | The back-to-basics path as a map                                          |
| `:BtbConcepts`                                 | The back-to-basics concepts as a map                                      |
| `:InsertTrace`                                 | Log who ends insert mode, until toggled off                               |
| `:Copilot auth`                                | Sign in to GitHub Copilot once                                            |
| `:VimBeGood`                                   | Practice vim motions as a game                                            |
| `:GrugFar`                                     | Find and replace across the project                                       |

## Tests

Specs live in `tests/` and run with plenary busted in a headless Neovim.

```sh
./scripts/test.sh
```

CI runs them on Linux and macOS for every PR, checks the format with `stylua --check lua tests init.lua` and lints with `selene lua tests init.lua` (`selene.toml`, with the Neovim globals in `vim.yml`) and checks the types with `./scripts/luals.sh`, lua-language-server reading Neovim's runtime the way the editor does. Run all three before pushing, mason installs them.

`./scripts/startup.sh [runs] [file]` measures median times to UIEnter, VeryLazy handlers and completion of the deferred queue in a pseudo-terminal. Open `:YggPerformance` for live module timings, memory, event counters and voice usage. `./scripts/check-core.sh` measures isolated core setup without plugins; CI uses a generous 3000 ms ceiling to catch large regressions. This is not a full startup benchmark.

## Demos

The GIFs and screenshots above are recorded with [vhs](https://github.com/charmbracelet/vhs) from the tapes in `docs/tapes/`. The script builds a sandbox of made up repos so no real project shows up, plus a made up back-to-basics world (a drawn path, a forged exercise and the coach's briefing, with a fake Claude) when the clone is in `~/Documents/GitHub/back-to-basics` or `$BTB_DIR`, then records every tape, or only the ones you name.

```sh
./scripts/record.sh
./scripts/record.sh music hud
./scripts/record.sh btb btb_re
./scripts/record.sh campaign dialogue
```

The music tape needs a song playing in Apple Music or Cider while it records. The Campaign and dialogue tapes use the Elizabeth opt-in with local portrait previews, sound and voice disabled. Record them in a terminal that can display the local portraits (or with chafa installed).

The landing page in `docs/` wears one region a day, like the editor. Its colors come from `docs/palettes.json`, which `./scripts/pages.sh` writes from the lore (franchises that need an opt in stay off it), and a spec fails when it falls behind a palette change.
