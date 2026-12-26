# Yggdrasil guide

The single English guide for daily work, configuration and module behavior.
Start with the workflows below. The command and key tables provide the full inventory;
the module references explain configuration and implementation details.
Open this file from any project with `:YggGuide` or the command palette's User guide action.

- [Existing checkouts](#existing-checkouts)
- [First five minutes](#first-five-minutes)
- [Selection and editing](#selection-and-editing)
- [Files and workspaces](#files-and-workspaces)
- [Next step](#next-step)
- [Instinct](#instinct)
- [Jira work queue](#jira-work-queue)
- [Companions and RPG](#companions-and-rpg)
- [Adding a character](#adding-a-character)
- [Aelith expression study](#aelith-expression-study)
- [Companion Studio](#companion-studio)
- [Requirements](#requirements), [installation](#install), [Windows and WSL](#windows-and-wsl), [keys](#keys), [commands](#commands)
- [Module references](#module-references)

## First five minutes

Leader is Space. `<leader>jh` means Space, then j, then h in Normal mode.
Uppercase letters matter. Type a command beginning with `:` and press Enter to run it.

| Goal | Keys or command |
| --- | --- |
| Find an action | Space twice opens the command palette. |
| Find a file | Ctrl-P or `<leader>ff` searches project files, recent files and open buffers. |
| Explore folders | `<leader>fe` opens the project tree. |
| See today's work | `<leader>jh` opens the HUD on [the day's queue](#queue-reference). Enter takes the next step of a row. |
| Review changes | `<leader>ps` opens changed files with their diff. Tab toggles staging. |
| Search history | `<leader>ph` opens commits with a patch preview. |
| Find any ticket | `/` on the HUD, `<leader>jT` or `:Ticket`. Enter [chooses what to do with it](#finding-a-ticket). |
| Open Jira | `:Jira` or `<leader>jJ`. `:Jira!` forces a refresh. |
| Work on a ticket | `<leader>pa` starts or selects a quest; `<leader>pn` continues it. |
| Save | `<leader>w` or `:w`. |
| Quiet the room | `:Yggdrasil profile focus`. |
| Check missing tools | `:checkhealth yggdrasil`. |

These flows use one file preview per tab, a shared picker, native buffers and splits,
and a single animation clock. Git changes and history use the same search and preview
language as files. Cinematic decoration follows the current character and can be stilled
with `:Motion`; the body of a notification stays readable throughout its entrance.

Escape cancels a Snacks picker directly from its search field. In Atlas, Escape leaves
the filter menu first, then clears the active filter. The palette beside the portrait
keeps shortcuts visible by dropping descriptions when space runs out. Settings,
Keepsakes, Travel Log and the project map follow terminal resizes. Move through
Keepsakes to read each goal in the footer.

History bounds automatic patches at 192 KiB or 1,600 lines. Large commits show a
file summary instead. Press Alt-D in History to read the full patch in a separate
tab with `less`, then `q` to return. Moving to another commit cancels the previous read.

The implementation stage in Campaign follows the saved quest from analysis (1/6)
through planning, implementation, verification and commit to preparing a PR (6/6).
That number shows position, not completion. Rework can move it back. Publication
still needs a confirmed result. Other roles and blocked tickets keep their own labels.

## Selection and editing

Drag with the mouse or hold Shift with the arrow keys. Backspace and Delete replace the
selection without replacing your clipboard. Type to overwrite it. Ctrl-C copies,
Ctrl-X cuts and Ctrl-V pastes in Select mode. Cmd-A/C/X/V/Z also work when the terminal
forwards those keys. Starting with `v` keeps normal Vim selection, `y` and `d`, and Vim's own
Ctrl-H, Ctrl-C and Ctrl-X. Backspace and Delete erase that selection too.

Ctrl-Space selects the syntax node under the cursor and grows it on every press, Backspace
shrinks it back. `S` over a selection surrounds it, while `S` in Normal mode opens Flash's
syntax labels.

This works in files, Git drafts, Forge and agent prompt drafts. In an agent terminal,
F6 opens an empty draft. Ctrl-S puts the text into that same agent's input without
submitting it. Escape, then `q`, discards the draft. `:PromptEdit` opens it from Normal
mode. Existing input is edited through the agent's external editor action when supported.
New terminals receive the lightweight Neovim editor through `EDITOR` and `VISUAL`.

Set `vim.g.yggdrasil_desktop_editing = false` to retain your previous selection behavior,
or `vim.g.yggdrasil_prompt_editor = false` to retain your previous external editor.

## Files and workspaces

| Where | Action |
| --- | --- |
| Project tree | `l` previews a file while keeping tree focus; Enter opens and keeps it. `h` closes a folder. |
| Tree preview | `P` toggles the floating preview; `L` focuses it. |
| File picker | Alt-v previews the selected file. |
| Editor | `<leader>bv` finds a preview; `<leader>bk` keeps it. Editing or saving also keeps it. |
| Buffer bar | `H` and `L` follow the visible buffer order. |
| Changed files | `<leader>ps` searches changes and shows their diff. Tab stages or unstages. Enter opens the file. |
| History | `<leader>ph` searches commits and shows their patch. |
| Workspace | `<leader>pl` selects Explore, Implement, Review or Restore. |

Explore opens the tree. Implement hides it while retaining code and agent splits.
Review opens Diffview in a separate tab. Restore closes that review or restores saved
widths and focus. Leave agent fullscreen before changing layouts.

Ctrl-R restore is deliberately absent from the Changes picker, so refreshing muscle
memory cannot discard file edits. Use explicit Git operations for destructive changes.
Commit and PR drafts retain Ctrl-R for requesting a rewrite. In those drafts `:w`
saves locally, Ctrl-D shows the diff, Ctrl-H restores draft history and Ctrl-S submits.

The tree refreshes on save, terminal exit and return to Neovim; `R` refreshes manually.
`<leader>pq` gathers files for the active quest. `:YggWorkspace TICKET-123` records paths
and window geometry for later, without saving unsaved text or processes.

## Next step

`Space n` reads where your work stands and lists the steps it allows, each with its reason and the keys
that do it. A number or Enter takes one, and only what you chose runs.

| Where the work stands | It offers |
| --- | --- |
| A Claude out of sight needs you or finished its step | That ticket's step |
| A file is not saved | `Space w` |
| Claude is building in this repository | Watching it, never a commit halfway |
| Conflicts | `Space ps` |
| Changes on the base branch | `Space gN` |
| Changes on a branch | `Space pc` and `Space TT`, the tests first when the last run failed |
| Commits without a PR, or not in it yet | `Space pp` |
| The PR waits for its review | Opening it |
| The PR is merged | `Space gM` |
| Always, at the end | The queue and finding a ticket |

Everything is about the repository of the file you are in, the same one the git keys act on. GitHub is asked
for a branch's PR at most every five minutes, or after 30 seconds when it did not answer. Until it does, the
panel says it does not know whether there is a PR.

The statusline speaks only when something cannot wait, and a click there opens the panel: a PR about to open
by itself, conflicts, or a Claude that needs you. A Claude with its own tab says its step at the right end of
the bar over it, where Ctrl-N takes it.

`lua/yggdrasil/next/`: `actions` decides the `steps` and the `alert`, `place.lua` reads the clone, `open()` is
the panel and `statusline()` the alert.

## Instinct

F4 shows context shortcuts beside the cursor without leaving a selection. Normal mode
also offers `<leader>uh` and `:Instinct`. The hint leaves when you continue. When space
is tight, only an explicit request shows a notification, with every shortcut whole.

`:Instinct apprentice` shows more learning prompts; `experienced` is the default;
`master` and `off` keep manual requests only. What to do after a commit or a PR is the [next step](#next-step).
`:Instinct reset` clears counters while preserving the profile. Focus, battery and
pairing profiles silence automatic hints. Counters store known command usage locally,
never typed text or keystroke sequences. Companion hints use local lines.

## Jira work queue

`:Jira` and `<leader>jJ` open assigned unfinished issues. The HUD's Today item reads a
cached snapshot: pending issues, issues in progress and overdue calendar due dates.
Completed issues are excluded. A due date of today is not overdue.

| Key in Jira | Action |
| --- | --- |
| Enter on an issue | Take its next step, the same as in the [day's queue](#queue-reference): a ticket to plan asks who takes it and is analyzed before any repository opens. |
| `p` on an issue | Travel to the repository that ticket is worked in and restore its session. |
| 1 through 9 | Travel to a project listed at the top of the queue. |
| `o` on an issue | Open that issue in the browser. |
| `r` | Refresh in the background, preserving the selected issue. |
| `q`, Escape | Close. |

A Jira project can span several repositories, so a ticket finds its own, here and in the
HUD's queue (`jira/route.lua`). The first of these that names one local clone wins:

1. The repository you chose for that ticket before.
2. Its Desk analysis, when it names a single repository.
3. The repository in its title, where an analysis leaves the main one.
4. Its labels, then the GitHub links in its description, when they lead to a single clone.
5. The project's entry in `projects` below.

When none does, it asks once with the project's mapped repository first, and remembers the
answer for that ticket only. Those fields are read from Jira when you open the ticket,
and only to find its repository. Nothing here changes a branch.

The shortcuts 1 through 9 travel by project instead: the first visit to an unmapped one asks
which local repository belongs to it. Both answers are saved in `yggdrasil_jira_projects.json`
under Neovim's state directory, by project (`TEAM`) or ticket (`TEAM-12`). Remove an entry to
be asked again. Use explicit configuration to give a project a default:

```lua
vim.g.yggdrasil_jira = {
  site = "https://your-team.atlassian.net",
  email = "your-account@example.org",
  service = "jira-api-token",
  token_env = "JIRA_API_TOKEN", -- outside macOS, the variable that holds the token
  projects = { TEAM = "~/work/team-project" },
}
```

On this Mac, configuration can be discovered from Claude's existing
`~/.claude/skills/ticket-analyze/scripts/jira_rest.sh`: only SITE, EMAIL and SERVICE are
read as text. The helper is not executed. `security find-generic-password` retrieves the
token from macOS Keychain. Everywhere else `secret-tool` is asked first when it is installed
(`service` and `account`, the email, name the secret), then the environment variable that `token_env`
names, never the token itself. Store the secret once with
`secret-tool store --label=Jira service jira-api-token account your-account@example.org`, which asks
for it. When no place has it the queue says so. Curl receives credentials over stdin. No token is
added to process arguments, repository files, notifications or logs.

The queue only reads data. [Review decisions](#reviews-reference) can update issues. The queue uses Jira Cloud’s enhanced search endpoint,
[`/rest/api/3/search/jql`](https://developer.atlassian.com/cloud/jira/platform/rest/v3/api-group-issue-search/),
following `nextPageToken` until the search finishes. Failed requests or a pagination loop
retain the last successful snapshot and show the failure. Refreshes occur on startup and
focus return at most once per five minutes, or on explicit request. The HUD render never
performs network or credential work. Issue snapshots stay in memory. Project mappings and confirmed review account mappings
persist. Set `vim.g.yggdrasil_jira = false` to disable the integration.

## Companions and RPG

Scarlet Witch waits in Westview, a [sealed world](#franchise-the-worlds): pin it with
`vim.g.yggdrasil_region = "westview"` to work on her. She participates in the
same weekly approval, persistent affinity, choices, memories and companion director as
the existing RPG cast. Her story values careful repairs: 30 approval opens doubt, 90
plus a conflict repair or shipped fix permits the turn, and 200 opens devotion.
Each role keeps its own record. Existing Aelith, Shadowheart and Magik progress stays
under its original state keys.

`:Companion Scarlet Witch happy` previews one of Wanda's 12 expressions. Try
`thinking` for ticket analysis, `smug` for a commit and `proud` for an opened PR.
The Westview portrait stays available if an expression file is missing.

`:Approval` shows the active role's week, affinity and unlocked memories.
`:YggMemories` gathers remembered milestones. `:YggDialogue compact|immersive|cinematic`
changes presentation. `:Yggdrasil avatars` toggles portraits; setting
`vim.g.yggdrasil_glances = false` disables only editor corner reactions.

## Adding a character

**Goal.** A role should feel like the same person across the HUD, a failing test and a
quiet moment in the editor. For Elizabeth, preserve her likeness while changing the
costume, world and performance. Read the [voice notes](voices/elizabeth.md) and the
existing region first. A name alone can point to the wrong interpretation: Aelith is
a Tarnished who fights unarmed and appears in no game or book.

### Write the brief before editing

Copy this into the task. Fill it from the request and existing references. If a choice
would change the identity or scope and the sources disagree, ask about that choice.
Continue the independent work.

```text
Role and version of the character:
Franchise / universe / region / display name / asset ID:
Requested scope and reference companion:
Keep unchanged (face, outfit, state keys, other roles):
Visual references and signature details:
Voice, relationship, vocabulary to avoid:
One line for a failed test and one for a successful handoff:
Progression, unlocks and voice source, if requested:
Assets available, missing or awaiting review:
```

| Request | What to deliver |
| --- | --- |
| Add a region | World, palette, named places, portrait, editor appearance and region switch. |
| Canonize like Magik, Shadowheart or Aelith | Region plus original writing, story, choices, progression, memory and the full set of reactive expressions. Compare capabilities with the named reference. Keep her story, unlocks and wardrobe specific to her. |
| Change one expression, outfit or line | Limit the diff to the requested item and its checks. Preserve the rest of the set. |

Do not invent an outfit, a Fish voice ID, a romance, an unlock condition or a new
global effect to fill a gap. Record any narrower scope the user explicitly chose.
If art is missing, ship the useful independent work and describe the role as partial.

### Build the role

Paths in the first column are relative to `lua/yggdrasil/franchise/lore/elizabeth/`
unless marked otherwise. For a different franchise start in its own lore.

| Files | Decisions and checks |
| --- | --- |
| `regions.lua`, `universes.lua`, `init.lua` | Reuse the right universe. Override local names through the region atlas. Check places, enemies, HUD labels and travel. A Westview change must leave Limbo intact even though both use Marvel. |
| `presentation.lua`, `regions.lua` | Define the palette, frame, motif, state labels and timing. Check tabs, tree, cursor, save feedback, banners, pickers and notifications. Keep shared renderers independent of character names. |
| `companions.lua` | Register the stable asset ID, exact display name and any fallback portrait. Keep existing costume folders and unlock predicates. |
| `voices.lua`, `script.lua`, role module such as `magik.lua` | Pair written reactions with spoken takes and stage direction. Use only variables supplied by the event. Preserve a written path when audio is unavailable. |
| `companion.lua`, `scenes.lua`, `choices.lua`, `lua/yggdrasil/voice/story_registry.lua` | Connect the same display name to the director and region to its choices. Check chapter continuity, the weekly arc and persistent affinity. Add story partners only when the brief calls for them. |

Write for the actual outcome. After analysis, the user may delegate to a teammate.
Reserve praise for shipping until something shipped. For a failed test, a restrained
Westview line could be “One thread slipped, Cris. Show me the first failure.”
Read the line without the name. If it fits every role, revise it. Compare the first
and final stages for earned changes in trust. Keep routine editing quiet.

### Review the artwork

1. Compare the role reference in `images/`, the HUD crop and figure in
   `images/portraits/`, and the existing neutral expressions. Use the reference to
   check Elizabeth's eyes, jaw, hairline and proportions. Keep costume and accessories
   consistent with the chosen version.
2. Establish a neutral portrait first. Review neutral, happy and smug side by side
   before expanding the set. Keep the camera, lighting, eye line, scale and shoulders
   steady. For smug, try an eyebrow and a small asymmetric smile. Watch for hollow
   cheeks, a pushed jaw, missing headwear and clipped hair.
3. Save one distinct PNG per expression in `images/companions/<id>/`. Follow
   `M.faces` in `lua/yggdrasil/voice/characters.lua`. The current set is
   `neutral`, `happy`, `smug`, `angry`, `thinking`, `worried`, `flustered`, `sleepy`,
   `proud`, `affectionate`, `laughing` and `surprised`. Check each requested outfit
   separately.
4. Review a labeled sheet at full size and in the small editor slot. Verify that a
   change of expression keeps the same face in place. A still image can support
   dialogue while art is pending. Duplicating it across filenames proves nothing.

### Character onboarding package

Keep one package per role, including all declared outfits. Start with the
[brief](#write-the-brief-before-editing). Record who supplied the references,
the intended look, and any limits on their use. Keep private notes, credentials,
voice samples and saved game data outside the art folder. When a workflow
requires source material as an attachment, supply the relevant package with
that request. Exporting a ZIP only creates a local file.

1. Register the role in the companion registry and link its exact display name
   to the region. Check the region's portrait, figure and alternate looks.
2. Add the expression PNGs in the registered folders. Keep alternate outfits
   separate, with their existing unlock rules. Follow the
   [motion layout](#adding-motion-to-a-portrait) for each animated expression.
3. Run `:CompanionStudio coverage`. Investigate a missing base before preparing
   further poses. Open `:CompanionStudio <name> <face>` and press `i` for details.
4. Run the exporter from the repo root. It needs Neovim and `zip` on PATH.

```sh
nvim -u NONE -n -i NONE -l scripts/companion-pack.lua aelith
```

Omit `aelith` to build a ZIP for every registered role. Use the asset ID
(e.g. `scarlet_witch`) for a single role. Each run prints fresh paths in a
temporary folder. Copy packages you want to keep before the OS cleans it up.
The adjacent `coverage.txt` always covers the full cast.

| Package entry | Review |
| --- | --- |
| `manifest.json` | Confirm the role, region, universe, outfits and per-expression inventory. Check `missing_references` and each expression's `missing` list. |
| `timing` in the manifest | Each sequence lists the pose and hold time in milliseconds at normal speed, including personality adjustments. The pose named `neutral` means the selected expression's resting image. |
| `images/portraits/` | Compare the declared region portraits, figures and alternate looks against the brief. |
| `images/companions/` | Review original expression PNGs and compatible motion poses at both editor and HUD sizes. |

Check the archive with `unzip -t <path-to-zip>` and inspect
`unzip -p <path-to-zip> manifest.json`. Check the actual images as well.
The exporter uses registered paths and excludes unrelated files. A package
can represent work in progress. Keep artwork coverage, visual approval,
voice, story, progression and editor integration as separate acceptance checks.

### Westview example

The four identifiers serve different purposes. The region is `westview`, the world
is `marvel`, the registered name is `Scarlet Witch` and the asset ID is
`scarlet_witch`. Keep the progression key `elizabeth/westview`. The performance
follows Marvel Rivals with occasional WandaVision references.

Westview is sealed, so start with `nvim --cmd 'let g:yggdrasil_region = "westview"'`, then run these
separately with avatars enabled.

```vim
:YggUiPreview
:Companion Scarlet Witch neutral
:Companion Scarlet Witch happy
:lua print(require("yggdrasil.voice.avatar").file("Scarlet Witch", "happy"))
:Approval
:YggMemories
```

A path ending in `images/portraits/elizabeth_scarlet_witch.jpg` confirms the
fallback. For a dedicated happy expression expect a readable
`images/companions/scarlet_witch/happy.png`. Inspect the rendered result too.
`tests/yggdrasil/characters_spec.lua` checks the twelve images and tests missing art
separately. See [Companions and RPG](#companions-and-rpg) for preview commands.

### Character acceptance checklist

Mark each applicable item verified, pending or outside the requested scope. Report
what you ran, what you saw and any missing evidence.

- [ ] The brief identifies the version, reference files and scope. The diff leaves
  unrelated roles, provider settings and state keys alone.
- [ ] The HUD and `:YggUiPreview` read correctly at wide and narrow widths. Switch
  away and back. Check for old colors, stale portraits and misplaced overlays.
- [ ] Review the [onboarding package](#character-onboarding-package) and record
  portrait coverage, animation coverage and outstanding files per outfit.
- [ ] Each requested expression resolves to its own readable asset and passes visual
  review. Check with avatars and motion disabled as well.
- [ ] In a disposable project, exercise analysis followed by delegation, then a
  separate implementation through commit and PR previews. Use `<leader>pc` and
  `<leader>pp`. Cancel before submitting. Check the dialogue and portrait placement.
- [ ] Test failure, recovery and handoff with local events. Check written output
  without Fish Audio. Report live audio separately if tested.
- [ ] With isolated test state, switch roles, return and advance the week. Confirm
  weekly and lifetime values independently. Never reset a real profile to test.
- [ ] Extend the relevant specs for assets, story and presentation. Run
  `./scripts/test.sh` and `./scripts/check-core.sh` from the repo root. Record visual
  review separately from automated results.

## Aelith expression study

Run `:CompanionMotion Aelith` or choose **Companion motion** from the command palette.
The preview runs only on request and uses the equipped outfit. Each expression
lasts 650 ms. The study repeats every 2.6 seconds, going from neutral to
thinking, happy and back to neutral. It uses the shared motion
clock and the portrait renderer's existing cache. It is an expression study, not a
finished blink, breathing cycle, video or lip sync. No new illustration or voice request
is made. With motion disabled, it holds one static expression.

Close with `q` or Escape. Losing focus, resizing, switching region or toggling motion
stops the study. It occupies its own image slot, so it does not remove HUD or music art.
The preview requires installed portraits and either terminal image support or Chafa.
A terminal of at least 40 columns by 22 rows is required.

### Companion Studio

Try `:CompanionStudio Magik teasing`, `:CompanionStudio Aelith daydreaming`
or `:CompanionStudio Shadowheart ahem`. Each uses its own portrait and six
motion frames. The throat clearing gesture follows the first detected pause
between 240 and 1100 ms in a local clip. Written lines hold the full gesture for
1.25 seconds. Late analysis and machines without ffmpeg use an 820 ms hold.

The older source archive lives outside the runtime tree. From a full clone,
run `./scripts/restore-companion-art.sh` to recover and verify
`.local-art/Archive.zip` from Git. If your checkout is shallow, fetch the
history containing commit `c0d3fbb` first. The script preserves an existing copy.

Run `:CompanionStudio` from an editing window or the palette. It opens the
current companion when available. Try `:CompanionStudio Aelith angry` to see
the original angry portrait. `:CompanionMotion Aelith angry` opens the same view.
The name alone in `:CompanionMotion Aelith` still plays the four expression study.

| Key | Action |
| --- | --- |
| `j` / `k` | Next or previous expression |
| `h` / `l` | Previous or next character |
| Space | Pause or resume |
| `[` / `]` | Pause and step backward or forward one pose in the sequence |
| `s` / `f` / `p` / `m` | Simulate a clean save, failing test, passing test or commit |
| `v` | Switch preview sizes on narrow screens |
| `o` | Cycle unlocked outfits in the preview |
| `1` / `2` / `3` | Neutral, thinking or sleepy expression |
| `t` | Compare the selected rhythm on a complete neutral portrait, then return |
| `+` / `-` | Change playback speed between 0.5×, 1× and 1.5× |
| `i` | Inspect missing or incompatible poses and shared Chafa cache usage |
| `c` | Replace the preview with the coverage report for all registered outfits |
| `r` | Replay the selection |
| `q` / Escape | Close the panel |

At 62 columns or more, the expression list shows coverage alongside a large
portrait and a synchronized 14 × 7 cell editor preview. In smaller terminals,
press `v` to see the list and editor preview. The playback line shows the current
step, pose, hold time in milliseconds and playback speed. A pose can appear
several times in one cycle. The coverage count measures distinct image files.

Simulations use the editor's expressions and return to neutral after five seconds
at normal speed with motion enabled. They stay inside Studio and never save
a file, run tests, create a commit or trigger dialogue. Press `r` to reload the
art and restart playback.

Run `:CompanionStudio coverage` directly for a text report, even with avatars
or motion disabled. Use `j` and `k` to scroll and `q` to close. The report
counts every declared outfit on disk, including locked ones, without unlocking
or equipping anything. It runs on demand. Reopen to refresh.

- **Portraits** counts base PNGs with a readable PNG signature and size header.
- **Motion** counts expressions with a timing profile and all six additional
  poses matching the base dimensions. A partial set contributes to **Extra
  frames** while its expression remains static. The remaining count assumes
  full motion for every declared face.
- Each outfit lists its totals, missing bases, unknown profiles and any face
  with at least one usable extra pose. A matching header cannot verify full
  decoding, transparency, alignment or character likeness.

The count in the preview belongs to the selected expression. **Static · 1/7** means only its
base portrait is present. **Animated · 7/7** means all six additional poses are
available. **Timing on neutral** explicitly borrows the current outfit's neutral
portrait to demonstrate timing. Changing faces exits this comparison.
The preview never equips an outfit or changes affinity.

Aelith, Magik and Shadowheart each have seven frames for all twelve classic expressions.
Open `:CompanionStudio Aelith angry` and press `j` to switch to thinking.
Sleepy keeps her eyes closed with a slight nod. Laughing tightens her squint
as she smiles.

Press `t` to compare the timing on the neutral face. Press it again to return
to the selected expression. The example below uses one face for three rhythms.

![Three rhythms using one portrait](../images/demo/aelith-profiles.gif)

The HUD, editor, dialogue and Studio loop each complete expression while visible.
Refreshing the HUD preserves the current frame. A new expression replaces the
previous one. The original face stays visible if poses are missing or motion is off.
The shared clock pauses when Neovim loses focus. Studio closes on focus loss.
Use `<leader>um` for motion and `:Yggdrasil avatars` for portraits. Studio needs
at least 36 columns by 21 rows and either terminal image support or Chafa.

#### Adding motion to a portrait

For an existing `<outfit>/<face>.png`, place six aligned transparent PNGs at
`<outfit>/motion/<face>/`. The base and pose dimensions must match. Use
`lowered.png`, `closed.png` and `breath1.png` through `breath4.png`.
The first two describe the eyelids and the other four progress from a slight
inhale to its peak. Keep the same face, camera, clothing and silhouette.
Check all seven in Studio and use `i` to identify missing frames. Review alignment
visually as a matching canvas alone cannot guarantee it.

The twelve shared rhythms live in `lua/yggdrasil/voice/motion/profiles.lua`.
A companion declaration may include `motion = { blink = 1.2, breath = 1, rest = 0.8 }`.
Each multiplier scales the duration of that gesture in 75 ms beats, rounded to
at least one beat. Values range from 0.5 to 2 and default to 1. Each cycle reuses the same image layers.
The Chafa cache is bounded at 32 entries and 4 MiB.

### Night owl preview

Run `:CompanionOwl` or choose **Night owl** from the palette. The owl takes two
breaths over 7.2 seconds, blinks once and then twice, and rests. Press `r` to
replay or `q` or Escape to close. With motion disabled the owl stays still.
This manual preview uses terminal cells and leaves automatic reactions alone.

![Night owl motion preview](../images/demo/owl.gif)

## Requirements

- Neovim 0.11 or newer (0.12 recommended)
- git
- A [Nerd Font](https://www.nerdfonts.com/) in your terminal
- The `tree-sitter` CLI, which builds the parsers
- Optional: `ripgrep` and `fd` for faster pickers, and `gh` for PRs, CI and review threads
- Optional: Claude Code or Codex CLI for drafts and reviews. Pick one per operation with [`:YggProvider`](#git-providers).
- Optional: a GitHub Copilot account for inline suggestions. Run `:Copilot auth` once, the first use downloads Copilot's language server

## Existing checkouts

Keep the checkout directory, any symlink to it and your usual Neovim profile.
The repository rename requires no state migration. In the checkout, check
`git remote -v` first. If origin points to the former upstream, run **one**
of the following commands, matching your existing transport. Keep fork remotes intact.

```sh
git remote set-url origin https://github.com/thecristopher/yggdrasil.git
# Or for SSH
git remote set-url origin git@github.com:thecristopher/yggdrasil.git
```

Verify with `git ls-remote origin HEAD` and `:checkhealth yggdrasil`.
Update repository names in any personal watch lists. Leave local project paths
unchanged so Atlas can find your recent work and project settings.

## Install

To try it first without touching your own config, run it under its own `NVIM_APPNAME`. Its plugins and state live apart from `~/.config/nvim`, and `--clean` removes all of it.

```sh
curl -fsSL https://raw.githubusercontent.com/thecristopher/yggdrasil/main/scripts/try.sh | bash
# later: ./scripts/try.sh --clean (or the same curl with "bash -s -- --clean")
```

To keep it, back up any existing config first, then clone this repo where Neovim looks for its config.

```sh
# macOS and Linux
git clone https://github.com/thecristopher/yggdrasil ~/.config/nvim
```

```powershell
# Windows
git clone https://github.com/thecristopher/yggdrasil $env:LOCALAPPDATA\nvim
```

Launch `nvim` and lazy.nvim bootstraps itself and installs every plugin on the first run. Mason installs the language servers.

On a new Mac, `./scripts/install.sh` does the rest in one go: it installs every tool in the `Brewfile` (ripgrep, fd, gh, lazygit, chafa, ImageMagick and the Nerd Font among them), links `~/.config/nvim` to the clone when nothing is there yet, turns on the pre-commit checks, and installs each plugin at the version `lazy-lock.json` pins. Without Homebrew it lists what is missing instead. On Linux it skips the macOS only formulas and the font casks, goes on when a formula fails, and copies the sigils font to `~/.local/share/fonts`. `:checkhealth yggdrasil` then says what each missing tool would unlock.

Every option is a global with the `yggdrasil_` prefix (`vim.g.yggdrasil_sound = false`, `vim.g.yggdrasil_franchise = "elizabeth"`), set them in `lua/yggdrasil/options.lua`, or in `lua/yggdrasil/options_local.lua` (git ignores it) for the ones only your machine wants.

The on and off ones also live in one panel: `:Yggdrasil` or `<leader>jo` lists every switch by group, `<CR>` flips one on the spot and the choice is kept for the next start. A switch you set in `init.lua` keeps the last word and shows as pinned. Profiles flip several at once. Choose `cinematic`, `balanced` or `battery` to control background work and effects. The `focus` profile drops the sound, voices and celebrations, `pairing` goes quiet and plain for a shared screen, `demo` turns everything on, and `off` puts every switch back (`:Yggdrasil profile <name>`, `<leader>jp` or `p` in the panel). See [the settings reference](#settings-reference).

## Windows and WSL

macOS is the daily driver. The choices for WSL and Windows below are covered by specs that take the
platform as an argument, but nobody has run Yggdrasil on a Windows machine yet, and
`scripts/install.ps1` is untested too. Report what breaks.

Ghostty ships its app for macOS and Linux, so on Windows the closest setup is WSL2 with WSLg and
Ghostty for Linux inside it. Clone and run `./scripts/install.sh` inside WSL, and keep your projects in the Linux
home and not under `/mnt/c`, which is [what Microsoft recommends](https://learn.microsoft.com/en-us/windows/wsl/filesystems)
for speed.

| | WSL2 | Native Windows |
|---|---|---|
| Install | `./scripts/install.sh` | `scripts/install.ps1`, untested, never touches an existing config |
| Clipboard | `win32yank.exe`, then wl-clipboard, then xclip, else OSC 52 | Neovim's own detection |
| `:Snapshot` to the clipboard | `powershell.exe`, else `wl-copy` | `powershell.exe` |
| Jira token | `secret-tool`, then `token_env` | `token_env` |
| Sigils | In Ghostty with the font installed, open a new window after installing it | No, only Ghostty draws them |
| Files changed outside nvim reach the language servers | Only with `inotifywait` (`inotify-tools`) | Yes |
| Ghostty's font, opacity, shaders and backdrop | With Ghostty 1.2 or newer, reloaded with `SIGUSR2`. Not tried on a real machine yet, and inside tmux it shows from the next reload | No |
| Desktop notes from Claude's hook, lowering the music for a voice, the resident sound player | No, macOS only | No, macOS only |

- **OSC 52 only copies.** With no clipboard tool a yank reaches Windows through the terminal, and `p`
  gives back the last thing copied in that nvim, because asking the terminal for the clipboard can
  block for seconds. Paste from Windows with the terminal's own key. A `vim.g.clipboard` set in
  `options_local.lua` wins over all of this.
- **File watching.** Neovim leaves it off on Linux because its watchers there are too limited, so
  Yggdrasil only turns it on when `inotifywait` is there.
- **What this machine uses** is under Platform in `:checkhealth yggdrasil`.

## The worlds

| Module                 | What it does                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| ---------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `yggdrasil/franchise` | Picks the world the config speaks. Elizabeth is the one that ships: a journey through [worlds](#franchise-the-worlds), a new one every Monday, with her beside you in all of them. Any lore folder you add takes turns with it. `:Franchise` or `<leader>jf` switches until the week ends, `vim.g.yggdrasil_franchise` pins one. Each lore also picks its `mechanics`: Elizabeth crosses through a portal, fights duels and rests under the World Tree, and a world may bring its own (fog in the Lands Between, a door in Raccoon City). Every lore says things its own way in `lines.lua`: the HUD's labels, hints and greetings, and what the commit and PR helpers, `:Review` and `:Trial` say while they work. A lore with `opt_in = true` only plays where `vim.g.yggdrasil_opt_in` names it, set in `lua/yggdrasil/options_local.lua`, which git ignores |
| `yggdrasil/themes`     | Catppuccin Mocha recolored per region (three open in Elizabeth: Limgrave, the Shadowfell and Limbo). One world per week, the same in every repo and every launch. Picking another with `<leader>jr` or `:Region` holds until the week ends, and traveling between repos never changes it. `vim.g.yggdrasil_region` pins one                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| `yggdrasil/skin`       | Dresses components per franchise: float borders, gutter signs, statusline separators and tabs. Elizabeth wears thin square frames with rounded pills, and each region lays its own over them                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| `yggdrasil/chrome`     | The editor speaks the franchise: the mode badge says ROAM or SURVIVE and fades into the next mode, line numbers fade away from the cursor, notifications say what they are about and count their repeats, pickers take an inventory or grace layout, and the command line becomes a Typewriter or an Incantation                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| `yggdrasil/title`      | A title screen in big block letters (a shimmer or a drip) once a day per franchise and on every switch, `:Title` shows it again, `vim.g.yggdrasil_title = false` skips it                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| `yggdrasil/terminal`   | Paints the terminal around nvim with the region's background, and switches iTerm profiles, Kitty opacity or the Ghostty font and opacity per franchise. `:Opacity [90\|skin]` or `<leader>uo` picks your own opacity, kept until set back to `skin`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| `yggdrasil/sound`      | Plays the franchise's sounds for titles, doors, deaths, the merchant and the HUD (see [Sounds](#sounds))                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| `yggdrasil/motion`     | The shared animation engine, one clock for every animation so they move on the same frame. `<leader>um` or `:Motion` stills everything, ambient loops stop while nvim is unfocused, and `vim.g.yggdrasil_motion_pace` (0.25 to 1) makes every animation quicker at once                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| `yggdrasil/drift`      | The region's weather drifts through the empty rows under the last line of prose and in empty buffers, never over code. `vim.g.yggdrasil_drift = false` turns it off                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| `yggdrasil/pixel`      | The region's 8 bit sprite pops at the top right on saves and banners, `:Pixel` previews it                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| `yggdrasil/whitespace` | Trims trailing whitespace on save, only on the lines you changed                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |

### Borrowing the engine

The worlds, the games and the screens also work inside another config, installed as a plugin next to snacks.nvim, and `require("yggdrasil").setup({ only = { ... } })` takes just the modules you want. Here, `vim.g.yggdrasil_modules = { skip = { "music" } }` turns modules off. The versioned Lua API exposes module health and documented event subscriptions without starting additional modules. See [the engine reference](#engine-reference).

### Your own world

Each franchise is a folder in `lua/yggdrasil/franchise/lore/<name>/`, found on its own with nothing to register: `regions.lua` holds the palettes, `skin.lua` how components look, and `init.lua` the bosses, weather, banners, words, coach and mechanics. `:Franchise new Silent Hill` copies the template into a new folder, and `:checkhealth yggdrasil` lists what it still needs (missing words, bosses, weather, portraits, palette contrast).

## The start screen

| Module              | What it does                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| ------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `yggdrasil/hud` | Opens Atlas: your projects under the living scene of the week's world on a tall window |
| `yggdrasil/hub` | Classic layouts use shimmer, regional weather and a typed message. Atlas uses a brief light sweep over the logo. |
| `yggdrasil/palette` | `<leader><leader>` (or `?` on the HUD) lists everything Yggdrasil does, each with its key                                                                                                                                                                                                                                                                                                                                                          |

## Fighting your code

| Module                   | What it does                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| ------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `yggdrasil/boss`         | The region's boss arrives with a health bar at moments you can see coming: a new branch of work, merge conflicts and the final level of a back-to-basics path. Each step lands a hit, the last one fells it. In Elizabeth the villain steals the scene: every hit owed is a broken heart and each one mends it. `:Boss` or `<leader>ub`                                                                                                                                                                                   |
| `yggdrasil/branch_fight` | Creating a `feature/`, `bugfix/`, `hotfix/`, `dev/` or `develop/` branch calls the region's boss. Every commit made with `<leader>pc` lands a hit as hard as its diff, each taking a little less than the last and none of them felling it, a commit made elsewhere counts only when it is the first, its first push takes some more and its PR (`<leader>pp`) fells it. The branch keeps the boss that called it out, whatever day its PR opens. The bar only shows at those moments, over code: a hit that lands under the HUD, Claude's panel or a draft waits for the next page of code. The fights live in `yggdrasil_branch_fights.json` in state                                                                                                                                                                                                                                                                                                               |
| `yggdrasil/conflicts`    | Merge conflicts fight back: a buffer with conflict markers brings The Understudy to steal the scene, each conflict resolved lands a hit and the header counts the conflicted files left in the repo                                                                                                                                                                                                                                                                                                                                                                                |
| `yggdrasil/banner`       | Banners fired by commits, PRs, test runs, new projects, region changes and long fights with errors. `:Banner felled\|great\|died\|grace\|cleansed`                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| `yggdrasil/voice`        | The character of the week's region speaks up when tests pass or fail, CI finishes, a push lands or a boss falls, in their own dialogue box at the bottom center, never in the notification stack, and only one speaks at a time. Lines live in each lore's `voices.lua`, written from the sheets in `docs/voices/`, and roles cast with a Fish Audio voice say them out loud (cached takes first, `:Voice` shows the studio). Every role has her own, and `:checkhealth yggdrasil` asks each region for every moment. `vim.g.yggdrasil_voice = false` silences them |
| `yggdrasil/approval`     | The week's character keeps count of how you work, and her approval moves her through her arc. Shadowheart starts the week loyal to Shar and Aelith sworn to the Two Fingers, and if your green tests, pushes and PRs win them over, Shadowheart turns to Selûne and Aelith to the Dark Moon, and each ends it as yours. Each stage has its own lines and voice takes, and `:Approval` shows where you stand                                                                                                                                                                                                        |
| `yggdrasil/bestiary`     | Every kind of error or warning you clear by editing is a foe felled, named from the franchise's enemies by its code. `:Bestiary` / `<leader>jb` shows which ones you fight the most in the repo                                                                                                                                                                                                                                                                                                                                                                                                                  |
| `yggdrasil/deed`         | A new PR is celebrated for what it solved, not for its branch's name: the draft says whether it ships a fix, a feature, a release or polish and what it did, the character names it out loud, and a release or a big change earns the great banner                                                                                                                                                                                                                                                                                                                                                               |
| `yggdrasil/ladder`       | A week of bosses for a region that has one, gentler on Monday and deadlier by Friday (Shadowheart's climbs from Auntie Ethel to Viconia DeVir, Aelith's from Margit to Godfrey), each with its own voice to enter, taunt, kill you and fall. Failures cut your health, successes mend it, zero is YOU DIED and a revival. `:Ladder`                                                                                                                                                                                                                                                                          |
| `yggdrasil/runes`        | The tally of what your work earns, hearts in Elizabeth. Saves and banners pay out, dying leaves a bloodstain                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| `yggdrasil/results`      | Ranks each run from S to D by fixes and saves, and the HUD shows the last one. A run counts only the time you were active: a gap of more than 5 minutes between two moves, edits or focuses is a break                                                                                                                                                                                                                                                                                                                                                                                    |
| `yggdrasil/chronicle`    | `:Chronicle` / `<leader>jc`: the last 20 weeks as a grid, each day lit by its run's rank and your commits in the repo                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| `yggdrasil/feats`        | Twelve feats you unlock once and keep (your first foe, a week in a row, an S rank, a 3 AM save, four hours in one run...). Each one slides in as a toast with the franchise's sound, `:Feats` / `<leader>ja` shows the showcase. A full year after your first day the cycle rises (Journey 2, New Game Plus 2, Encore 2) and the region's boss comes back carrying it                                                                                                                                                                                                                                            |
| `yggdrasil/wrapped`      | `:Wrapped [year]` / `<leader>jw`: the year in one card, hours, days, ranks, your best day, your nemesis and the feats you unlocked and the song you played the most while working. `s` saves it as a PNG in `~/Pictures/Yggdrasil`. The first start of each week tells how the last one went, `:Wrapped week` tells it again                                                                                                                                                                                                                                                                                     |
| `yggdrasil/season`       | Halloween brings rising embers, the end of December snows, New Year sparkles, and the day in `vim.g.yggdrasil_anniversary = "MM-DD"` brings Elizabeth and hearts. A choice made with `:Franchise` still wins. `vim.g.yggdrasil_seasons = false` turns them off                                                                                                                                                                                                                                                                                                                                 |
| `yggdrasil/expedition`   | `:Expedition [minutes]` / `<leader>je`: a focus block. Sounds, animations and quiet notifications step aside, the statusline counts down and the end ranks the block on its own                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| `yggdrasil/trial`        | `:Trial` / `<leader>TT` runs the project's tests in the background and announces the verdict                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| `yggdrasil/map`          | `:Map` / `<leader>jm` shows every folder as a room, red while errors or TODOs are left in it, blue once cleared                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| `yggdrasil/zones`        | The first time you walk into a folder each day, it is announced like a new area                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| `yggdrasil/rest` | After 5 idle minutes in normal mode the editor [rests](#opening-after-the-opening) in the week's world, or by a fire on a small window. A keyboard key wakes it (the mouse never does), `:Rest` rests now |

### Combat flourishes

Every world answers the small things in its own way. F12 locks on to where it lands with the reticle or laser of the world you are in. An edit that clears a diagnostic parries it, an undo of several lines rewinds them on screen, the search match you land on pulses, a staged hunk tosses a heart to the counter, and a push slides in an "Obtained" toast. Closed folds wear a seal and a modified buffer's tab carries a relic. The mode badge turns its name over letter by letter. `vim.g.yggdrasil_combat = false` turns the flourishes off.

## Git, CI and pull requests

Travel shows the destination branch under the project name. Returning to a project,
opening the commit helper and choosing PR branches briefly light the corresponding
stop above the editor. These labels show where you are, not what has shipped.
The destination picker starts with the suggested base. Confirm your choice before
drafting. The heading takes no input and steps aside on small screens, resize,
focus loss or a new action. Use `:Motion` or turn off cinema to skip it.

| Module               | What it does                                                                                                                                                                                                                                                      |
| -------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `yggdrasil/git`      | Quick branch, pull, push, merge, stash and undo keys under `<leader>g`, plus the related change staging `<leader>pc` uses. lazygit (`<leader>gg`) covers the rest                                                                                                 |
| Commits and PRs | `<leader>pc` previews staging and drafts a commit. `<leader>pp` previews the branch diff and drafts a PR. Both follow [your style guide](#your-own-style-guide). `:w` saves locally and Ctrl-S submits. |
| `yggdrasil/review`   | `:Review [number\|url]` / `<leader>pr` asks the selected provider to analyze any PR's diff into a float, `d` opens the diff per file                                                                                                                                                 |
| `yggdrasil/ci`       | The branch's CI run in the statusline in the franchise's words, asked to `gh` in the background. A run that finishes while you work fires the felled or the died banner, `:CI` / `<leader>gi` opens it                                                            |
| `yggdrasil/threads`  | The open review threads of the branch's PR sit at the end of their lines. `<leader>mc` lists them, `<leader>mo` opens the conversation and `<leader>mr` resolves it on GitHub after asking                                                                        |
| `yggdrasil/phantom`  | `<leader>gw` shows who last wrote the line as a phantom: blue for others, gold for your past self                                                                                                                                                                 |
| `yggdrasil/messages` | Ground messages left on lines of code, kept per repo. `<leader>mw` writes one, `<leader>md` erases it, `<leader>ml` lists them all                                                                                                                      |

## Moving around

| Module            | What it does                                                                                                                                                                                                                                                                                                                                                           |
| ----------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `yggdrasil/repos` | A background repo scanner, the Sites of Grace project picker (`<leader>fp`) and automatic project root. Traveling keeps the session of the repo you leave and restores the one you arrive at, files with unsaved changes are never closed (`vim.g.yggdrasil_project_sessions = false` turns it off). Switching branch with `<leader>gb` keeps a session per branch too |
| `yggdrasil/fog`   | The fog wall that rolls over the editor when you travel, `:Fog` or `<leader>uf`. A world whose `travel` is `door` or `portal` goes through `yggdrasil/door` or `yggdrasil/portal`, and into a project each world crosses its own way: Shar's moon, the grace or a stepping disc                                                                                                |
| `yggdrasil/find`  | The pickers that need more than one Snacks call: recent files per repo (`<C-a>` flips to everywhere) and branches with their sessions                                                                                                                                                                                                                                  |
| `yggdrasil/dive`  | F12 family: go to definition, Glance peek, references and F2 rename. `K` hover docs arrive dressed as item descriptions                                                                                                                                                                                                                                                |
| `yggdrasil/links` | Ctrl+click opens the link under the mouse in a terminal, `<leader>to` opens the last one any terminal printed, like the dev server's localhost                                                                                                                                                                                                                         |

`:OpenFolder` opens the file tree at a folder you pick, and `:BrowseFolders` walks folders with hjkl, Enter travels to a repo.

## Claude Code

Interactive Claude and Codex sessions share the selected region's character and current
affinity stage. This includes sessions opened through Spirit Summons. Technical output,
code, commits and PRs keep the plain style. Start a new session after switching characters
or advancing affinity to pick up the updated instructions.

Claude Code can wear Yggdrasil too. One command wires it into `~/.claude/settings.json`, keeping everything already there and a backup of the settings from before (`settings.json.yggdrasil.bak`):

```sh
nvim -l claude/install.lua --dry-run   # list what would change
nvim -l claude/install.lua
```

- **Statusline**: the model on top and both usage limits below it as the role's bars (HEX and CHAOS for the Scarlet Witch). The branch stays in the editor's statusline right under it, so Claude Code keeps its room
- **Theme**: nvim rewrites `~/.claude/themes/yggdrasil.json` from the region's palette on every region or franchise change, and Claude Code reloads it on the spot. Restart Claude Code once after the first install so it sees the new themes folder
- **Spinner verbs**: every franchise's `claude.verbs`, like "Seeking grace" or "Combining herbs"
- **Sounds**: grace when Claude finishes, died when it fails, the fog wall or the door when it asks for permission

### The panel

`<leader>acc` summons Claude the franchise's way. With no Claude running it asks which conversation (a new one, the last one, a past one or plan mode) and whether it opens beside your code or with the whole editor. Press the number of an option to take it. `<leader>acM` asks at any time. The panel slides in while the summon sign rises or the radio crackles. Claude's hooks tell the editor what it does over `$NVIM`, so the panel follows along:

- **Crown**: the panel's winbar says what Claude is doing in the world's words ("Pondering", "Checking the files", "Reading the map"), with the permission mode's sigil, the context left as an estus flask or a typewriter page, one ally per helper alive, the tasks done, the model and the cost. A compaction drinks the flask or spends an ink ribbon
- **Aura**: the border beside the panel breathes in the region's accent, reads Fine, Caution or Danger
- **Trail**: every edit glows where it landed, keeps a mark in the sign column until the next prompt and lights the file in the tree. `<leader>acj` walks the turn's changes, and an edit about to land on a buffer you have not saved warns first
- **Quest**: when Claude plans its work in tasks, the region's boss walks on and every task done lands a hit
- **Loot**: a turn of 20 seconds or more ends on a card with the files, lines, tools, helpers and time
- **Forge**: `<leader>aci` opens a float to write a long prompt in (on a selection it starts with an at mention of those lines), `<C-s>` sends it as one paste
- **Arena**: `<leader>acF` travels into fullscreen through the fog, the door or the portal
- `<leader>acp` jumps to the Claude that waits for an answer, in the panel or in its ticket's tab

`vim.g.yggdrasil_summon = false` leaves the panel plain. The hooks only run for the tools the panel shows and take a few milliseconds each.

Inside nvim, `<leader>acl` sends the function under the cursor to Claude, `<leader>ace` types an ask to fix the buffer's diagnostics into its prompt so you can add to it before sending, and `<leader>acr` / `<leader>acC` start Claude on a past conversation or the last one.

Every AI lives under `<leader>a`, one letter per tool: `<leader>ac` is Claude and `<leader>ao` is Codex. `<leader>aoo` opens Codex beside the code through [sidekick.nvim](https://github.com/folke/sidekick.nvim), `<leader>aob`, `<leader>aos` and `<leader>aol` send it the file, the selection or the function, `<leader>aoe` asks it to fix the diagnostics and `<leader>aop` picks one of sidekick's prompts.

Codex runs inline with `--no-alt-screen` so you can scroll back through the conversation with the mouse or trackpad, just like in Claude. For keyboard navigation, press `Ctrl-\` then `Ctrl-n` to enter Normal mode and `i` to resume typing.

The sounds follow the Sound and Voice switches and the mixer. `YGGDRASIL_CLAUDE_SOUND=0` mutes them too, and `vim.g.yggdrasil_claude_ui = false` stops nvim from touching the theme. Organizations that set `allowManagedHooksOnly` keep the sound hooks from running, the rest still works.

### Your own style guide

Claude follows one style guide in this config: `.claude/commands/my-style.md`. It is loaded into every Claude Code session opened here, it backs `/my-style`, and `<leader>pc` / `<leader>pp` send it to Claude when drafting commits and PRs.

It is Cristopher's guide, so replace that file with yours and everything follows it. To use it outside this repo too, link it as a global command:

```sh
ln -sf ~/.config/nvim/.claude/commands/my-style.md ~/.claude/commands/my-style.md
```

## Music

`yggdrasil/music` puts the song playing in Cider (macOS, Windows, Linux) or Apple Music (macOS, Windows) in the statusline. `<leader>o` or a click on it opens the now playing panel: the album cover beside the song, artist and album, a two row equalizer, the progress bar, and the lyrics from LRCLIB swept karaoke style. `p` plays or pauses, `n` and `b` skip, `l` shows or hides the lyrics and `j` / `k` scroll the ones without timing. `:Music [playpause|next|previous]` controls it without the panel.

Song changes update the panel and listening history without notifications or character
dialogue. The music glyph stays visible from 60 columns, including while
typing or using a terminal. The music component shows synced lyrics while the panel is closed,
falling back to the song when lyrics are unavailable. Click the approval meter to open `:Approval`.

Cider needs its API on in Settings > Connectivity, and `vim.g.yggdrasil_cider_token` when it asks for a token (nvim warns once when Cider refuses it). On Windows, Apple Music is read through the system media controls with Windows PowerShell. `vim.g.yggdrasil_lyrics = false` starts with the lyrics hidden, `vim.g.yggdrasil_music = false` turns it all off.

## back-to-basics

`yggdrasil/btb` brings [back-to-basics](https://github.com/thecristopher/back-to-basics) in: daily drills by hand, coached by the character of the week's region on a stage with their portrait: Elizabeth in the role of the week, or the region's own character in another franchise.

- `b` on the HUD or `<leader>kk` starts the lesson, `<leader>kb` opens the library of lessons fought so far
- Saving runs the tests, and failing ones land on your solution as warnings on the line they broke
- Hints are sold by the franchise's merchant and cost runes
- Clean solves fell the enemy, level ups bring the great banner, and the pass that ends the day closes it with a rank
- `<leader>kd` opens your solution beside the reference with Claude's review on the lines it names
- `<leader>km` / `:BtbPath` draws every track as a map of levels, `<leader>kC` / `:BtbConcepts` the concepts as rooms

Needs the clone in `~/Documents/GitHub/back-to-basics` or `vim.g.yggdrasil_btb_dir`.

## The editor underneath

Plugin specs live in `lua/plugins/`, one file per concern, managed by lazy.nvim.

- **LSP** through native `vim.lsp.config` and mason, servers in `lua/plugins/lsp.lua`. Treesitter runs on its `main` branch, nvim-lint runs only the linters that are installed (on save and on `<leader>cl`), and shell files are left to bashls, which runs shellcheck itself
- **Pickers** are all Snacks: files, grep, recent, branches, the palette and Sites of Grace
- **Completion** with blink for the LSP, paths and snippets, while Copilot writes ahead as ghost text: `<Tab>` takes it, `<M-w>` a word, `<M-a>` a line, `<M-]>` / `<M-[>` cycle and `<C-]>` dismisses. After an edit Copilot also guesses the next one (copilot-lsp), and `<Tab>` in normal mode jumps there and applies it. Inside a back-to-basics exercise Copilot stays quiet, blink only completes function and method names from the LSP and signature help stays hidden
- **Tests** with neotest (vitest, jest, pytest, plenary) under `<leader>T`, while `:Trial` owns the whole suite verdict
- **Debugging** with nvim-dap and dap-view, F5/F9/F10/F11 plus `<leader>D`. js-debug and debugpy come from mason
- **Editing**: quicker.nvim makes the quickfix list editable (change a line, `:w` writes it back), yanky.nvim keeps a yank history, grug-far finds and replaces across the project, multicursor adds cursors, nvim-ufo folds with a hidden line tally, and spell checks English and Spanish in markdown, commits and text
- **Snapshots**: `<leader>cp` / `:Snapshot` saves the buffer or selection as a framed PNG in the region's colors and copies it (macOS, Wayland, and Windows or WSL through PowerShell), or says where the file is
- **Inside Cursor or VS Code** only the allow listed editing plugins load
- **`:InsertTrace`** logs every exit from insert mode with the keys right before it, for when something keeps kicking you out

A few classics from ThePrimeagen's setup live here too: cloak.nvim masks `.env` values so secrets never show on a shared screen or a snapshot, `<leader>cw` replaces the word under the cursor across the file, `<leader>cx` makes the file executable, `:VimBeGood` trains your motions, and `<leader>ur` makes it rain. Dying makes it rain on its own, `vim.g.yggdrasil_rain = false` keeps the code standing.

### Terminals

Everything works in iTerm. A few extras are worth turning on:

- **Fonts per franchise in iTerm.** Link the profiles once, then add `vim.g.yggdrasil_iterm_profiles = true` to `lua/yggdrasil/options.lua`. Elizabeth switches to JetBrains Mono Medium with a light blur.

  ```sh
  ln -s ~/.config/nvim/terminal/iterm/Yggdrasil.json ~/Library/Application\ Support/iTerm2/DynamicProfiles/
  ```

- **Fonts per franchise in Ghostty.** nvim writes the franchise's font, opacity and blur to `~/.config/ghostty/yggdrasil` and asks Ghostty to reload it (AppleScript on macOS, a signal to the Ghostty nvim runs in on Linux, from 1.2 on). Include it once from your Ghostty config, the `?` keeps Ghostty quiet while the file does not exist yet. Reloading applies to every Ghostty window, and leaving the last nvim empties the file so Ghostty goes back to its own look, while other nvims still open keep it. `vim.g.yggdrasil_ghostty_config = false` turns it off.
- **Shaders per franchise in Ghostty.** The same file adds the franchise's GLSL cursor trail from `shaders/`: embers, a laser sight or floating hearts on every jump, never touching the text at rest. They follow `<leader>um`, and `vim.g.yggdrasil_shaders = false` turns them off.

  ```
  config-file = ?~/.config/ghostty/yggdrasil
  ```

- **A scene behind the code.** In Ghostty the franchise hangs its own backdrop behind the editor: misty hills under Limgrave or rain under Raccoon City's red emergency light, painted with the region's colors and rendered once with `rsvg-convert`. `vim.g.yggdrasil_backdrop = false` turns it off.
- **The Dock and the window speak too.** Ghostty's Dock icon wears the franchise's frame and colors, its own progress bar follows every long wait and a desktop notification tells you when one ends while you are in another app.
- **Fonts and sigils.** With `font-monaspice-nerd-font` installed each franchise writes in its own Monaspace (Xenon, Krypton or Argon) with handwritten Radon italics, and the Yggdrasil Sigils font (`fonts/`, copied by `./scripts/install.sh`) draws the franchise's own marks, a grace, a herb, a heart, where the Nerd Font glyphs were.
- **Cutscenes.** Big banners play inside letterbox bars, every diagnostic an edit fells pops its damage and its name, opening another buffer burns the old page away, and `:Lantern` leaves only the lines around the cursor in the light.
- **The light of the hour.** Dawn, the golden hour and the night lean the editor's backgrounds toward their own color and the change crossfades in slowly, the text always keeps its contrast.
- **Neovide.** Run it in Neovide and the cursor throws pixiedust, fires a railgun or lands with a sonic boom per franchise, with blurred floats that cast shadows.
- **Ghostty startup.** If the terminal identity query times out, Atlas can still use the Snacks image profile when both `TERM=xterm-ghostty` and `TERM_PROGRAM=ghostty` identify a direct session. SSH, multiplexers and explicit `SNACKS_GHOSTTY` overrides keep their existing detection.
- **Real image portraits.** Ghostty, Kitty and WezTerm speak the kitty graphics protocol, so the HUD shows the portraits as actual pictures instead of chafa's half blocks. The portraits are JPEG, so snacks needs ImageMagick to convert them (`brew install imagemagick`), without it they stay in chafa. Ghostty is the closest to iTerm in feel: `brew install --cask ghostty`.

Portraits in `images/portraits/` are 828x1008 crops of the originals in `images/`, sharp enough for terminals that draw real pixels on a dense screen, with contrast and color lifted on the game art so it also survives half block rendering, while real photos (`PHOTOS`) keep their own color and only get a touch of sharpening. `python3 scripts/portraits.py` builds them with the face centered, from where `FACES` says it sits in each original, pass names to rebuild only those. A region whose portrait is missing simply shows the HUD without art.

### Sounds

Every sound is made from scratch by `python3 scripts/sounds.py` out of synthesized tones and noise, with ffmpeg for the echo. The music of the opening and the rest is written in `scripts/score.py` and each world's own in `scripts/worlds.py`, `--music` builds it alone and `--music limbo` only that world's. Run it again after tweaking a recipe, or pass a franchise to rebuild only that one. `:Sound died` previews any of them.

To use your own instead, drop audio files into `sounds/elizabeth/` (or your franchise's folder), or into `sounds/elizabeth/worlds/<region>/` for one world alone, named after the moment they belong to: `title`, `door`, `fog`, `portal`, `rest`, `boss`, `merchant`, `felled`, `great`, `died`, `grace`, `cleansed`, `region`, `zone`, `phantom`, `continue`, `summon` (the spirit calling bell that opens back-to-basics' coach stage), `comfort`, `bought`, `welcome`, `weapon` (clips kept on disk, back-to-basics lessons no longer play them), `expedition` (the last sound before an expedition goes quiet), `trophy` (a feat unlocked, built here for every world), and the inventory HUD's `hud_open`, `hud_close`, `hud_move`, `hud_select`, `hud_back`. Variants like `died_2.wav` take turns. `python3 scripts/sounds.py --import ~/Downloads/clip.mp3 elizabeth bought` brings one in trimmed and leveled like the rest, and `--clips` finishes every clip again. Every sound plays at 60% volume (`VOLUME` in `yggdrasil/sound/actions`). Missing files stay quiet, `vim.g.yggdrasil_sound = false` silences everything.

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
| `<leader>jO` | [Spirit Operations](#roadmap-spirit-operations) across projects. Pin one task with Space and compare with `c` on another. |
| `<leader>jg` | [Spirit Summons](#roadmap-spirit-summons) for Claude and Codex in separate Git worktrees. Press `i` to integrate selected hunks. |
| `<leader>jS` | Skill Tree for optional Vim movement practice |
| `<leader>jw`               | The year card (Wrapped)                                                        |
| `<leader>je`               | Start or end an expedition (focus block)                                       |
| `<leader>jd`               | Open the desk                                                                  |
| `<leader>jf`               | Choose this week's franchise                                                   |
| `<leader>jr`               | Choose a region theme                                                          |
| `<leader>jR`               | Next region theme                                                              |
| `<leader>ji`               | Choose a photo for the classic HUD                                           |
| `<leader>jq`               | Answer the week's character while she waits for you                            |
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
| `<leader>cl`                | Lint this file with the linters installed here                                                                                  |
| `af` / `ac` / `aa`          | Function, class or parameter (`i` for the inside), `ai` conditional, `al` loop, `ak` block. `ab` and `aB` stay Vim's            |
| `]f` / `]c` / `]a`          | Next function, class or parameter (`[` for the previous one). In a diff `]c` and `[c` walk its changes                          |
| `/` then `<Esc>`            | Search matches stay lit until Escape in Normal mode                                                                             |
| `<leader>cx`                | Make this file executable                                                                                                       |
| `<leader>cj`                | Split a one line table, call or array into lines, or join it back (treesj)                                                      |
| `<leader>cd`                | Databases (dadbod), with tables and columns completed in SQL buffers                                                            |
| `<leader>cw`                | Replace the word under the cursor in this file (`<C-w>` clears the prefilled word)                                              |
| `<leader>uc` / `<leader>uC` | Toggle the `.env` cloak, or peek one line                                                                                       |
| `[y` / `]y`                 | Right after a paste, swap it for the older or newer yank                                                                        |
| `x` / `c` / `p` in visual   | Never touch the clipboard: only a yank or a `d` cut lands in it, and pasting over a selection twice pastes the same thing twice |
| `"ax` / `"aciw`             | A register named first receives what `x`, `X`, `c` or `C` removes. `"+` counts as unnamed, `d` cuts to the clipboard            |
| `<C-n>`                     | Add a cursor on the next match (multicursor)                                                                                    |
| `<A-Up>` / `<A-Down>`       | Add a cursor above or below                                                                                                     |
| `<leader>Ma`                | Add a cursor on every match                                                                                                     |
| `<leader>mw` / `md` / `ml`  | Write a message on this line / erase it / list every message in the repo                                                        |

While several cursors are active, `n` / `N` add the next or previous match, `q` / `Q` skip one, `<Left>` / `<Right>` switch the main cursor and `<Esc>` clears them.

### Git, CI and PRs

Check and Combine load Git previews in the background and reuse the result for
three seconds. Moving away discards a late preview. The branch monitor reads
up to 100 runs on HEAD and keeps the latest attempt per workflow and event.
Open `:CI` to inspect a failure. The PR / CI filter also shows the revision,
pending checks, requested changes and outstanding reviews. An approval only
gets a merge action with a passing rollup. The action opens GitHub for review.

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
| `<leader>ga`                | Stage related changes (skips .env, logs, swap files and conflicts still open) |
| `<leader>gz`                | Stash everything, untracked included                        |
| `<leader>gZ`                | Pop the latest stash                                        |
| `<leader>gu`                | Undo the last commit, only while no remote branch has it, keep its changes staged |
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
| `:Franchise [name]`       | Switch this week's franchise                                              |
| `:Quest [ticket role ref]` | Select a responsibility or search its history |
| `:QuestNext` | Choose the next step for the active ticket |
| `:YggGuide` | Open this unified guide in a new tab |
| `:Ticket [words]` | [Find any ticket](#finding-a-ticket) and choose what to do with it |
| `:Queue` | Ask Jira and GitHub again and open the [day's queue](#queue-reference) |
| `:Jira[!]` | Assigned issues, cached metrics and local project shortcuts; ! forces refresh |
| `:Companion <name> [expression]` | Preview a companion, including names with spaces |
| `:CompanionStudio coverage` | Audit portraits and motion by character and outfit |
| `:CompanionStudio [name] [face]` | [Inspect portraits, timing and missing poses](#companion-studio) |
| `:CompanionOwl` | Preview blinking and breathing, then replay with `r` |
| `:CompanionMotion [name]` | Loop the expression study, Aelith by default |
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
| `:Opening`                                     | Play the week's world opening                                             |
| `:Opening yggdrasil`                          | Play the journey of the week and choose its world                         |
| `:Title`                                       | Show the franchise's title screen                                         |
| `:Hud`                                         | Open the inventory HUD                                                    |
| `:Sound <event>`                               | Preview one of the franchise's sounds                                     |
| `:Banner felled\|great\|died\|grace\|cleansed` | Fire a banner                                                             |
| `:Cutscene commit\|pr [boss]`                 | Preview the scene of a commit or a PR on the boss you name                |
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
| `:YggWrapped[!] [YYYY-MM]` | Listening sessions, track rankings and development activity. Use ! for this project |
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

CI runs them on Linux with stable Neovim for every PR, checks the format with `stylua --check lua tests init.lua` and lints with `selene lua tests init.lua` (`selene.toml`, with the Neovim globals in `vim.yml`) and checks the types with `./scripts/luals.sh`, lua-language-server reading Neovim's runtime the way the editor does. Mason installs them.

`./scripts/check.sh` runs everything CI runs, all at once, and prints only what failed. The pre-commit
hook (`.githooks/pre-commit`) runs it on a copy of exactly what is staged, so a file left out of the
commit fails here and not in CI. `./scripts/install.sh` turns it on, or
`git config core.hooksPath .githooks` in a clone you already have.

`./scripts/startup.sh [runs] [file]` measures median times to UIEnter, VeryLazy handlers and completion of the deferred queue in a pseudo-terminal. Open `:YggPerformance` for live module timings, memory, event counters and voice usage. `./scripts/check-core.sh` measures isolated core setup without plugins; CI uses a generous 3000 ms ceiling to catch large regressions. This is not a full startup benchmark.

## Release policy

Development follows `main`. For a reproducible checkout, record the commit
with `git rev-parse HEAD` and keep its matching `lazy-lock.json`.
The first stable release is planned as `v1.0.0`. Use major versions for
incompatible changes to public commands, settings or saved state, minor
versions for compatible features and patch versions for fixes. Before
tagging a release, verify CI, a fresh install and an upgrade from an existing
profile. Document any migration and recovery steps in the release notes.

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

## Module references

- [Agents](#agents-reference)
- [Approval](#approval-reference)
- [Banner](#banner-reference)
- [BTB](#btb-reference)
- [Campaign](#campaign-reference)
- [Characters](#characters-reference)
- [Chrome](#chrome-reference)
- [CI](#ci-reference)
- [CInema](#cinema-reference)
- [Claude Panel](#claude-panel-reference)
- [Claude UI](#claude-ui-reference)
- [Combat](#combat-reference)
- [Completion](#completion-reference)
- [Deed](#deed-reference)
- [Desk](#desk-reference)
- [Desktop](#desktop-reference)
- [Engine](#engine-reference)
- [Floats](#floats-reference)
- [Franchise](#franchise-reference)
- [Git](#git-reference)
- [HUD](#hud-reference)
- [Ladder](#ladder-reference)
- [Leader](#leader-reference)
- [Links](#links-reference)
- [Logins](#logins-reference)
- [Motion](#motion-reference)
- [Music](#music-reference)
- [Performance](#performance-reference)
- [Pixel](#pixel-reference)
- [Plugin Audit](#plugin-audit-reference)
- [Progress](#progress-reference)
- [Repos](#repos-reference)
- [Resize](#resize-reference)
- [Queue](#queue-reference)
- [Quest](#quest-reference)
- [Memory](#memory-reference)
- [Reviews](#reviews-reference)
- [Roadmap](#roadmap-reference)
- [Settings](#settings-reference)
- [Sigils](#sigils-reference)
- [Signpost](#signpost-reference)
- [Skills](#skills-reference)
- [Skin](#skin-reference)
- [Sound](#sound-reference)
- [Standup](#standup-reference)
- [Summon](#summon-reference)
- [Tasks](#tasks-reference)
- [Terminal](#terminal-reference)
- [Themes](#themes-reference)
- [Threads](#threads-reference)
- [Tree](#tree-reference)
- [Voice](#voice-reference)

## Agents reference

`:YggAgents` and the Today tab show the latest observations from the shared agent
gateway. The view stays in memory for the current editor and keeps at most 40
entries. Refresh the panel with `r`. The existing provider integrations and Spirit
Operations remain responsible for their own workflows.

- Claude hook events record lifecycle observations, including when a turn ends.
- A watched terminal opening or closing is an editor observation, not a task outcome.
- Correlated `YGG_RESULT` markers are labeled reported. They do not grant permission,
  approve a review, confirm a code change or award affinity.
- A Workbench draft only records preparation, never submission.

The terminal observer captures bounded batches of changed rows before repaint and
retains run and worktree matching. Results are still best effort: a marker may be
missing, split across a redraw or overwritten before it is observed. No persistent
process, prompt text, transcript or extra provider request is created.

Use `:YggAgents claude`, `:YggAgents codex`, `:YggAgents reported` or
`:YggAgents attention` to filter the latest observations, or press `f` in
the panel. Attention includes reported blocks and failures and observed
confirmation requests or failed hooks. It is a last-known cue, not a
live approval queue or an assertion that a task still needs intervention.

## Approval reference

`lua/yggdrasil/approval/`: the week's character keeps count of how you work. Only a region whose
`script.lua` entry has an `arc` does: Shadowheart (`shadowfell`), Aelith (`limgrave`),
Magik (`limbo`) and Scarlet Witch (`westview`). Every
moment that goes through `require("yggdrasil.voice").say` is witnessed first (`witness`), whether a
voice speaks or not, and moves her approval by `DELTAS` in its actions: green tests, CI, commits,
pushes, PRs, felled bosses, cleared conflicts and finished skills (`ticket_analyzed`,
`ticket_implemented`, `pr_reviewed`, see [summon](#summon-reference)), a feat unlocked and a focus block
seen through (`feat_unlocked`, `expedition_done`) win her over, failed tests and broken CI
cost you. Claude's own work counts too: a long turn that ends well (`claude_wrapped`), a failed one
(`claude_failed`) and the suites it runs (`claude_tests_passed`, `claude_tests_failed`), in the
editor through yggdrasil/summon and outside it through Claude's hooks (`tally`, which counts without
opening a scene, so the editor's next check plays the scene it reached through `settle`).
An arc may value moments its own way: `deltas` in the arc overrides `DELTAS` moment by moment and
can add moments the shared table leaves out (`delta` in its actions). Shadowheart, a cleric, values
what mends (green tests, cleared conflicts, shipped fixes) and judges a death softer, and Aelith, a
fighter, values felled bosses, CI and what ships and shrugs off a red test.
Approval never sinks below `FLOOR`. Version 2 of `yggdrasil_approval.json` keeps a weekly record per
franchise and region in `roles`. Switching back restores points, history, choices and scene flags.
Only Monday rolls the week. The first write migrates the surviving legacy record and its endings,
even when a different character is active. Lost records cannot be inferred from an ending.

The permanent bond starts with the surviving positive balance above the weekly head start.
Only positive changes add affinity. The first weeks of doubt, turning and devotion persist.
At 30, 90 and 200 affinity, `:Approval` reveals a memory and the director can play it during an
idle pause. After at least 24 hours away, a morning or region arrival can use a reunion line
for that tier and the previous companion. Weekly story requirements still apply.
Daily totals come from the active week's `history` via `by_day`.

At 350 lifetime affinity per role, Shadowheart, Magik and Aelith can slip a double meaning
into an ordinary successful commit, push, CI or PR reaction (8% chance, ten minutes between
jokes per role per session). Story lines and scripted victories keep priority. The first take
uses `daydreaming`. The correction opens with `ahem`, then turns `flustered` or `teasing`.
Both takes use your regular dialogue and voice settings, including Fish Audio when enabled.
Set `vim.g.yggdrasil_banter = false` to disable these lines.

Approval puts her in one of the `STAGES` of her arc:

- `guarded` until `arc.doubt_at`
- `thawing` from there, which plays the `doubting` scene once on the way in
- `turned` once approval reaches `arc.turn_at`, which plays the `turned` scene once. An arc with
  `turn_needs` also waits until the week witnessed one of those moments (`ready_to_turn`): Aelith
  only defies the Fingers once a boss fell (`boss_felled`, or `boss_fell` when the boss says its
  last words). Magik needs a resolved conflict, a shipped fix or a defeated boss. Until then `:Approval` and the HUD say (`waiting_on`)
  what she waits for. A moment in `turn_needs` is counted even when it is worth no points
- `devoted` once turned and past `arc.devoted_at`, which plays the `devoted` scene once

A week that reaches Saturday before she turned is sealed (`seal`, checked a moment after startup
and every time nvim gets the focus back, so a session left open for days hears it too): the
`sealed` scene plays once and she stays `guarded` until Monday. A week that ended unturned with no
weekend start to seal it is still remembered as sealed when the next one begins. The scenes are moments of the
stage they open (`SCENES`, urgent in yggdrasil/voice), so they queue behind the line speaking.

Two more scenes follow the clock. On Friday from `LAST_CALL_HOUR` on, a week that has not turned
yet plays `last_call` once (`last_call`, also checked after every witnessed moment): she warns
you that tomorrow seals it. On the first start of a new week she half remembers how the last one
ended (`ending`: devoted, turned or sealed, kept per role in `endings` when `current` starts a week
over, so characters taking turns from `vim.g.yggdrasil_rotation` each remember their own, and read
back into `last`) and plays `recalled_devoted`, `recalled_turned` or `recalled_sealed` once
(`recall`). `clock_scenes` runs recall, last call and seal in that order a moment after startup
and on `FocusGained`, and returns every scene that is due, so the startup check saves and plays them together.

How the last week ended also gives the new one a head start (`head_start`, `HEAD_START` in its
actions, a share of the arc's `doubt_at`): after a devoted week she starts halfway to doubting (15
of 30 for Shadowheart, Aelith, Magik and Scarlet Witch), after a turned one a quarter of the way (7), after a sealed one
at zero. `current` adds it once when it starts the week over and keeps it in `head_start`, so
`:Approval` can say where the week began. The rest of the week still has to be earned.

Some scenes ask for an answer (`choices` in the lore, by region, stage and scene, Elizabeth's in
`lore/elizabeth/choices.lua`): Shadowheart, Aelith and Magik ask it on `last_call` (guarded and thawing)
and on `doubting`. Magik also offers a choice on `turned`. Once her line is over (`on_over` in `voice.say`, or after
`ANSWER_WAIT_MS` when it never plays) a quiet notice says she is waiting for your answer and the heart
wears a `?`. Nothing takes the focus: `<leader>jq`, a click on the heart or `a` in `:Approval` open the
panel, with her words over two or three answers (`approval/question.lua`).
The one picked moves her approval by its `delta` (`choose`, never below
`FLOOR`), is kept in `chose` so each scene is answered once a week (`can_choose`), and she says
her `reply` out loud like any other line (the `answered` moment), written when Fish Audio cannot. The
replies are voiced while she speaks (`prepare` in the studio), within the daily budget. An answer
that crosses a line plays that scene right after (`settle`). Closing the panel keeps the question
open (`pending`), and so does ignoring the notice: the HUD says she waits for your answer and the same keys open it,
until the week is sealed or she moves to a stage without answers for it.

`hub_item()` gives the HUD her stage, meter and what she waits for as one item, read from the
saved state only, `use` opens `:Approval` and `check` lists the same report.

A staged entry keeps its shared fields (`voice`, `arc`) and puts the rest under `stages`, one table
per stage: in `script.lua` each stage has a `brief` (what the studio's writer is told about where
she stands, through `bond` in the studio's actions) and its own `takes`, in `voices.lua` each stage
has its own written lines. `staged(entry, stage)` flattens an entry to one stage, so the voice, the
studio, the prune, `:checkhealth` and the specs read a stage like any other role, and
`every_stage` lists them all. Each stage is its own role in the studio (`franchise/region/stage`),
with its own fresh takes and bans. `:Approval` shows her stage, her approval and the next line.

A heart at the right end of the statusline (`heart.lua`, its glyph, beat and flight in `actions/heart.lua`)
opens `:Approval` with a click, or her question while she waits for an answer. It is an outline while she is guarded and fills as she warms, in a color that
follows her stage. When you gain approval it beats, the character's own glyphs (`skin.approval.flies`, each
region may lay its own) fly out of it, and how much it was stays beside it until you look, a few more glyphs
leaving three more times, 20 s apart. When you lose some it breaks and shows how much, and nothing flies. The
flight takes no focus and never interrupts a transition (a scene, the letterbox, a banner, a travel, a page
burning away): it leaves once the screen has been calm for about a second, and one cut short by a transition
leaves again after it. Stilled motion, a focus
block and `vim.g.yggdrasil_hearts = false` keep the heart still.

The HUD shows her approval and the next line to reach (`hub_item`, `meter` in its actions, like `14/30`). `:checkhealth`'s franchise check refuses an arc that counts a moment no voice says.

## Banner reference

`lua/yggdrasil/banner/`: confirmations for commits, PRs, `:Trial`, arrivals and long fights
with errors. Preview with `:Banner felled|great|died|grace|cleansed`.

The character's universe selects the words, frame and animation, including inside Elizabeth:

| World | Victory | Presentation |
| --- | --- | --- |
| Elden Ring | ENEMY FELLED | Gold band, staggered letters and cinematic bars |
| Resident Evil | THREAT NEUTRALIZED | Status report with a scan from left to right |
| Baldur's Gate 3 | ENCOUNTER WON | Ornamental seal revealing from the center |
| Marvel | VILLAIN DEFEATED | Comic panel with a quick entrance |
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

## BTB reference

`lua/yggdrasil/btb/` and `lua/plugins/btb.lua`: back-to-basics (the clone in
`~/Documents/GitHub/back-to-basics`, or `vim.g.yggdrasil_btb_dir`). The coach of the week is the
`character` of the week's region (`coach_of` in `yggdrasil/btb/actions`): the ones in
`PARTNERS` by their own btb persona, anyone else handed to btb as `{ id, character, franchise }`
so it summons them once, without romance, and the stage draws the region's portrait for them. A lore
whose `coach` names `played_by` and a `bond` (Elizabeth's) makes the coach that person in the role
(`played_coach`, persona `elizabeth-<role>`), and btb summons them with the bond instead of the ally
rule: the role's personality leads every line and every exercise, the bond only slips through in a
small detail, and a changed bond makes btb summon them again. A region's `coach_note` is added to
the bond when btb could not know the character (Aelith is the learner's own Tarnished, from no
game or book). The coach's quick reactions and the comment on a pass go to the voice's
dialogue box through btb's `speak` hook (`M.speak`), never in a notification, and a written line
there waits for a voice still speaking. `coach.training` and `coach.lessons`
naming the hub key and the HUD tab. The stage draws the coach with `yggdrasil/hud/portrait.lua` in its
own `btb` slot, coach moments reuse the HUD sounds (quiet while the coach talks, so a clip never
crosses her voice), and every `User BtbResult` fires `felled` on a
clean solve or `great` on a level up and pays the XP in runes (a redo pays nothing) without the
merchant's milestone visit. The plugin puts
failing tests on the solution as warnings (on the line the stack or traceback reached), `<leader>kd`
opens the solution beside the reference with Claude's review on the lines it names, a redo's winbar
races its ghost, and a lesson never asks questions: a pass goes straight to what comes next.
What the coach says out loud when the lesson opens or a hint is bought shows in the dialogue box
too, the stage only carries btb's own words.
`before_hint` gets `M.before_hint` here, so each hint is sold at the franchise's shop (`coach.hint`,
`coach.buy`, `coach.leave`) in silence: a lesson belongs to the coach, so the merchant never
speaks inside one. A clean pass is the coach's to cheer (`solve_moment`), a second failed submit
only plays `hud_back`, and `User BtbHint` takes its XP out of the runes and has the coach say the
hint out loud. btb calls the sound hook (`on_sound`) once per moment wherever
its line shows, and the hook leaves `hint` to `User BtbHint` (`hook_plays`).
Every exercise is staged: `User BtbFocus` opens it on a quiet `zone` banner with its title and
its track and level under it (`intro`, never for a redo), and every `User BtbFight` stages it on
the solution as a boss with one hit per test that starts passing, named after the exercise
(`fight_name`) and walking on quietly, or as the region's boss on a path's final level. A submit
that fails brings the `died` banner with the first test that fell.
`<leader>kC` / `:BtbConcepts` draws the concepts from `btb status` as rooms (`coach.concepts`). `b`
on the HUD starts the lesson and its description reads what is left of the day (from `btb today`),
the lessons fought so far live in their own tab. The pass that
ends the day carries its summary in `BtbResult`, and the great banner closes it with a rank S to D.
`<leader>km` / `:BtbPath` draws every track as a chain of levels. The plugin itself gives the
solution a winbar (title, level, clock, hints, last test run, keys) and saving runs `btb test`,
which never counts an attempt; dropbar stays off those buffers. `<leader>kk` lesson, `<leader>kb`
library, the rest of `<leader>k` comes from the plugin.

## Campaign reference

Campaign tracks your part of a ticket across sessions. Open the project first. Each Git root or worktree gets one active quest and can keep several paused ones. The editor uses the working directory outside Git. Python 3.9+ with SQLite is required for Campaign. Set `vim.g.yggdrasil_python` to a Python executable if needed.

### Campaign: A normal day

| Shortcut | Action |
| --- | --- |
| Space pa | Start a quest, search history, open the review inbox or view progress. |
| Space pn | Continue the active ticket and choose an action for its current stage. |
| Space pc / Space pp | Prepare an editable commit or PR. Review it before submitting with Ctrl-S. |
| Space js | Open the full skill catalogue independently. |
| Space jh | Open the project HUD. Use `:YggHUD global` for [recent projects and active quests](#hud-landing-screen). |

Start with `:Quest DEV-42 implementation`. Choose **Analyze ticket**, check the prepared request in Claude or Codex and submit it there. After checking the result, use **Record analysis** to save the criteria you trust. Choose **Implement** to prepare ticket-implement. If HEAD changed, refresh the analysis and record it again. When changing branches use **Bind current branch** on the intended branch. A ticket that already has an implementation goes on with that one. The branch's ticket is the key right after its prefix.

**Record implementation** adds your confirmed changes to the shared summary. Use **Verify against plan** for ticket-verify and **Run tests** for Trial. A passing Trial records a historical run. Review the actual diff before submitting. A successful commit during implementation advances to PR preparation even when you skipped Trial. A successful create or update closes this responsibility as delivered. Neither proves CI passed, the PR merged or the change reached production.

A terminal result can suggest the next action. Only your confirmations and local operation outcomes advance the quest. Actions performed entirely outside this editor are not synchronized. Use **Block** to remember a dependency and **Resume** to recover the previous stage. **Pause** clears the active selection and keeps the quest open.

### Campaign: Shared work

- For `:Quest DEV-42 triage`, record the analysis and choose **Delegate**. Prepare a handoff if needed. Assign in Jira yourself. Choose **Record confirmed assignment** and enter Hakim. Your work closes locally and the evidence stays available.
- Search DEV-42 in `:Quest`. In the detail panel use `r` to start a review with the original summary. The existing review inbox supplies possible matches by ticket in the title. Verify the repository. You can also supply a PR number or URL. Use **Record review** after checking the outcome. A linked review after delegation earns Full circle.
- Use `f` for support, `p` to pin history and Enter to resume open work. Use `l` to activate an implementation in another local Git project. Confirm the destination before copying the summary. Each checkout keeps its own stage, branch and HEAD. Existing work retains its summary.
- For research only use `:Quest DEV-42 investigation` and **Finish investigation**. For separate work on a completed ticket give a new reference, for example `:Quest DEV-42 support rollout`. A role and reference identify a responsibility within a project and ticket.
- The list shows up to 60 matches per project. Detail shows the latest 30 events and up to eight linked responsibilities. Progress totals include every project and follow you across companions. Each rewarded step pays once per quest. Each 100 XP adds a level. Companion affinity remains separate.

### Campaign: Context and privacy

Ticket, reference, role, revision and the user-written summary can go to your chosen provider when preparing a quest skill or a matching implementation draft. Keep secrets out of those fields. Private notes, owner and terminal output stay out of this context. Skill prompts are editable before submission. Git drafts use the configured provider and existing Git context. The local database and backups contain plaintext, including your notes. Root paths are hashed. Moving a checkout changes its project key.

```lua
vim.g.yggdrasil_draft_style = {
  ["/path/to/project"] = { commit = "Short imperative subject", pr = "Include rollout risks" },
}
vim.g.yggdrasil_ask_vibe = true -- optional prompt, off by default
vim.g.yggdrasil_task_history = true -- optional, last 200 outcomes across projects
```

### Campaign: Storage

Open `:YggStorage` for the database, reusable space, snapshots, voice cache and eligible records. Press `p` for a fresh preview, `b` for a verified backup or `c` to confirm one cleanup batch. Manual cleanup takes a backup first. Voice cache pruning stays in `:Voice prune`.

Once a day during idle time, the worker removes up to 500 expired task records and 500 transient events. Notes and test attempts on unpinned quests become eligible 30 days after closure and at least 30 days after the event. Open and pinned quests retain all events. Summaries, handoffs, decisions and XP persist. SQLite reclaims pages incrementally each week. On the first maintenance run and every 30 days the worker checks the database and makes a verified snapshot. The latest three snapshots share one rotation.

The file is `stdpath("state")/yggdrasil/campaign.db`. Use `:echo stdpath('state')` to locate it. Keep an independent copy of a verified snapshot before moving machines. For recovery close every editor, move the existing database and any matching WAL and SHM files together to a safe folder, then copy a verified snapshot into place as `campaign.db` and reopen Neovim.

```lua
vim.g.yggdrasil_event_days = 30
vim.g.yggdrasil_task_days = 30
vim.g.yggdrasil_campaign_mb = 500
vim.g.yggdrasil_audio_mb = 1024
```

These size thresholds trigger warnings in Storage. They never force deletion of permanent history, recorded clips or live voice lines. Snapshot space is reported separately.

## Characters reference

Expression sheets are declared in `franchise/lore/elizabeth/companions.lua`.
Other configurations can register a companion with
`require("yggdrasil.voice.characters").register({ id = "claire", name = "Claire", faces = { "neutral", "happy" } })`.
The corresponding files are under `images/companions/claire/`. Use
`:Companion Claire happy` to preview an installed portrait. Unknown or missing
images still fall back to text during dialogue. Registration does not change lore,
voice scripts, memories or affinity.

Outfits declare their folder, unlock predicate and existing state filename.

### Characters: Story declarations

`yggdrasil.voice.story_registry` separates narrative lines from the director.
A trusted configuration can call `register({ name = "My Companion", writing =
{ third = "Try the small step first." }, scenes = {} })` with its own original
lines. The director ignores unregistered names; missing special lines fall
back to the normal voice system. Set `chapters = true` to opt into three-page
continuity and `margin_from` to name a particular story partner. A character
may declare a `handoff_suffix` to select a special handoff line when another
companion follows them. The original roles keep their current writing,
story links and memory keys. No approval or wardrobe data is migrated.

The editor's visual identity belongs to the region's `skin.presentation`, independently of
expression sheets. Elizabeth's eleven roles each declare chrome vocabulary,
mode and save timing, and banner details in `franchise/lore/elizabeth/presentation.lua`.
They combine with the existing palette, syntax signature, frame, glyphs and terminal effects.
See [Skin](#skin-reference) for the fields and a configuration example.

The same profiles now declare visible surfaces: tactical scan reports, central seals,
flower strokes, hexes, diagonal blades, wings and embers. They shape shared
panels, statusline separators, command popup placement and picker
composition. Preview the current character with `:YggUiPreview`.

Scarlet Witch is registered with her own story, approval arc and twelve expressions.
Names containing spaces are accepted by `:Companion`. See [Companions and RPG](guide.md#companions-and-rpg).

## Chrome reference

`lua/yggdrasil/chrome/`: the editor's chrome per franchise. The mode badge says the franchise's mode
names (`chrome.modes` in the lore) and fades into the next mode's color, line numbers fade with
their distance to the cursor (the statuscolumn wraps snacks' one), windows out of focus drop their
cursor line and dim every number to the faintest step (`number_group(relnum, focused)`), so the eye
finds the active window at once (trees, pickers and lists keep their cursor line, it is their
selection), terminals are named by their shell (`terminal_title`), with no toggleterm
extension so the bar stays the same everywhere, every statusline piece has a minimum editor width in
`STATUSLINE_MIN` so a narrow screen drops pieces instead of
lualine cutting the bar with `<`, side panels name themselves in the file's place (`panel_name`) instead
of a lualine extension replacing the bar, scratch screens like the HUD show no file name
(`names_itself`), bufferline tabs are sized to their names (`tab_size = 12`) and a new file
opens beside the current one, the neo-tree root shows the project's name instead of its path and the
tree drops the "(1 hidden item)" row, there is no colorcolumn: `yggdrasil/chrome/ruler.lua` tints only
the part of a line past `textwidth` (or 100) with `YggOverLength`, so inline blame and long
comments are never split, and wrapped prose without a textwidth goes without (`ruler_applies`),
closed folds carry their hidden line tally as a quiet italic note (`UfoFoldedEllipsis`) instead of
catppuccin's bright pill, notifications are titled with what they are about (the franchise's word
for their level in `chrome.notify` when they bring no title), and `<leader>uN` opens Yggdrasil's own notification history
(`yggdrasil/chrome/notify.lua` `show_history`, lines from `history_lines`) titled `chrome.history`
between the skin's ornaments with the same titles and the hour, since snacks keeps its history style
private, pickers take the layout the skin names (`picker`: `grace`, `inventory` or `default`) with
titles between the ornaments and the preview called `chrome.examine`, and the noice command line is
titled `chrome.cmdline` / `chrome.search` with the skin's `cmdline` glyphs, renamed in place on
every switch. Words live in the lore's `chrome`, shapes in the skin, `:checkhealth` checks both.

The gutter, the statusline, the tabs and the explorer say the same thing the same way. A level wears
`skin.icon(level)` in all four and a warning is always peach, an unsaved buffer wears
`skin.unsaved()`, and git's states wear `GIT` in chrome's actions. A tab keeps its name's color
whatever its diagnostics, the glyph beside it says it (`bufferline_highlights`, where every piece of a
tab shares one background). A statusline piece with its own highlight group carries its section's
background, `surface1` beside the branch and `surface0` in the middle. In the gutter each git state also has its
own shape (`GIT_SIGNS`): a bar for an addition, a dashed one for a change, a dotted one for an untracked line and a
double one once staged, so none depends on its color.

The statusline says where you are and what needs you, nothing else. Mode, branch, path, diagnostics and
position are always there. A CI run going or failed, open review threads, PRs waiting on your review, a focus
block and the [next step](#next-step)'s alert come and go with what they say, and music and the character's
approval are one glyph each that opens its panel. The ladder, Campaign and the song's name live in the HUD, the
changed lines in the gutter. A new piece has to pass that test before it gets a place. Each one sits by what
it talks about: CI and threads beside the branch, diagnostics and the alert beside the file, the rest on the
right.

`STATUSLINE_MIN` says from how many columns each piece shows: all of them from 110, CI from 100, the heart
from 90 (at any width while the character waits for an answer), the branch from 80 and music from 60. `chrome/bar.lua` measures every other piece on screen, the
diagnostics included, and `bar_room` shares what is left: the path keeps `PATH_MIN` and the branch gives its cells
up first. The path is fitted by `fit_path` within `path_budget` and the branch cut by
`short_branch`, so lualine never cuts with `<`. While a search is lit the bar says which match you are on (`3/12`,
`3/999+` past what it counts), counted again only when the cursor, the text or the search changes.

Mode labels, notifications and command line titles read `skin.chrome()`, so a character's
`skin.presentation.chrome` can override the franchise's words. Popups use the profile's title
alignment; the notification's own title still wins. Warning and error
colors keep their severity. Mode reveals, mode color fades and save glints use the profile's
motion timings on the shared clock. Noice refreshes its cached formats when a region settles,
including after a preview, so changing characters also changes the next command popup.

Character surfaces are drawn by `chrome/surface.lua`, with geometry, strokes, colors and
condition instruments in `chrome/actions/surface.lua`. Shared panels enter from the side or open from the center,
retaining opaque text. Closing, resizing or disabling motion cancels their old animation.
`chrome/condition.lua` observes edits, saves and diagnostics on the active source buffer;
it has no ambient timer, and on a calm buffer it shows its mark without a word. The character's condition piece is connected to lualine beside
Campaign. Native hovers and diagnostics share the new float colors and border.

Pickers use each profile's layout and preview proportions. Noice receives character geometry
both at setup and in its cached views on region changes and resize. `:YggUiPreview` uses the
same renderers, with fictional state samples and a sample notification.

A notification is only its message in the character's frame: an icon and a title that says what it
is about, and on the bottom edge a line that burns down until it leaves (`fuse`, still when motion
is). Give every `vim.notify` a `title` with its subject, never the project's name. The same notice
sent again while it is on screen counts up in its title (`×3`, `gather`) instead of stacking, unless
it brings its own `id`. Errors and warnings leave their stack out and stop at eight lines (`brief`),
the last one saying how many more there are and the key that opens the history, where the message is
whole. A small window (`SMALL`, under 100 columns or 28 lines) shows one notice at a time, at most
`SMALL_LINES` tall and at the edge away from the cursor line, and a feat's toast waits until the notices
left. The rules live in `chrome/actions/notices.lua`, and `chrome/notify.lua` takes `vim.notify`
right after snacks does.

## CI reference

`lua/yggdrasil/ci/`: the branch's CI run from `gh run list` in the statusline (`ci` in the lore), polled
faster while it runs and never while unfocused, rechecked after `<leader>gk`. A run that finishes in
front of you fires `felled` or `died`. `:CI` / `<leader>gi`, `vim.g.yggdrasil_ci = false`. `:CI` on
a failed run opens the failing step's log (`gh run view --log-failed`, trimmed by `failed_excerpt`)
in a float, `o` opens the browser. The branch is read from `.git/HEAD`, never with a sync git call.
The run is the one of the last pushed commit (`origin/<branch>`), so a local commit does not hide it,
and a `gh` that fails keeps the last answer.

## CInema reference

`lua/yggdrasil/cinema/`: moments shot like a game's cutscenes, on yggdrasil/motion's clock, so they all skip
while motion is stilled. `vim.g.yggdrasil_cinema = false` turns the moments off. Pure logic lives in
`cinema/actions`, each effect in its own file:

- **Letterbox** (`letterbox.lua`): the banners in `LETTERBOX_KINDS` (felled, great) play inside two
  bars on `crust` that slide in from the top and the bottom (`letterbox_rows`, `LETTERBOX_SHARE` of
  the screen each), hold and slide out with the banner. The bars sit at zindex 240, under the
  banner's 250
- **Damage numbers** (`damage.lua`): `yggdrasil/bestiary` calls `damage(buf, kills, name_of)` when an edit
  fells diagnostics. The strongest foes (`strongest`, at most `DAMAGE_MAX`) pop their damage (`damage`,
  100 to 999 and the same for the same foe) and their name from the lore's `bestiary.enemies` right
  after the end of the cursor line, float up `DAMAGE_RISE` rows and fade, a `DAMAGE_STAGGER` apart
- **Transition** (`transition.lua`): `BufLeave` remembers the page a window shows (its visible lines,
  left column and text area), and when the same window shows another buffer (`transitions`) that page
  stays on top in a float with treesitter colors and burns away left to right: a slanted front
  (`burnt`, `BURN_SLANT`) with a ragged edge per row (`ragged_edges`) and glowing `BURN` glyphs in
  red, peach and yellow. Burnt cells turn fully see through (`YggBurnt`, `blend = 100`), so the new
  buffer shows underneath. The gutter is never covered
- **Commit and PR scenes** (`sendoff.lua`): a commit made from `<leader>pc` lands a blow on its branch's
  boss (`strike`, below), or, without a fight or a move for the world, crosses the screen in its
  world's light (`crossing`, the same light that takes you into a project, about 2 seconds), with the
  world's `felled` words and the commit's subject under them. A new PR from `<leader>pp` lands the
  world's finishing move on the branch's boss (`battle.lua`, below), or plays the week's world over
  the whole screen where the world has none (`premiere`, `premiere.lua`, 5.6 seconds), with its title,
  number and branches on the water. An updated PR crosses like a commit. The draft closes behind the cover,
  any key skips the scene, and the character, the branch's boss and the browser wait for its end.
  The scene takes the place of the banner and pays the same runes. It only plays while the draft is in
  front and the terminal has the focus (`may_play`), so a slow hook or push never covers the code you
  went back to: the banner says it then, and also with `yggdrasil_cinema` or `yggdrasil_banners` off or
  motion stilled. A PR crosses instead on a window under 80 columns or 24 lines. `:Cutscene commit [boss]`
  and `:Cutscene pr [boss]` preview them, with nothing sent and no runes paid: each commit previewed
  leaves its crack and the PR ends that fight
- **Aelith's week in Ghostty.** Try `:Cutscene commit Radahn` followed by `:Cutscene pr Radahn`.
  In a local Ghostty window the five bosses use animated PNG layers. Allow 1100 × 1120 pixels
  for Margit, Godrick, Radahn and Godfrey, or 1430 × 1500 for Rennala. The PR adds 3.84 seconds
  for the entrance and second phase. The last pose breaks along the branch's existing cracks.
  Each sheet keeps the native pixels with a 256-color palette. The matching `kick.idx` contains
  256 RGBA entries followed by a byte per pixel in row order, including Rennala's open eyes.
  When changing a pose, check the seven contact points in `actions/contact.lua` against every
  frame and update the frozen pose too. The same points guide the flashes and the glass.
  The layers travel through `nvim_ui_send`, in line with the editor's own drawing. A direct write to
  the terminal races it and scatters the pieces.
  Smaller windows, tmux and SSH use terminal cells. Set `vim.g.yggdrasil_boss_png = false` to
  choose cells everywhere. Aelith's line with the PR number plays only after publishing a new PR
  with the boss and dialogue enabled. The browser waits for the dialogue or up to 12 seconds.
  In Limgrave, try `:Cutscene pr Rennala`. Aelith and the boss face off during the pause.
  Their portraits separate as the kick lands and the glass breaks.
- **Shadowheart's week in Ghostty.** In Shadowfell, run `:Cutscene commit Ketheric Thorm`
  three times to see Ignis, Sacred Flame and Guiding Bolt. The next commit starts the cycle again.
  Try `:Cutscene pr Ketheric Thorm` for the volley. The two faces meet above the boss,
  then pull apart as the last spear falls through the circle of light. The five bosses use the
  same 1100 × 1120 pixel minimum. The silver wave reuses the last frame of the pose sheet,
  with the sprite's alpha marking where ash rises. There is no separate frozen image to update.
- **Magik in Limbo.** Try `:Cutscene commit Mephisto` and `:Cutscene pr Mephisto` in Limbo.
  In Ghostty, the two faces slide in on either side of the boss, meet in a shower of
  sparks and pull apart with the Soulsword. If either face is missing the fight continues.
  The six strikes mix Soulsword, Stepping Discs, Umbral Incursion and Eldritch Whirl. The last
  stroke divides the frozen pose through the same point as the page, then both halves slide
  apart over the fire. The five bosses use the same 1100 × 1120 minimum as Shadowfell.
- **A commit's blow** (`battle.lua`, `actions/strike.lua`, about 2 seconds): the boss shows behind the page
  with every crack the branch's commits left, the lines the commit adds fly into the fist, the ones it
  removes fall as ash, and one blow lands with the subject under it. `read_diff` picks the lines and how
  hard it hits: a `jab` up to 20 changed lines, a `hook` up to 150, `heavy` past them (`POWERS` in
  `actions/battle.lua`). The branch's name seeds the glass, so a crack is always in its place
- **Finishing moves** (`battle.lua`, `actions/finisher.lua`, 4.7 seconds): what is on screen becomes a
  pane of glass, the boss rises behind it with its health bar, every blow cracks it, and the last one
  breaks it with the boss inside and leaves the PR's name in the light. The world's `finisher` mechanic
  names the move, shared with its commits and one file each in `actions/moves/`: `fists` (Limgrave, the
  screen breaks like glass), `moonlight` (Shadowfell, everything goes dark, a spear of moonlight falls and
  the screen turns to silver ash) and `soulsword` (Limbo, one cut from corner to corner, the two halves
  slide apart over the fire). A new move fills in `BattleMove` and joins the `finisher` values in
  `franchise/actions/validate.lua`. The lore's `figures` draw the bosses in braille from
  a few paths each (`actions/figure.lua`, a file per world in `figures/`), every boss of the three ladders
  among them and a shadow standing in for any other. A part with `mirror` is drawn on both sides and one
  with `sway` moves. A spec keeps every body where the blows land. The boss is
  the one that called the branch out, or today's without a fight. `actions/glass.lua` cuts the shards
  and throws them. A terminal that changes size ends the scene
- **Lantern** (`lantern.lua`): `:Lantern` or `<leader>ul` leaves `LANTERN_LIT` lines either side of
  the cursor in full light and darkens the rest of the visible lines in steps (`lantern_level`,
  `LANTERN_KEEP`), above every syntax color. Off until lit, and it does not follow motion's switch

## Claude Panel reference

`lua/yggdrasil/claude_panel/`: the claudecode side panel (`DEFAULT_SHARE` of the editor). `<leader>acF` /
`:ClaudeFullscreen` lets it take the whole editor (the rest folds to its border, `winwidth` drops to
1) and hides the HUD portrait, again to put the layout back with `yggdrasil/resize`. While fullscreen,
focus that lands on a collapsed window (a float closing, a picker looking for its main window) goes
back to Claude so it never gets squeezed, and a new split ends fullscreen and resets the layout
(`on_focus` in its actions). Going fullscreen travels there through the franchise's fog, door or portal (`yggdrasil.fog.roll`), named
like the panel, unless `vim.g.yggdrasil_summon = false`. `fullscreen()` does the same for the open
panel without toggling, which is how the summoning menu's agent layout opens it (see
[summon](#summon-reference)). Hiding the panel while fullscreen gives the folded windows their room back.
Leaving the tab gives the other one its window sizes, and coming back finds Claude fullscreen again.

`tab.lua` gives a Claude a tab of its own per ticket. It counts as open only once its job started, so
a folder that is gone opens nothing, and a quiet one that breaks shows its error in a tab beside yours.

## Claude UI reference

`lua/yggdrasil/claude_ui/` and `claude/`: Claude Code in the franchise. nvim rewrites
`~/.claude/themes/yggdrasil.json` from the palette on `YggdrasilRegionSettled` and
`YggdrasilFranchise`. `claude/*.lua` are tiny `nvim -l` entry points (they add the repo's `lua/` to
the path, since `-l` skips the user config) for the statusline, the sound hook, the banner words and
the installer, each calling `yggdrasil.claude_ui.<name>.run`. `claude/install.lua` merges them into
`~/.claude/settings.json`, replacing only its own hooks and keeping the first backup. Bar labels and
spinner verbs live in each lore's `claude` table (`:checkhealth` requires it), and a region may add
its own `claude` (`bars` instead of the lore's, `verbs` after the lore's), so the spinner and the
bars speak of the character in use: every Elizabeth role has one. nvim rewrites only `spinnerVerbs`
in settings.json on the same events as the theme (`write_verbs`, once install.lua has wired it),
taking back every verb any lore or region brings (`known_verbs`) and keeping the rest.
`UserPromptSubmit` stamps when a turn began, so `Stop` plays `grace` only for turns of 20 s or more,
permission sounds ring once per 30 s, and nothing plays during an expedition. Its `Status` event carries the session id, so yggdrasil/summon adds up what
every session cost today. The Claude statusline
shows the model, the franchise's ornament with the region's character, the branch (outside nvim
only, from `.git/HEAD`), the bars, the cost and the duration.
Every hook first hands its event to `yggdrasil/claude_ui/bridge`, which sends it to the editor Claude
runs in (see [summon](#summon-reference)), and only `SOUND_HOOKS` go on to the sound. Outside the editor (no
`$NVIM`) the week's character still takes Claude's work: the hook reads the moment with
`moments.outside` (a long turn, a failed one, a call to answer, a suite, a commit, a push, a PR),
counts it toward her arc (`approval.tally`, the scene it reaches plays the next time nvim checks), and
plays a take of hers that already has audio (`studio.cached_line`) in place of the franchise's
sound, keeping the same calm (`spoke` in `yggdrasil_claude` in state), the permission burst rule
and expeditions. A moment with no voiced take yet falls back to the sound. The hook reads the saved Sound
and Voice switches and the mix (`mixer.saved_gain`), and never speaks over an editor that is speaking.
Every selected character supplies the same voice to interactive Claude and Codex sessions through
`yggdrasil/agent_persona.lua`. The instructions use the current region, its identity notes and the
persona or brief of the current affinity stage. Claude receives an appended prompt file (one per
editor in `yggdrasil_persona` in state, written again when it is missing) and Codex
receives `developer_instructions`. The output style in `~/.claude/output-styles/yggdrasil.md` uses
the same instructions. Character voice stays in short conversational asides, with plain technical
content and no character voice in code, commits, PRs, docs, Jira or tool output. Region, franchise
and affinity changes refresh future sessions; existing conversations keep their starting persona.
The installer
names it in `outputStyle` unless another style is already chosen, and the headless runs that draft
commits, PRs and reviews pass `--settings` with the default style (`PLAIN_SETTINGS`) so they never
wear her voice. Those runs (`yggdrasil/claude`) also start without `$NVIM` and with
`YGGDRASIL_CLAUDE_HEADLESS=1`, so their hooks neither ring nor count as one of your turns. The entry points put
the repo on the runtimepath too, since `nvim -l` only finds the lores there.

## Combat reference

`lua/yggdrasil/combat/`: the small flourishes that answer what you just did, drawn from the lore's
`skin.combat` and run on yggdrasil/motion's clock (all of them skip while motion is stilled,
`vim.g.yggdrasil_combat = false` turns them off):

- **Lock on**: `yggdrasil/dive` arms it before F12 (definition, declaration, type definition,
  implementation, the mouse's definition) and the first move into a normal buffer within `ARM_MS`
  locks on to the symbol there (`word_at`, like `<cword>`). `lockon` picks the look: `reticle` (four
  one cell floats with the lore's `reticle` corners closing in, `reticle_box` and `corner_cells`) or
  `laser` (a red dot sweeping in from the window's edge, `laser_col`, and the symbol glowing red)
- **Parry**: `yggdrasil/bestiary` calls `parry(buf)` when an edit clears a diagnostic, the cursor line
  flashes with the lore's `parry` glyph
- **Rewind**: an undo or redo (`travelled` reads the undo tree before and after) of `BIG_UNDO` lines
  or more lights them bottom up (`rewound_to`) and leaves the `rewind` glyph on top for a moment
- **Pulse**: the search match the cursor lands on (`searchcount`, only while matches are lit and the
  line has one) glows and fades back to `CurSearch` as the theme set it
- **Coin**: `<leader>ghs` in normal mode sends the lore's currency flying from the cursor to the rune
  counter (`coin_at`, an arc)
- **Pickup**: a push slides a toast in at the bottom left in the lore's `pickup.obtained` line

Closed folds wear one of the lore's `seal` glyphs (`seal_for` picks the same one for the same line,
so a skin can cycle several), and an unsaved
buffer wears its world's `modified` mark, the lore's `relic` when it has none (`skin.unsaved()`). `:checkhealth yggdrasil` asks every lore for its `skin.combat`.

## Format reference

Files are formatted when they are saved, in the project's own style: `lua/yggdrasil/format/` passes two
spaces to stylua and shfmt only where no config of the project's own is found. prettier runs on save only
in projects that configure it, and `<leader>cf` formats any other with `.prettierrc.json` from this repo.
`vim.g.yggdrasil_format = false`, or its row in `:Yggdrasil`, stops formatting on save.

## Completion reference

Completion: blink for the LSP, paths and snippets, Copilot as inline ghost text (`<Tab>` accepts it
first, `accept_copilot` in `plugins/completion.lua`) plus next edit suggestions through copilot-lsp
(`<Tab>` in normal mode). blink's own ghost text stays off so the two never overlap. Nothing in the
menu starts chosen, so Enter is a new line until `<Tab>` or `<C-n>` chooses something.
`lua/yggdrasil/copilot/` asks the server once whether someone is signed in and, if not, leaves one INFO
hint naming `:Copilot auth` (one sign in covers ghost text and NES). Inside a back-to-basics
exercise (`vim.b.btb_exercise`) `M.mute` empties every ghost text and next edit suggestion, and
blink takes the LSP alone and offers only function and method names, inserted bare (`function_names`
in `yggdrasil/btb/actions`). Signature help stays hidden there too: `plugins/completion.lua` wraps
blink's `signature.trigger.show` (blink reads `signature.enabled` only at setup) and dive's `<C-k>`
does nothing in an exercise. `plugins/btb.lua` passes `completion = true` so the plugin leaves blink
on and Yggdrasil decides what an exercise completes.

## Deed reference

`lua/yggdrasil/deed/`: a new PR is celebrated for what it solved, not for its branch's name. The
`<leader>pp` draft asks Claude for two more lines between the title and the body (`prompt` and
`parse_draft` in `yggdrasil/pr/actions`):

- `KIND`: fix, feature, release or polish (refactors, tests, docs and chores)
- `DEED`: what the work solves or delivers, a short lowercase phrase said out loud

`kind` in its actions trusts the draft's KIND when it is one of `KINDS`, else the branch prefix
(`BRANCH_KINDS`: bugfix and hotfix are fixes, release is a release, refactor, chore, docs and test
are polish), else a feature. The draft's `git diff --shortstat` sets the size (`SIZES`: small,
medium from 50 lines changed, large from 300, epic from 1000).

When the PR is created, `celebrate` has the character say `shipped_<kind>` (`moment`) with
`{deed}` filled in, when the draft named a deed and the character has words for it
(`voice.can_say`). Otherwise the PR speaks as before: `boss_felled` when it fells the branch's
boss, `pr_opened` otherwise, and the branch fight still takes its last hit either way. A release or
a large or epic change earns the great banner, the rest the felled one (`banner`). Updating an open
PR celebrates nothing and keeps the great banner. When the PR's scene plays
([CInema](#cinema-reference)) it takes the banner's place and the runes stay the same.

The celebrations are optional moments (`CELEBRATIONS` in yggdrasil/voice), urgent, written and
voiced like the others, with the `{deed}` hole in the studio. A role that has one keeps two takes
at least and names `{deed}` in one, a spec checks it. They also count toward the week's approval
(`shipped_*` in `DELTAS` of [approval](#approval-reference)).

## Desk reference

`lua/yggdrasil/desk/`: the manager desk. `:Desk` / `<leader>jd` / `d` on the HUD opens the Desk app
(`app_name` in the config, installed by the Claude desktop app under `~/Applications/Claude Apps/`)
and falls back to the artifact in the browser when the app is missing. Its link and settings live
in a private config (`~/.claude/skills/desk/config.json`, or `vim.g.yggdrasil_desk_config`), so
nothing company specific lands in this repo.

Nothing runs on a timer. Work starts when the state folder's `wake` file changes (`state_dir` in
the config, nvim's `yggdrasil_desk/` by default): opening the desk writes it, and
so does every Sync and action on the page when it runs in the Claude app, through the local MCP
server `desk-sync/scripts/mcp.mjs` the page reaches as `host:desk`. A launchd agent runs
`desk-sync/scripts/work.sh` when `wake` or `work.json` changes, and it starts a `/desk-sync work`
session when `wake` changed since the last session started and none is running. A click that lands
while a session runs starts the next one when that session writes `work.json`. Nothing gets
analyzed unless Cristopher sends it from the page. The desk's session never rings: the sound hook
skips the session id in `work.lock` (`yggdrasil.desk.session_ids`).

`:Desk sync` runs the same session in a [Claude tab](#queue-reference) of its own
(`work.sh --attended`), where you approve each write to the desk's database, since Claude Code denies
those writes to a session nobody watches. The skill joins them in as few calls as it can. When
`work.json` lands with nothing failed the tab closes itself and you are back where you were, and when
something failed it stays open with the reason. The first nvim of the day starts it by itself
(`desk/sync.lua`), off the screen: it reads everything and only when it needs your yes a notification
and the first row of the [queue](#queue-reference) say so, and Enter there or `:Desk sync` opens it. An
nvim closed before the end leaves it for the next one, an nvim left open overnight starts it when you
come back, and `vim.g.yggdrasil_desk_daily = false` turns the daily one off. While it runs no background session starts.

Implement and review requests land as files in `inbox/`, written by the bridge on a click or by the
work session for requests queued from the browser. nvim watches the folder with
`vim.uv.new_fs_event` (each nvim claims a file with a rename so only one opens it, the one in front first
and any other after `FALLBACK_MS`). Implement
opens the ticket's own [Claude tab](#queue-reference) with `/ticket-implement KEY` (`:DeskImplement KEY [repo]`). Review finds the
ticket's open PR with `gh search prs` in `github_org`, and when no PR mentions the key it scans the
clones for a branch named after it and asks `gh pr list --head` in that repo, then runs
`yggdrasil/review` from the clone, never for a longer key that starts the same (`:DeskReview KEY`). What nvim did (the tab it opened, no PR found, a
clone missing, or waiting because you were typing in any mode but normal) goes to `outbox/<queue_id>.json`, where the
bridge waits for it and hands it to the page.

`scripts/install.sh` installs the agent (`--uninstall` removes it), `:Desk status` reads the work
session and the inbox from their files, and `vim.g.yggdrasil_desk = false` turns the module off.

## Desktop reference

`lua/yggdrasil/desktop/`: calls you back when Claude's work needs your eyes while you look at
another app. Claude Code's hook (`yggdrasil/claude_ui/hook`) reads each event for its moment
(`moments.outside`) and hands it to `desktop.moment`, inside nvim or in a loose terminal alike, so
one place handles the desktop delivery.

Only the moments in `WORTH` call you back: a long turn that ended (`claude_wrapped`, the same 20 s
rule as the sound), a failed one, a permission waiting, tests that passed or failed, and a PR
opened. Before posting it probes macOS asynchronously for the app in front (`lsappinfo`, with bounded timeouts, only when a
moment is worth it) and stays quiet while a terminal is (`TERMINALS`), during an expedition and with
the switch off.
The short lived hook process waits for its bounded probe before exiting. The editor's
terminal callback stays asynchronous and does not wait on macOS.

A PR Claude opened skips the note: the hook reads its address from Claude Code's `gitOperation`
(`yggdrasil/claude_ui/actions/bridge`) and opens it in the browser (`page_for`), even with a
terminal in front, since you will want to read it anyway. Only an `https` address opens, the switch
and an expedition still keep it quiet, and a PR whose address never came gets the note as before.

When Claude Code's hooks do not run (an organization's `allowManagedHooksOnly` keeps every user
hook out), Claude inside nvim's terminal still asks the terminal for a notification (OSC 777, about
a minute after a turn ends or when a permission waits). `yggdrasil/desktop/terminal.lua` catches it
on `TermRequest` and hands it to `desktop.moment` (`terminal_note`, `claude_moment` in its actions),
so it gets the same character, portrait and rules. She says it out loud too, with a take that
already has audio (`cached_line`, never a fresh one), through `sound.speak` with `force` since nvim
is out of focus by then, keeping the hook's calm between words (`moments.speaks`), and the note
shows the words she said. Only notes titled `Claude Code` count, and a matching completion or permission hook in the same project suppresses the terminal fallback
for 90 seconds. Progress hooks and hooks from other projects do not silence it. Repeated terminal
requests are coalesced while a focus probe runs and throttled after posting. The notification
uses the terminal launch directory even after the editor changes projects. Hook deduplication
is scoped to project and outcome, so simultaneous sessions in one repository can still coalesce
during that short window. An unavailable focus probe stays quiet rather than guessing.

The note goes out through `terminal-notifier` (Homebrew, macOS only):

- title: the region's character
- subtitle: what happened and the repo (`subtitle`), like `Claude finished · yggdrasil`
- message: the line she just said out loud through the hook, so the words match her voice, else
  her written line for the moment (`voice.line`), else what happened
- image: the region's portrait of the day (`hud/photos.portrait_file`)
- a click brings back the terminal Claude runs in (`APPS` by `$TERM_PROGRAM`, Ghostty otherwise)
- one group per session (`group`), so a new note replaces the last one

The note itself is silent, the hook already plays her voice or the franchise's sound.
`vim.g.yggdrasil_desktop = false`, or the switch in `:Yggdrasil`, turns it off. macOS asks once to
allow terminal-notifier's notifications, and while they stay off in System Settings nothing shows.
`:checkhealth yggdrasil` asks `terminal-notifier -diagnose` without posting and warns when macOS
turned them off or hides their alerts (`diagnosis`, `verdict` in its actions).

## Engine reference

`lua/yggdrasil/init.lua`: `require("yggdrasil").setup(opts)` sets up every core module in the order
they need each other (`ORDER` in `lua/yggdrasil/modules.lua`). This config calls it from `init.lua`
with `vim.g.yggdrasil_modules`, so `options_local.lua` can turn whole modules off:

```lua
vim.g.yggdrasil_modules = { skip = { "music", "desk" } }
```

`only` keeps just the modules named, `skip` leaves some out, and `franchise`, `skin` and `motion`
always run because every other module reads them (`REQUIRED`). An unknown name is reported, and a
module that fails to set up is reported with its traceback while the rest still run.

### Engine: In another config

The repo works as a plugin: nothing runs on its own (there is no `plugin/` folder and its `init.lua`
is only read when it is the config). Its one hard dependency is snacks.nvim, the pickers, images and
notifications of 16 modules go through `Snacks`. With lazy.nvim:

```lua
{
  "thecristopher/yggdrasil",
  name = "yggdrasil",
  lazy = false,
  priority = 900,
  dependencies = { "folke/snacks.nvim" },
  config = function()
    require("yggdrasil").setup({ only = { "banner", "boss", "bestiary", "results", "chronicle", "feats", "wrapped", "season" } })
  end,
}
```

Sounds, portraits, lore and the spell list are found from `require("yggdrasil.utils").root()`, the folder
the engine lives in, so they work the same from the config or from lazy's plugin folder. The look of
the other plugins (lualine, bufferline, neo-tree, blink) lives in this config's `lua/plugins/`, so a
borrowed engine brings the worlds, the games and the screens, and its statusline pieces only show
where the other config adds them to its own lualine.

One thing to know before borrowing it: `leader` binds the leader keys in
`lua/yggdrasil/leader/actions/init.lua`, so leave it out with `skip` to keep your own. Every module
lives under `yggdrasil.*`, so it never collides with another config's `lua/core/`.

`tests/yggdrasil/yggdrasil_modules_spec.lua` checks every module in `ORDER` has a `setup` and every engine
module with one is either in `ORDER` or set up on purpose elsewhere (init.lua or a plugin spec).

### Engine: Public API

Use `require("yggdrasil.api")` from another configuration. Version 1 exposes the setup
report through `modules()`, the documented engine payloads through `events()` and
`subscribe(name, callback)`, which returns a function to remove the subscription.

```lua
local api = require("yggdrasil.api")
local unsubscribe = api.subscribe("TrialPassed", function(data)
  vim.notify("Tests passed in " .. data.root)
end)
-- Call unsubscribe() when the consumer closes.
```

Payloads are copied for each subscriber. Unknown events and invalid payloads are not
published through the engine. The other existing `User Yggdrasil*` autocmds remain
available but are not part of this versioned API.

The registry records hard setup dependencies separately from the order. Selecting a
module brings in its declared dependencies unless explicitly skipped. A module whose
dependency failed or was skipped reports a setup failure, without stopping unrelated
modules. Calling setup again can start previously unselected modules, but does not
restart an existing module or retry a partially initialized one; restart Neovim to
retry.

The additive lifecycle API (still version 1) supports only modules explicitly listed
in `modules.MANAGED`, currently the keymap inspector and agent activity. Call
`api.stop("agents")` to close its panels, remove its command and subscriptions and
discard its session observations. `api.start("agents")` registers them again.
Both return a boolean and, on failure, a reason. Required or legacy modules cannot
be stopped; their resources are not yet guaranteed to support live teardown.
A module with an initialized dependent cannot be stopped. If cleanup raises an
error, the engine keeps its prior status and a restart is recommended.

## Floats reference

Floats and menus are opaque (`winblend` and `pumblend` 0, which-key and the toggleterm float too):
any blend ghosted the code behind through their text. Only the effects that blend on purpose (fog,
banners, the boss, rest, phantom, satellite's bar) set their own. Every float wears the same frame
(`NormalFloat` and `FloatBorder` on `mantle`), the blink completion menu included, so it and its
documentation read as one piece, and in the command line it shows only the label
(`completion_columns`), since blink calls every command and path there a Property. `[d` / `]d` jump
without a float, tiny-inline-diagnostic already writes the message beside the line, and the float
`<leader>xd` opens names the source only when there are several (`source = "if_many"`).

Shared read only panels fit their decorated title and footer in terminal cells both
when opened and when the editor resizes. Body rows keep their original text and
remain scrollable.

A character with `skin.presentation.surface` tints the opaque floating surface from its palette
and gives it an accent edge. Its native border follows the profile. Shared read only panels
also follow the profile's entrance geometry, without changing body rows or keyboard actions.
Their destination is reset on resize, and closing or disabling motion stops pending frames.

A panel without a `width` takes the one its lines ask for (`panel.width`), so a short report never
opens in an empty box.

## Franchise reference

Set `vim.g.yggdrasil_franchises` to a nonempty list to limit the worlds playable
on this machine. The selector, weekly rotation, saved choices, season overrides
and pinned fallback respect it. Opt in franchises still require their opt in.
Disabled lore remains available to health checks and asset inspection.

To keep a machine on some franchises only, list them in `lua/yggdrasil/options_local.lua`
and restart Neovim:

```lua
vim.g.yggdrasil_franchises = { "elizabeth" }
```

Leaving the allowlist unset preserves normal discovery. Empty lists, unknown
names or a policy with no opted in playable world report a configuration error
instead of silently selecting a disabled franchise.

Franchise: `lua/yggdrasil/franchise/` picks the world the whole config speaks, rotating one per week
among every lore folder that plays here (Elizabeth is the one that ships), so there is time to live in each world and polish it.
The week starts on Monday (`week_of` and `of_the_week` in its actions, `M.week()` gives the key the
franchise and the region are saved under). `:Franchise` or `<leader>jf` switches until the week ends,
`vim.g.yggdrasil_franchise` pins one. `vim.g.yggdrasil_rotation` (a list of `franchise/region`, like
`{ "elizabeth/shadowfell", "elizabeth/limgrave" }`) hands each week to the next turn of the list
(`rotation_of_the_week`), franchise and region together, so a few characters take turns for good. A
pick with `:Franchise` or `:Region` still wins for its week. A lore with `opt_in = true` only plays where
`vim.g.yggdrasil_opt_in` names it, set in `lua/yggdrasil/options_local.lua`, a git ignored file
`yggdrasil/options` loads and the `claude/*.lua` entry points read too. `names()` in
`yggdrasil/franchise/actions` is what this machine plays, `all_names()` every folder, for checkhealth and
the specs. Each franchise is a lore folder in `lua/yggdrasil/franchise/lore/<name>/`, discovered on its
own (no list to register it in): `regions.lua` with the palettes, `skin.lua` with how components
look, `lines.lua` with what the helpers and the HUD say, and `init.lua` with bosses, weather,
banners, hub messages, message templates, landmarks, places, item categories and words. Modules read
`require("yggdrasil.franchise").current()` instead of keeping their own copies, so never hard code
franchise text in a module. `mechanics` in each lore picks the version a module plays (`travel` fog,
door or portal, `boss` duel or stalker, `rest` embers,
typewriter or world_tree, `ranking`, and for Claude's panel `summon` sign or radio, `context` estus or
typewriter, `aura` breath or ecg), a world may lay its own over them, read it with `require("yggdrasil.franchise").mechanic(name)`.
`ladders` gives a region a week of bosses that rise in difficulty ([ladder](#ladder-reference)). `currency`, `merchant` and `banner_styles` (per kind overrides like the dripping death) live there
too. What the HUD, the commit and PR helpers, `:Review` and `:Trial` say lives in each lore's
`lines.lua`: every key and its plain line is in `lua/yggdrasil/franchise/lines.lua`, a line may be a list
(one is picked each time) and may use `{character}` (the region's character), `{traveler}`,
`{world}` and its own holes. Read them with `require("yggdrasil.franchise").line(key, vars)`, or
`lines("hud", vars)` for every HUD word at once (views get them as `model.words` and read them
through `parts.word`, falling back to the plain line), and never write a user facing word in those
modules. Errors that explain a technical failure stay plain. `:checkhealth` asks every lore for
every line. `:Franchise new <name>` copies `lua/yggdrasil/franchise/template/` into a new lore folder,
and `:checkhealth yggdrasil` runs `yggdrasil/franchise/actions/validate.lua` over every franchise
(missing words, bosses, weather, portraits, palette contrast, and a mechanic, view, picker or title
style nobody built). Switching fires `User YggdrasilFranchise`, everything that dresses up per
franchise listens to it.

### Franchise: The worlds

Three worlds are open. They take turns, one a week:

| Turn | World | Region | With | Crossing |
|---|---|---|---|---|
| 1 | Elden Ring | Limgrave (`limgrave`) | Aelith | Fog |
| 2 | Baldur's Gate 3 | Shadowfell (`shadowfell`) | Shadowheart | An eclipse |
| 3 | X-Men | Limbo (`limbo`) | Magik | A stepping disc |

`universes.lua` in Elizabeth's lore holds them with their `order`, the place each one hangs on the World
Tree. The rest are written and `sealed`: Fatal Fury, Darkstalkers, Dispatch, Marvel, Resident Evil and
the empty `uncharted`. A region can be sealed on its own too, like the Haligtree and the Danger Room,
which share a world with an open one.

Whatever is sealed stays out of the route, `:Region`, the HUD, the bestiary and the landing page. Its
files stay, and `vim.g.yggdrasil_region` can still pin one to work on it. Drop the `sealed` line and it
takes its turn again.

`yggdrasil/franchise/universe.lua` reads them: `route(lore)` lists the open worlds with an `order`,
`open_regions(lore)` what can be visited, `of_the_week(lore, week)` names the region of a week (a world
with two open regions alternates them, one per lap of the route, counted from `START`), `stop(lore, region)`
says where a region stands on the route and on the tree, and `enemies(universes)` gathers the foes of
the open worlds. A lore whose universes have no `order` keeps the random turn of the week.
`vim.g.yggdrasil_region` and `vim.g.yggdrasil_rotation` still win over the route.

A world may carry `mechanics` that lay over the lore's own, `franchise.mechanic(name)` reads them
first. Resident Evil brings the door, the stalker, the radio and the typewriter.

## Git reference

Quick keys under `<leader>g` include `N` for a new branch, `j` pull, `k` push, `m` merge
the base, `M` switch to the base and pull, `z`/`Z` stash/pop and `u` undo commit.
`QUICK_KEYS` supplies the keymaps and the toggleterm hint. The buffer picks the repo.
A sync keeps that directory through the fetch and checks the branch before merging. Pull, merge,
stash, pop and switch read the open buffers again, also when they fail halfway.

Untracked secrets (`.env`, `*.env`, `credentials.json`, SSH keys, `.npmrc`), logs and repos cloned
inside this one stay out of `<leader>ga` and the drafts, which name them. Tracked files always count.

A commit a hook rejects keeps its draft open. When the files changed since the draft, `^S` updates its
diff and commits nothing, and the next `^S` commits what you could see. A draft of every related change
also takes the files you had to touch for the fix.

### Git: Providers

`:YggProvider` opens a picker for commit drafts, PR drafts and reviews.
Use `:YggProvider commit codex`, `:YggProvider pr ask` or `:YggProvider review claude`
to change one operation for this session. Claude is the default. Set a startup
preference with `vim.g.yggdrasil_git_provider = { commit = "codex", pr = "ask", review = "claude" }`.
A single string applies to all three. Rewrites keep the original provider.

The selected CLI receives the prompt, including relevant Git content. Codex uses
`exec` with a read-only sandbox and an ephemeral session. The CLI must support
`--ignore-user-config` and `--output-last-message`. Only its final message becomes
the draft. A failed request never switches providers automatically.

### Git: Drafts

`<leader>pc` offers staged hunks only, all related files, or a manual file picker
(Tab marks files, Enter previews). The latter two add whole files to existing staging
in a private index. Selecting an already partially staged file adds all its edits.
Use staged hunks only to preserve a partial selection. Cancelling the prompt or
closing the draft before submission leaves staging alone. The draft names the files the repo did not
have as comments. `^F` chooses its files again, and it stays open until the new one is written, which
keeps the old text in `^H`. A commit that cannot start says why: a rebase, a detached HEAD or the files in conflict. Ctrl-S rechecks the branch, HEAD and staged tree before applying
the preview. A failed hook leaves changes staged so you can fix and retry.

`<leader>pp` picks local source and destination branches and previews their diff. It
checks the source branch again on submit and asks before pushing it to
its matching name on origin. A base that moved meanwhile changes nothing. Big diffs reach the provider
with a fair share of every file. Fetch before drafting if remote branches have moved.

| Draft key | Action |
| --- | --- |
| `:w`, `:wall` | Save locally in the [memory](#memory-reference), which your edits also do on their own. Reopen the same workflow with matching revisions to recover the draft. |
| Ctrl-D (Normal mode) | Inspect the changes. Press `q` to return. |
| Ctrl-R (Normal mode) | Ask for a rewrite with instructions. Edits made during generation take precedence. |
| Ctrl-H (Normal mode) | Restore one of the last ten versions kept in memory for this buffer. Restoring also keeps the current version. |
| Ctrl-S | Save and submit from Normal or Insert mode. |
| `:q!` | Discard unsaved edits. Previously saved text stays on disk. |

A draft, a review, a standup or a CI log that finishes while you type waits for normal mode
(`yggdrasil/ui/ready.lua`) and says it is ready.

`:Review` accepts a number or full PR URL. The analysis and `d` diff both follow
the URL even when the editor has since switched projects.


Successful commits emit `User YggdrasilCommitted`, and `User YggdrasilCommitSettled` once their scene is over. Creating or updating a pull request
emits `User YggdrasilPublished`. Both expose the original `root` and `branch` via
`event.data` even if another buffer is active when the operation finishes.

## HUD reference

### HUD: Atlas

Open the dashboard with `<leader>jh` or `:Hud`. Elizabeth defaults to Atlas,
any other franchise to the classic view its skin names.
Use `:YggHUD classic` or `:YggHUD atlas` to change the active franchise for
this session. Setting `vim.g.yggdrasil_hud_classic` explicitly at startup
chooses a global default. Leave it unset for each franchise’s own design.

Atlas keeps three tabs in the same order across worlds. The first offers a next step, the second tracks tickets and the third shows [Campaign progress](#campaign-reference), companion moments and trophies.

#### HUD: Landing screen

Launching without files or opening `:YggHUD global` brings up recent projects. One asynchronous SQLite request per project list reads active tickets and the latest delivery from up to 12 known roots. The editor maps the hashes back to local paths. No extra remote requests are made. Digits 1–9 keep their project bindings. Select a ticket to open its checkout through the normal session restore flow. Travel never checks out a branch. Use `<leader>pn` to inspect the current step or resolve a branch mismatch.

Inside a repository, `:Hud` returns to the local view. After finishing a quest in Atlas, the next `<leader>pn` returns to the landing screen once if no quest is active. A new quest takes priority.

#### HUD: Universe configuration

Elizabeth declares shared labels, symbols, victory wording and project travel effects in `lua/yggdrasil/franchise/lore/elizabeth/universes.lua`. In `regions.lua`, set `universe` to a key from this table and optionally set `atlas` to override individual fields. For example, Limbo overrides the home name of the X-Men world. Other franchises retain their own layouts. Missing fields fall back to the generic Atlas labels and franchise travel.

Project travel uses the world's `travel` (`eclipse`, `grace`, `disc`, `portal`, `flame`, `fog` or `door`) and lasts 4 seconds (`PROJECT_MS`) plus whatever the project takes to load, while branches and Claude's fullscreen take 2.2. Motion settings and the fog toggle still apply. The global greeting can refer to a confirmed delivery in the last week with a different companion. A recovery line requires multiple recorded failures followed by a passing Trial. The greeting stays local and uses the ticket key, previous companion and failure count. It never reads notes, PR contents or terminal text.

Atlas uses one expression portrait for Shadowheart, Aelith or Magik with her name,
four diamonds for the bond stage and the latest line. Tab changes and new
dialogue select a still. Each character keeps her last reaction in the session
for up to five minutes. Longer lines leave the avatar in place. The compact
layout below 76 columns or 22 rows also skips photos. Use the classic
layout for photo selection and rotation. With no available avatar, the
world's scene stands in her place where space allows.

On a window of about 36 rows or more the [world of the week](#opening-the-scene-of-each-world) becomes a
scene across the whole window, its sky, its light and its water, with the rest of the HUD on the dark under it. From about 43 rows on
the world's name is carved on the water with the day under it, and the block logo steps aside
(`share` in `hud/views/atlas.lua`). The lists get a bit more than half of a tall window (`SHEET`),
the main list takes up to two thirds of the width beside the projects and gives some to a long project name
(`MAIN`), every tab says its name and drops its icon first when the row is tight, and the changed files shrink
to three rows when the queue is long, so the day's work shows without scrolling. There a companion without a portrait gives her column to the
lists, and her line goes under the name. The name of the world is the only place the sheet says it: the block logo of a smaller window
writes it too, the tab over the main list is that list's title, the changed files are counted by their
own list, a count of zero stays out, the song lives in the player and the statusline keeps only the
mode badge there (`in_context`). The whole window wears the scene's night
(`YggHudNight`, `world.nightfall`), so every HUD color mixes with it instead of the page.

The scene rises every time the HUD opens or the region changes, in three seconds (`M.ARRIVAL` in
`opening/actions`), and once more when the opening leaves. You can use the HUD from the first
frame. While it is up the season waits to announce itself, since both would speak on the same rows.
A resize or the hour's light never replays it. `hud/tree.lua` keeps it swaying afterwards
and builds it again when the HUD reloads, so a new commit shows up in it.

Under the scene the text comes out of the dark over 700 ms. On a shorter window the logo lights from
the center outward over 320 ms. The active tab settles over 150 ms and the selection over 100 ms.
None of it redraws the buffer. The classic weather loops stay off in Atlas. Use
`<leader>um` to toggle motion.

Tab and Shift-Tab move between categories. Use hjkl or the arrow keys for
items and projects. Moving down past the last item reaches changed files.
Enter uses an item, K inspects and C combines. In Atlas a click selects an item or opens a tab, a
double click uses the item and the wheel walks the list under it. The views tag what can be clicked
with a `hit` on its first chunk, so a layout without them ignores the mouse. While another tab is in
front the HUD draws nothing and catches up when you return.

In a normal editing window of at least 96 columns by 24 rows, saving a file or
yanking at least five lines can show a local portrait in a clear right corner.
Diagnostics influence the expression on save. Repeated saves or yanks with the
same expression have a five second cooldown. Test failures, recoveries, commits
and publication can replace a reaction immediately.
After five seconds an animated neutral portrait takes over if available and motion
is enabled. Otherwise the portrait closes. It steps aside when the cursor reaches
it, the text changes, you start typing, scroll or leave the window.
Notification and diagnostic floats changing size do not dismiss it.
Set `vim.g.yggdrasil_glances = false` to disable just these appearances.
`:Yggdrasil avatars` toggles them together with HUD and dialogue expressions.
Transparent areas match the editor or panel behind the avatar. These reactions
show one expression at a time and make no audio requests.

### HUD: Implementation and classic layouts

`lua/yggdrasil/hud/`: the start screen, an inventory HUD drawn in its own buffer (`yggdrasil_hud`),
opened on an empty start, with `:Hud` or `<leader>jh`. `init.lua` holds the state, the keys and the
lifecycle, and hands the rest to its siblings: `world.lua` (the style, view, palette and HUD words),
`model.lua` (everything a view draws, `build`), `life.lua` (the highlights, transitions and ambient
loop), `floats.lua` (details, the file reader, the toast) and `window.lua` (the window it wears).
The pure logic is split the same way: `actions/text.lua` (fitting text, chunks), `actions/looks.lua`
(highlight looks, the cascade) and `actions/case.lua` (the attaché case), all reachable through
`yggdrasil.hud.actions`. `skin.dashboard` picks the classic view in
`yggdrasil/hud/views/`: `roundtable` (Elizabeth's: the open tab on a pill, the Inventory as filled
cards with ghost cards in the free slots, the Sites of Grace beside it, the description on a panel
under them) and `inventory` (STATUS and DATA as filled panels in thin round frames,
plate tabs with round ends ITEM KEYS BOX FILE MAP EXIT, the COMMAND menu EQUIP CHECK COMBN, the
item banner between fading rules). A region with other photos lists them in `looks` (a portrait and a figure each), and `look_of` in `yggdrasil/hud/actions` wears one a day in turn with the region's own, unless one was picked: `:Portrait` / `<leader>ji` (`yggdrasil/hud/photos.lua`) previews every photo of the region and keeps the one chosen, per franchise and region in `yggdrasil_portraits.json` in state, until another one is picked or `Daily` lets it turn again (`:Portrait 2`, `:Portrait daily`). Hub keys may carry an `available` check (`offered` in the HUD's actions): `i` opens the photo picker only while the region `has_other_looks`, and `D` the `:Daylight` picker only while the light turns. Every key stays mapped in the HUD buffer (`keys.every()`), so one that becomes available while it is open still answers. A lore's `tabs` renames the
roundtable's tabs. Views are pure (model in, lines and
marks out) and size themselves from the window in their `plan`: the portrait gets the room first and
should always show: every shape is tried (beside a body of two columns or more, beside a single
column, above the body with the name under it) and `biggest_portrait` in `yggdrasil/hud/actions` keeps
the one where it stands tallest, the quest or changed file rows give way before it does, then the
grid, and in roundtable the quest's changes also give their rows up before the inventory drops under
`GRID_ROWS.comfort` (two rows). In inventory both columns share their edges: the plates start on
STATUS's top edge and DATA ends on its bottom edge, the room left over goes between the grid and
DATA. The whole stage is centered, chunks carry a `spot` so the cursor and the portrait land exactly
where the layout put them. The quest's last file is the newest recent file inside the project
(`last_in`), not the newest anywhere. `yggdrasil/hud/actions/surface.lua` is the modern surface the views stand on: rules fading into the
background a shade at a time (`fade_rule`, `YggHudFade1` to `YggHudFade6`), pills with round
ends (`pill`), the half cell edges of a filled card (`edge`), section labels led by an accent bar
(`label`) and rows painted onto a surface (`fill`), its looks built from `overlay0` since some
regions keep `surface0` as dark as the base, and worn in the base's hue and saturation
(`in_tone_of` in yggdrasil/themes/actions), so a card reads as a lighter patch of a lifted morning
page instead of a gray one. A chunk's background goes on at `BG_PRIORITY`, and the
hub keeps its weather out of every row holding one, the same way it stays out of framed rows.
`yggdrasil/hud/actions/ambient.lua` is each world's own life over that surface, drawn by changing a few
highlight groups per frame (never the buffer) in a `yggdrasil/motion` loop that waits for the entrance
to settle (`SETTLE_MS`) and only sets a group again when its look changed: the light of grace
flowing out from the Roundtable's title along every fading rule (`grace_boost`, `grace_looks`) and
the CRT of `inventory` (a refresh bar rolling down the screen, `roll_row`, scanlines under every
other row, `scanline`, only on a solid body since on a see through one they would be opaque
stripes, and the banner's name under a lamp that fails now and then, `lamp_dark`, `YggHudLamp`).
`yggdrasil/hud/views/parts.lua` holds the pieces the views share
(the champion's plaque, the quest block with branch and changes, the changed files).
`yggdrasil/hud/items.lua` fills the tabs from real data, and anything that needs a process (branches with
their ahead counts in one `for-each-ref`, stashes, the map survey) goes through
`yggdrasil/hud/background.lua`, a cache fetched again in the background every 10 s that rebuilds the tabs
when something new lands, so building them never waits on git. Snacks' image detection runs in the
background too, and nothing may touch snacks' image code until the terminal answers: snacks would
settle its environment without the answer (Ghostty is only known from it) and keep it all session.
Meanwhile `supports_images` in `yggdrasil/terminal` says no, `awaiting_images` says whether pixels are
coming, and portraits asked for in that moment wait and draw on `User YggdrasilImagesKnown` (hub
keys in `yggdrasil/hud/keys.lua`, recent files, branches and stashes, ground messages, regions, projects
with changed file counts, map rooms), every item has `use`, `check` and maybe `combine`. hjkl move,
Tab switches tabs, Enter uses (or opens COMMAND in `inventory`), K checks, C combines, `?` opens the palette,
the hub keys and digits still work directly. Reopening lands on the tab and slot you left
(`resume_place`), unless the franchise changed. `yggdrasil/hud/portrait.lua` draws the champion with
chafa or real pixels, first throwing away snacks' converted copies older than the image
(`stale_copies`), since snacks keys its cache by path alone and a recropped portrait would keep its
old pixels, and converting and sending it again when its mtime changed during the session
(`reload_if_changed`), since snacks also keeps every image it loaded in memory. The HUD's looks come
from `hud_groups` in `yggdrasil/hud/actions`, and its transitions start from a lit or sunk copy and fade
to rest on yggdrasil/motion's clock: the selection glows and settles on every move (`selection_flash`), a
new tab flashes its plate or rule, and the whole HUD rises out of the background when it opens
(`sunk`), unveiling itself row by row from the top (`cascade`, `CASCADE_MS`) with the portrait
waiting for the front to reach it. The key hints color each key apart from its label (`hint_chunks`). The selected item's
description types itself in (`typing_ms`, `reveal` in yggdrasil/hud/actions, views cut it with
`model.typed`). The trophies tab (`items.trophies`, counting in `yggdrasil/hud/actions/trophies.lua`,
words in `lore.trophies`) sits inside the FILE tab of `inventory`. While music plays, `parts.player`
takes the stats row (the gap above the message in inventory), reading `yggdrasil.music.now_playing()` and
redrawing on `User YggdrasilMusicChanged`. The snacks dashboard is off Each lore has a `hud.lua`
(`lore.hud`): `keys` (name, slot, desc and flavor per hub key), `tabs`, `tab_icons`, `kinds`
(category and flavor per item kind), `trophy_icons`, `stats` (the Roundtable's attributes, the inventory's
conditions and ribbons, the call sheet's labels), `used` (the Roundtable's use toast), a lore's
optional `guest_messages` (`GUEST_CHANCE`), and `validate` asks each view for what it reads.
Roundtable: runes held in the corner, an item screen band (name, category, effect, italic flavor), a glint along the
selected card's edges (`state.glint`, `glint_run`), the attributes under the plaque when
every pair fits or in the footer otherwise, and an "Obtained" toast on use. Inventory: the grid
is an attaché case of thin walls with round outer corners (`pack`, `case_move`, `case_scroll`,
`joint` with `thin` in `yggdrasil/hud/actions`, items carry `size`), items on filled tiles and empty
cells faint, with the condition (FINE, CAUTION, DANGER) under the survivor, the typewriter caret and ink
ribbons on the banner, and Check opening a paged file reader (`pages`). HUD
floats open beside the selection (`float_beside`) and hide the portrait while open, `:Hud` from a
float opens in a regular window and wipes the blank start buffer, Recent files carry their folder
when names collide (`file_labels`) and the trophies say where each number comes from. HUD text never
shows a label or a sentence cut mid word: names are only cut where they break (`fit_words`,
`fit_name`), dates, call times and DATA values shorten to their first whole form (`first_fit`), and
greetings, flavor lines, messages and areas show whole or give their row away (`wrap_whole`,
`parts.whole_line`).

### HUD: Today

The first tab of every view is Today (`tabs.today` and `today_empty` in each lore's `hud.lua`):
one place for what the day holds. `items.today` asks every module in `SOURCES`
(`yggdrasil/hud/actions/today.lua`) for its `hub_item()`, only the modules already loaded, so one
left out by `vim.g.yggdrasil_modules` never shows. A `hub_item` returns one HUD item (`icon`,
`name`, `slot`, `desc`, maybe `count`, `use` and `check`) built from what the module already
cached, never from a process, or nil when it has nothing to say. `gather` keeps the order of
`SOURCES` and skips a source that fails, so one broken module never empties the tab, and a quiet
day shows the lore's `today_empty`. The [queue](#queue-reference) leads the tab, and while it does the
sources in its `COVERS` (reviews, CI) stay quiet since its rows already carry them. Atlas moves the
company (`COMPANY`: the ladder, the focus block, the voice studio) to its memories tab. An item with
an `id` keeps the cursor when the tab is gathered again (`place_of`). A module whose item changed fires `User YggdrasilTodayChanged`
and an open HUD gathers its tabs again. The inventory's plates show only the run around the open
one when they outgrow the column (`visible_tabs`), with an arrow on each side that hides some.

### HUD: Rendering and Spirit Operations

`hud/paint.lua` retains one frame per HUD buffer, replacing only changed lines and
highlights. A changed buffer tick or frame height triggers a full paint. The chafa
portrait cache uses least-recently-used eviction with limits of 32 entries and 4 MiB.

Choose Spirit Summons in Today to open [Spirit Operations](#roadmap-spirit-operations).
The HUD shows active terminals, reported progress and reviews from session state.
Git discovery runs on opening Operations or requesting a refresh. No Git calls run
during the item render. The `summon` switch controls visibility.

## Ladder reference

`lua/yggdrasil/ladder/`: the week's boss ladder for a region whose lore lists one (`ladders` in the
lore's `init.lua`, by region name, Shadowheart's walks Auntie Ethel, Dror Ragzlin, Balthazar,
Ketheric Thorm and Viconia DeVir, and Aelith's walks Margit, Godrick the Grafted, Rennala, Radahn
and Godfrey). Monday stands on the first rung and Friday on the fifth, the weekend stays on
the last (`rung` in its actions). Today's boss is the region's boss everywhere
(`boss.region_boss`), so branch fights and merge conflicts are fought against it. `titles` in the lore writes
a boss in full (Godfrey, First Elden Lord) on its bar, its scenes, the HUD and `:Ladder`, while the characters
keep to the short name.

You start every day at `MAX` health (`yggdrasil_ladder.json` in state). Every moment that goes
through `voice.say` is witnessed after the week's approval:

- a failure in `HITS` (tests, CI, a wrong answer in a drill) is a blow from today's boss, harder
  each rung by `RUNG_FURY`, so Friday hits twice as hard as Monday
- a success in `HEALS` (green tests and CI, conflicts cleared, waking from rest, a felled boss, a
  shipped PR) mends you, more as the character warms to you (`CARE`, by the stage of her arc in
  [approval](#approval-reference))

A blow that takes the last of your health is a death: the `died` banner shows `ladder.died` from
the lore's lines (the runes drop as a bloodstain, as with any death), the character says `revived`
and you are back at full health with one more death counted for the day. The revival costs her
approval (`revived` in its `DELTAS`). Nothing ever blocks the work.

The bosses speak in their own voice when the lore casts them in `foes` (by name: a Fish Audio
`voice` and `takes` for `boss_entered`, `boss_struck`, `boss_won` and `boss_fell`, the `FOE` moments
of yggdrasil/voice). Today's boss makes its entrance once a day after the morning greeting, taunts
you after a blow that pushes you into a worse condition and now and then otherwise (`taunts`,
`TAUNT_CHANCE`), gloats when it kills you with the revival chained right after (`next` in
`voice.say`, so nothing takes its place in line), and says its last words when a PR fells the
branch's boss, before the character's celebration. `voice.say(moment, vars, { as = name })` has a
boss speak in the dialogue box under its own name, `studio.foe(name)` is its role, and the studio
caches the voices of the week's bosses from today's on (`foes`) once the character's takes are
cached.

The HUD shows today's boss with your health, green, peach under 60 and red under 30 (`condition`), and
today's deaths. `:Ladder` shows the week with today's rung
marked. `revived` is an optional moment of yggdrasil/voice (`OPTIONAL`), urgent and voiced like the
others, quiet for a character without words for it.

## Leader reference

`lua/yggdrasil/leader/`: every leader key Yggdrasil binds, in `BINDINGS` of its actions (a `call` like
`yggdrasil.hud:open`, a `cmd`, a named `handler` or a snacks `toggle`), and every group with its
which-key name and icon in `GROUPS`. Groups: `a` claude, `b` buffer, `c` code, `D` debug, `f` find,
`g` git (`gh` hunks), `h` harpoon, `j` journey (the world's screens and the look of the day), `k`
back to basics, `m` messages and threads, `M` multicursor, `p` pull requests, `s` windows, `S`
sessions, `t` terminal, `T` tests, `u` toggles, `x` diagnostics. Never `vim.keymap.set` a global
leader key inside a module, add a row there instead. Groups marked `owner = "plugins"` take their
keys from lazy specs. Its specs fail on a key bound twice, a key that makes another wait for the
timeout, or a palette key nobody binds.

`:YggKeys` picks a mode and inspects the source buffer's effective mappings.
`:YggKeys n` opens Normal mappings directly; `t` inspects terminal mappings.
The scope column distinguishes global mappings, buffer mappings and globals
shadowed by a buffer mapping. Press `s` to show shadowed globals only and `r`
to refresh. Mappings overwritten earlier in startup cannot be recovered, and
unloaded plugins are visible only if they already registered their lazy keys.

## Links reference

`lua/yggdrasil/links/`: opens links terminals print and notifications carry (Ctrl+click on a
notification's url opens it, ahead of dive's go to definition and the tag jump). Ctrl+click opens the one under the mouse in a
toggleterm buffer (the terminal never sends Cmd to nvim) and hovering underlines it with
`YggLink`, `<leader>to` opens the last one printed in any terminal. A url keeps a closing
parenthesis only when it opened one (a wiki page, not an aside), and a long url the terminal wrapped
over several lines opens whole, from whichever line was clicked (`logical_line` joins lines that
fill the terminal's width). A relative path opens from the folder the terminal was started in, then
from nvim's.

Every url on screen, in any buffer, wears `YggLink` (the theme's link color, underlined in it) from
`yggdrasil/links/decor.lua`: a decoration provider paints ephemeral extmarks only on the lines being
drawn, with `spell = false`, so a url in markdown, a commit or the PR draft never gets the red
misspelled undercurl. Treesitter's own link groups (`@markup.link.url`, `@string.special.url`) wear
the same look in the colorscheme. Ctrl+click opens a url in any buffer (`url_link_at`), while file
references stay to terminals and notifications, where a word with a dot is not code. The hover
brightens to `YggLinkHover` in terminals and notifications.

## Logins reference

`lua/yggdrasil/logins/`: the logins the work day needs, run one after another in the background
two seconds after nvim opens (`START_DELAY_MS`), under one `yggdrasil/progress` bar, so the morning
starts already logged in. Nothing runs without a UI, so headless runs and the specs never open a
browser.

The list lives in `vim.g.yggdrasil_login_list`, set in `lua/yggdrasil/options_local.lua` (git
ignored), since it names private accounts and the repo is public. Each entry:

- `name`: what the bar and the HUD call it
- `login`: the command that logs in, as a list
- `check`: optional, a command that exits 0 while the login still holds, so it is skipped
- `every_hours`: optional, run the login again only when the last success is this old
- `after`: optional, names of logins that must succeed first, skipped when one failed

```lua
vim.g.yggdrasil_login_list = {
  {
    name = "AWS",
    check = { "aws", "sts", "get-caller-identity", "--profile", "work" },
    login = { "aws", "sso", "login", "--profile", "work" },
  },
  {
    name = "CodeArtifact",
    login = { "aws", "codeartifact", "login", "--tool", "npm", "--domain", "...", "--repository", "..." },
    every_hours = 11,
    after = { "AWS" },
  },
}
```

An SSO login still needs its approval in the browser: AWS never lets that step be skipped, so the
login waits for the click (`TIMEOUT_MS`, 5 minutes) and the logins after it run on their own.

`yggdrasil_logins.json` in state keeps the last attempt per login (`at`, `ok`) and a lock
(`busy_until`, `LOCK_S`, with the `pid` that took it), so only one nvim logs in when several open at once.
When that nvim closes or dies halfway, the next one that gets the focus takes over. What a failed login said
last shows with `K` on its HUD item, and stays in memory since it may name an account. `:Login` /
`<leader>cL` runs them again ignoring `every_hours` and the lock, checks still skip a login that
holds. `hub_item()` puts them first in the HUD's Today tab, counting the ones that failed, and
`vim.g.yggdrasil_logins = false` turns it all off.

## Motion reference

`lua/yggdrasil/motion/`: shared animation engine (tween, ambient loop, highlight fades) on one clock: a
single timer wakes for whoever is due next, beats count from the same epoch so rhythms that share a
period land on the same frame, and it stops when nothing is due. `<leader>um` or `:Motion` stills
everything, the plugins that animate on their own included (`vim.g.snacks_animate` for snacks scroll
and indent, `vim.g.minianimate_disable`, smear's `enabled`), ambient loops stop while unfocused (unless
`motion.loop` gets `unfocused = true`, like the rest's veil, which begins while another app is in
front) and a replaying macro jumps every tween to its last frame. `DURATIONS` (`quick` 220 ms,
`settle` 320 ms) are the shared lengths, and `vim.g.yggdrasil_motion_pace` (0.25 to 1, `paced` in its
actions) quickens every tween at once. It never slows one down, since modules close their floats on
their own timers. A frame that throws ends its tween there with `on_fail`, or with `on_done` when it
gives none, once, so no float stays behind, and `motion.loop` takes an `on_fail` too. The scenes any key
ends listen through `motion/actions/keys.lua` (`pressed`, `kind`): the mouse arrives as keys too, so they
swallow it without acting on it. Indent guides are snacks.indent, the region's
rainbow in `YggIndent1..6` and the scope in `YggIndentScope` (catppuccin `custom_highlights`),
drawn only on visible lines: indent-blankline recomputed its scope on every cursor move and was the
biggest cost of moving around. `yggdrasil.utils.refresh_statusline()` folds every call in the same tick
into one repaint, so never call `lualine.refresh` directly. The code area stays calm: indent guides
in one quiet tone with only the scope in the accent and no scope animation, rainbow only on
brackets, treesitter context at most 2 lines following the topline on the panel color with a thin
underline instead of a separator row, blame a few spaces after the code after 1.5 s, and `o`/`O`
never continuing a comment.

`skin.presentation.motion` gives each character its own `mode_ms`, `fade_ms`, `save_ms` and
mode reveal `easing`. Chrome passes those durations through the same tween and highlight fade
APIs, so the global motion switch, pace and macro handling apply to every profile.

Character surfaces use finite tweens for the notification fuse, panel entrances and save
instruments. A center motif opens horizontally; tactical and diagonal motifs enter from the
side. Notification bodies remain readable throughout. `:Motion` settles active surfaces at
rest, and closed or replaced surfaces discard their old frames. These effects add no ambient
loop or independent animation timer.

## Music reference

Open the player with `<leader>o`. The following keys apply inside the panel.

| Key | Action |
| --- | --- |
| `Tab` | Switch between the compact player and the album view with larger art, yearly play count and nine lyric rows |
| `C` | Open the active companion’s playlist |
| `?` | Open Music Center, also available as `:MusicCenter` |
| `f` | Toggle the local heart and send new likes to the active library |
| `+` | Save the current song to the service, including a retry after a failed like |
| `/` / `Q` | Browse the library or jump to a queue item in Cider |
| `H` / `P` | Play a song from history or favorites |
| `[` / `]` | Seek back or forward ten seconds |
| `V` / `s` / `r` | Set volume from 0 to 100, toggle shuffle or cycle repeat |
| `L` / `B` | Search lyrics or open this recording's bookmarked verses |
| `,` / `.` / `0` | Delay lyrics by 250 ms, advance by 250 ms or reset |
| `a` | Center the album view with an animated border tinted by the artwork |
| `m` | Pin a compact player while editing. Return with `<leader>o` and press `m` to unpin |
| `v` | Cycle animated bars, a wave and hidden visuals for this session. The pattern follows time and playback state. |
| `h` / `F` | Pick a title from this year's listening history or all favorites and copy it to the unnamed register |
| `l` / `t` | Toggle lyrics or the translation for this session |
| `b` / `p` / `n` | Previous, play or pause, next |
| `q` / `Esc` | Close the player |

Use `:MusicHistory` or `:MusicHistory!` for the same pickers when the player is closed.
Favorites live in `yggdrasil_favorites.json` in Neovim state. The heart reflects this local file.
A failed service request leaves the heart intact. Removing it never deletes a song from the
service. Set `vim.g.yggdrasil_music_sync = false` to keep `f` local and use `+` for service writes.
History records the last time a song played, and a play heard by several editors counts once. Earlier counts without timestamps sort last.

Music Center works with a loaded song. The picker uses `vim.ui.select` and follows your configured
picker. In Music.app on macOS, both save actions mark the song as a favorite. Enable **Add & Delete
Favorite Songs** under Music > Settings > Advanced to add favorites to the library. If the entry
cannot be confirmed immediately, check the library after sync. Replay matches title, artist and
album in the local Music library. Windows media controls retain basic playback and local hearts.

Cider v2 needs Playback and Library access, plus Audio for volume and Queue for `Q`. Saving calls
[Add current song](https://taproom.cider.sh/docs/api/library/) after checking the current track.
The service acts on the song playing when the request arrives. The picker searches the current
page of 100 library songs or 200 queue entries. Choose Next page or Previous page to move around.
Replay needs a Cider ID, so use `/` for older records without one. Cider v1 retains basic playback.

### Companion Music

Press `C` in the player or run `:CompanionMusic` to open the companion playlist for Aelith
in Limgrave, Magik in Limbo, Shadowheart in Shadowfell or Scarlet Witch in Westview.
Each companion has her own listening preferences and written reactions.

| Key | Action |
| --- | --- |
| `a` | Add the song currently loaded in the player |
| `o` | Save the loaded song as Our song after the first permanent memory in `:Approval` |
| `j` / `k` | Select a saved song and see its activity |
| `Enter` | Play the selected recording through the active player |
| `S` | Sync all saved recordings and import additions from the service |
| `P` | Play the entire service playlist |
| `d` | Confirm local removal of the selected recording and its memories |
| `q` / `Esc` | Close the playlist |

The first permanent memory unlocks at 30 lifetime affinity. Choosing a new shared song
keeps the previous song in the playlist. The weekly story stage affects the wording.
Listening and saving songs never award affinity. Memories and the shared designation stay local.

By default, `a` and `o` save locally first, then sync with Music.app on macOS or Cider
v2. Set `vim.g.yggdrasil_companion_sync = false` for manual sync with `S` only.
The first sync finds or creates an editable playlist named `Aelith · Under the Dark Moon`,
`Magik · Queen of Limbo`, `Shadowheart · By the Campfire` or `Scarlet Witch · Our Little Reality`.
Use the same Apple Music account and enable Sync Library on your devices. When switching
clients, let the playlist appear under the same name before syncing. Duplicate names
or a missing linked playlist stop the sync.

Music.app needs Automation access and a unique library match for each recording.
Add any tracks marked local only to your library and press `S` again. Cider needs
its local API enabled. Adding catalog tracks through Cider also imports them into
your Apple Music library. Pending saves retry when the player reconnects. If Cider
times out during a write, check the playlist before retrying with `S`. Press
`S` to retry manually or to bring in songs added on your phone.

Sync only adds songs. A local removal hides the track from future imports until
you save it again. Removing a song only on the service allows the next sync to
add it back. To remove it everywhere, remove it locally first, then in the player.

While a saved song plays, the playlist counts Yggdrasil commits, PR updates and trial
outcomes and shows the date of the latest event. A failed trial followed by a pass in
the same repository with the same companion and recording in one Neovim session gets
a recovery line. The shared song takes priority over trial dialogue. Recordings are
identified by artist, title and album. The local file `yggdrasil_companion_music.json`
stores separate lists by franchise and region. It contains no repository paths.

To allow occasional written reactions outside the player, set
`vim.g.yggdrasil_music_reactions = true`. They apply only to saved companion tracks,
skip the initial song, and respect the 45 minute cooldown. The dialogue must be idle
and the editor focused. `vim.g.yggdrasil_voice = false` hides these lines.
The playlist uses existing still portraits when avatars are enabled and space permits.

### Lyrics Studio

With lyrics visible, press `L` to find a verse and choose Copy, Bookmark or Jump to verse.
Only timed lines offer a jump. Use `B` to revisit saved verses or remove a bookmark.
Jumping uses the active player's seek control. Music.app seeks to whole seconds.
If a line appears late, press `.` to show it earlier. The panel and the HUD share this
adjustment. Timing and bookmarks live in `yggdrasil_verses.json` in Neovim state, keyed by
artist, title and album. Removing a bookmark keeps the timing adjustment.

Enhanced LRC word timestamps drive the karaoke highlight when present. Ordinary synced lines
use an estimated sweep. Instrumental songs show a mirrored animation around the instrumental
label. It follows the visualizer clock and the `v` setting.

### Dynamic soundtrack

On macOS, open Music and leave playback stopped. Assign existing playlist names before startup.
Omit any event to leave playback alone. Project selection runs at startup and on directory changes.
An exact repository path wins over the night playlist (22:00 to 05:59 local time).

```lua
vim.g.yggdrasil_soundtrack = {
  projects = { [vim.fn.expand("~/Documents/GitHub/yggdrasil")] = "Workshop" },
  project = "Focus",
  night = "After Hours",
  debug = "Dark Ambient",
  tests = "Battle",
  passed = "Victory",
  failed = "Regroup",
}
```

The soundtrack listens to debugger initialization and `:Trial`. Events within 300 ms collapse
to the latest one. It skips Cider and paused playback. While Music plays, it switches only if
the current playlist name matches the last one started by this session. For focus blocks,
`vim.g.yggdrasil_expedition_playlist` still selects the playlist by world.

### Player details

Resizing the editor reduces the panel from 72 columns to 52 before hiding lyrics when short.
When fewer than 56 columns or 10 content rows remain the player panel closes. The lyrics
preference survives shrinking and the panel's progress timer pauses while Neovim is unfocused.

`lua/yggdrasil/music/`: what Cider (REST API on `localhost:10767`, any OS) or Apple Music (osascript on
macOS, the system media controls through Windows PowerShell on Windows, in `actions/windows.lua`) is
playing, as a glyph in the statusline. `<leader>o` or a click on it opens the now playing panel
(`yggdrasil/music/panel.lua`, layout in `actions/panel.lua`) with the album cover drawn by the HUD
portrait, the song, artist and album beside it over a two row equalizer and the progress bar, and
the lyrics from LRCLIB (`yggdrasil/music/lyrics.lua`, timing in `actions/lyrics.lua`) between two
dividers, the sung line swept karaoke style and its neighbors fading with distance, `l` shows or
hides the lyrics (the panel shrinks without them), `j`/`k` scroll lyrics without timing. The bar,
dividers and sung marks come from `music` in the skin, the panel title and lyric messages from
`music` in the lore, `p` play/pause, `n` next, `b` previous. Covers are cached per album and lyrics
per song in `stdpath("cache")/yggdrasil/music`, `vim.g.yggdrasil_lyrics = false` starts with the
lyrics hidden, and hidden lyrics never ask LRCLIB. `:Music [playpause|next|previous]`. Cider is
asked first, polling stops while nvim is unfocused. `vim.g.yggdrasil_cider_token` when Cider's auth
is on, `vim.g.yggdrasil_music = false` turns it off. A new song tints the panel's accents and the
statusline's `YggMusicLine` with its cover's dominant vivid color (`yggdrasil/music/tint.lua`, logic in
`actions/tint.lua`, ImageMagick's colors kept per album as `cover_<hash>.tint.json`) and fires `User
YggdrasilMusicChanged` (`require("yggdrasil.music").now_playing()` returns `track, source`). Track changes stay quiet unless [Companion Music](#companion-music) reactions are enabled. While the panel is closed and lyrics are shown
the HUD's song carries the synced line (`yggdrasil/music/ticker.lua`, its timer runs only while a song plays), which asks
LRCLIB for every song. The panel refuses to open under `WIDTH + 4`
columns.

Every new song heard while it plays counts one play per year in `yggdrasil_music.json` in state
(`actions/history.lua`, keyed by `track_key`). A pause and a return to the same song never count
again. `:Wrapped` reads it for the song of the year.

While a character's spoken line plays (`User YggdrasilVoiceStarted` and `YggdrasilVoiceEnded` from
`yggdrasil/sound`'s `speak`) Apple Music drops to `RATIO` of its volume and climbs back in
`RESTORE_STEPS` once the voice is over, `RESTORE_DELAY_MS` later so a line cut by the next one keeps
it down (`yggdrasil/music/duck.lua`, math and osascript calls in `actions/duck.lua`). Only on macOS and
only while Apple Music is the one playing, Cider is left alone. Closing nvim while the music is down
puts the volume back, `vim.g.yggdrasil_music_duck = false` turns it off. The volume it came from is
kept in `yggdrasil_music_duck.json` in state with the editor that brings it back: a second editor
reuses it, and after a crash the next one to open restores it if the music is still that low.

`vim.g.yggdrasil_expedition_playlist` makes every `:Expedition` block play a playlist from the
library in Apple Music (osascript, macOS only) when it starts and pause the player that answered last
(Cider through its `pause` route, Apple Music otherwise) when it ends or is stopped. It names one
playlist for every world, or a table keyed by `franchise/region`, region or franchise with `default`
for the rest (`pick` in `actions/playlist.lua`). Unset, the block leaves the music alone. Cider's API
cannot start a playlist by name, so the playlist always plays in Apple Music.

The panel shows the sung line's translation on the row under it (`YggMusicLyricTranslation`). Claude
headless (`yggdrasil/claude`, quiet, with the subscription, on Haiku through `FAST_MODEL`) translates a song's synced lyrics once in
the background, each repeated line sent once (`unique_lines`), and answers `SAME` when the song is
already in the language, which is remembered too (`yggdrasil/music/translation.lua`, prompt and
parsing in `actions/translation.lua`). Answers live in `yggdrasil/translations` in state, one file per
song and language, and nothing shows until one lands. An answer that fails is asked again only in a
later session. `vim.g.yggdrasil_lyrics_language` picks the language (`es` by default),
`vim.g.yggdrasil_lyrics_translation = false` turns it off.

`require("yggdrasil.music").hub_item()` is the song playing now as a HUD item (title, artist and
album, the sung line in its details, using it opens the panel), nil when nothing plays, read from
the players' last answer so it never waits on them.

Press `w` to open the current project's soundtrack. See
[Wrapped and activity](#roadmap-soundtrack-and-activity) for date filters and counting rules.

## Opening reference

The first start of the day builds the world of the week in braille dots over still water, and the
name rises on its reflection. It lasts about ten seconds and any key skips it, the mouse never does. `:Opening` plays it
again. Resizing the terminal fits the scene to the new size without starting over. The name is
the world's (`world_name` in `opening/tree.lua`), YGGDRASIL only when a letter of it is missing in
`letters.lua`. The line under it says who walks with you and which stop of the route this week is
(`caption`).

### Opening: The journey of the week

The first start of every week begins at Yggdrasil. The World Tree grows with its name on the water
and waits for you to choose one of the open worlds, each disc in its world's color. The thread climbs
to the one you pick, the view dives into it and the opening of that world plays.

| Key | What it does |
|---|---|
| `h` `l`, the arrows or `Tab` | Walk the worlds |
| `Enter` or `Space` | Travel there, and the pick holds until the week ends |
| `Esc` or `q` | Go on to the world you were already in |

A key or a click while the tree grows jumps to the choice, and one on the way there jumps to the opening. The
rest of the week only plays the world's own. `:Opening yggdrasil` plays the journey again, and what
you pick there counts too. A region pinned with `vim.g.yggdrasil_region` leaves nothing to choose, so
the journey stays home, and a small window or motion off leaves it for the next day that can play it.

`opening/actions/journey.lua` holds the phases, the keys and the words, `opening/actions/dive.lua` the
camera and `opening/journey.lua` the worlds and the week it already played.

### Opening: The scene of each world

| World | What happens | Commits of two weeks | Days with work in four weeks |
|---|---|---|---|
| Shadowfell | Broken islands rise and Shar's disc covers the moon until only its ring is left | The souls that circle it | Lanterns on the ruins |
| Limgrave | The Erdtree grows over the hills, with Stormveil and the Church of Elleh on a wide window, and a ray of grace reaches for it | The leaves of the crown | Lights of grace on the hills |
| Limbo | Spires tear out of a burning sea, a stepping disc opens and the Soulsword falls in front of it | The embers | Small discs left open |
| Any other | The World Tree grows, and a thread of light climbs to the world you are in | The leaves | Lanterns on its branches |

The repo's name seeds every scene, so each project keeps its own. A region names its scene in
`skin.scene`, one of `SCENES` in `opening/actions`, and one that names none gets the World Tree.

A scene is a file in `opening/actions/scenes/` with `plant(scene, opts)` for what never changes,
`frame(scene, elapsed, beat)` for the cells and the light of a moment, `colors(palette, tone)` for the
colors only it has, `BODY` for the tones that look solid and `PURE` for the ones no light tints. It
shares its beats (`grow`, `bloom`, `thread`, `wake`), the sky, the water and the name with the others.
`kit.lua` has the pieces: noise, fills, curves, stars, lanterns and lights.

It is text with color, so it only needs motion on and at least 80 columns by 24 lines. Without
them the franchise's title screen greets the day, and `:Opening` says what is missing. Switching
franchise always shows the title screen. `vim.g.yggdrasil_opening = false` keeps the title screen
every day, and `vim.g.yggdrasil_title = false` turns off both.

### Opening: After the opening

The scene stays with you. It rises over the [HUD](#hud-atlas), and when you step away the editor rests
in it, with REST carved on the water (`words.resting` in the lore, when `letters.lua` can carve it) and
the way back under it. A window under 80 columns by 24 lines rests by a fire instead, and one too short for the fire's menu
keeps the mark, the place and how to wake (`compact`). Out of focus the
scene stops once it has settled, so the tabs behind cost nothing. The HUD's draws nothing in a tab out of
sight or under the rest, and slows down after a minute without a key (`QUIET` in `hud/tree.lua`).

Ghostty is asked how long it has been idle (one `osascript`) only when a rest is near (`asks`) and a
moment after nvim loses the focus. A tab in insert mode, in a terminal or just typed in keeps another
tab's rest pending until it is back in normal mode (`may_follow`).

`tree.plant(done, place)` grows one anywhere: `grown` skips the timeline, `page` stands it on the
editor's background, `water` and `name` shape it,
`arriving` grows it in a hurry, `melt` sinks its last lines into the night and `footer` is the room
left under the name. Nvim never frees the name of a highlight group, so each `owner` numbers its own and every new tree there wears the same ones. Past `FULL` it starts
over from the first name and paints every row again. All owners share one `BUDGET` in `ui/cells.lua`,
with a `RESERVE` for each, and once it is gone a new pair of colors wears the closest group (`nearest`).

`actions/growth.lua` grows the branches, `actions/canvas.lua` packs dots into cells,
`actions/letters.lua` carves the name and `actions/init.lua` holds every beat in `M.TIMES` and
composes each moment over the water. `tree.lua` draws only the rows that changed. Colors settle by their
strength over the night (`settle`), so a scene stays up for hours on a few thousand highlight groups.

## Performance reference

`./scripts/check-core.sh` prints the elapsed setup time for a fixed selection
of core modules in a real terminal with isolated state, no installed plugins
and expensive background features disabled. The smoke matrix sets
`YGG_CORE_SETUP_BUDGET_MS=3000` as a generous regression ceiling, not a target
for interactive startup. A smaller value can be used for local experiments.

`./scripts/startup.sh` measures the installed configuration in a terminal,
including the first frame, VeryLazy handlers and the deferred queue.
`:YggPerformance` supplies module timing and runtime counters inside Neovim.
These timings depend on hardware, installed plugins, terminal and cache state;
the isolated core number must not be compared directly with a full startup.

CI runs the smoke test before the specs on both supported operating systems and
all three Neovim versions. Superseded runs for the same ref are canceled.

### Performance: Repeatable installed startup measurements

Run `YGG_STARTUP_REPORT=/tmp/ygg-startup.csv ./scripts/startup.sh 20` from a
machine with the normal plugins already installed. The report includes each
run's three milestones, plus median, p95, minimum and maximum in the terminal.
A failed or missing milestone stops the benchmark rather than recording a
misleading zero. Keep the Neovim version, terminal size, file, profile and
plugin lock fixed for comparisons; the script does not clear caches, install
plugins or restore state. It opens the real configuration, so prefer a
dedicated installed `NVIM_APPNAME` for repeatable experiments.

## Pixel reference

`lua/yggdrasil/pixel/`: the tiny 8 bit sprite the region's character pops in a float at the top right of
the window, stepping through its frames (`FRAME_MS`) on yggdrasil/motion's clock: on a save (one in
`SAVE_CHANCE`) and on every banner (`yggdrasil/banner` calls `pop(name)`), the same sprite for every
moment. Sprites live in the lore's `pixels.lua`, keyed by region like `voices.lua`: `colors` maps
each pixel letter to a palette slot and `frames` holds the frames (`.` is transparent, two pixel
rows per cell with `▀▄█`). Each region's rows and highlight groups are built once and dropped on
`ColorScheme`. A region without one stays quiet. So far only Elizabeth's `westview` (a hex),
`danger_room` (a katana swoosh) and `haligtree` (a scarlet rot butterfly) have one. `:Pixel`
previews, `vim.g.yggdrasil_pixels = false` turns it off.

## Plugin Audit reference

`:YggPlugins` compares lazy.nvim's resolved specs, its configured lock file and
the installed plugin Git HEADs. It does not fetch remotes, update plugins,
load them or rewrite the lock file. Press `f` to toggle exceptions and `r` to
refresh the local snapshot. A dot marks a loaded plugin.

Matched means the checkout matches its pin. Drift means the recorded and
installed commits differ. Unpinned and lock-only entries need manual review;
a lock-only entry can belong to a disabled plugin and is not automatically
stale. Local plugins and missing or unreadable checkouts have their own
labels. Standard detached, loose and packed refs are supported; Git worktree
pointers and unusual checkout layouts are reported as unreadable.

This is a reproducibility check, not a compatibility or vulnerability scanner.

## Progress reference

Use `:YggProgress` to inspect active work and the last twelve results in this session.
Choose an entry, then press `r` to refresh, `m` to minimize or restore its bar, `Q` to send
recognized file locations to quickfix, or `q` to close. Only project tasks offer `c` to
request cancellation. The editor keeps the last 64 KiB of each streamed log in memory.
After 15 seconds of silence the bar reports time since the last update.

On Ctrl-S the commit draft checks the branch and index before staging selected files.
Git runs the hooks once. A rejected draft stays editable. Inspect the log, correct the
problem and submit again, or reopen the draft if the diff changed. The same stream reader
handles `:Trial`, project tasks and Git network progress. Tool names, counts and test
names depend on what each runner prints. Plenary reports completed files in batches.
A percentage belongs to the current step. When the total is unknown the bar sweeps.

Use `:CI!` to request a snapshot of jobs and active steps for the known GitHub run.
`:CI` keeps its normal action. Claude hooks report tool activity during ticket analysis,
implementation and PR review. A finished agent turn alone does not complete a ticket.

`lua/yggdrasil/progress/`: the one way to report a wait. `require("yggdrasil.progress").start({ id, title,
message })` keeps a notification on screen with a bar in the skin's `music.bar` style and the
elapsed time, redrawn until `task:done(message)` or `task:fail(message)`, and `task:update(message,
fraction)` changes the text or fills the bar. Anything slow (Claude, git over the network, gh, test
runs, back-to-basics) uses it and runs async, so the bar never freezes and no status message expires
halfway. `task:done(message, { keep = true })` leaves the final word on screen until dismissed
(`<leader>un`), for a word that carries something to click. The PR draft does not need it: the PR
it creates or updates opens in the browser (`pr_url` in its actions). A url never splits when the message wraps, and
every url in a notification is underlined and opens with Cmd+click (an OSC 8 link the terminal
opens) or Ctrl+click (`yggdrasil/links`), even over a buffer whose LSP owns Ctrl+click,
and the notification hides once its link opens.

The terminal shows the same waits on its own bar where it can (Ghostty, OSC 9;4 through
`yggdrasil.terminal.progress`): the average of every running wait when all of them know their end, a
pulse when any does not (`native_bar`), full for `LINGER_DONE_MS` or red for `LINGER_FAIL_MS` when the
last one ends, then clear. A wait of `DESKTOP_AFTER_MS` or more that ends while the terminal is not in
front posts a desktop notification (OSC 777, `worth_desktop`).

## Repos reference

`lua/yggdrasil/repos/`: background repo scanner, Sites of Grace picker (`<leader>fp`), auto root. A repo
counts only when its `.git` leads to a readable `HEAD`. Traveling saves the old project's session
(persistence) and restores the new one, unsaved buffers stay open. In Sites of Grace `<C-f>`,
`<C-g>` and `<C-o>` travel and open files, grep or recent on arrival. Open Folder sends repos
through the same travel, and `:BrowseFolders` walks folders in normal mode (`l` in, `h` up, `o`
open, `.` open here). Switching branch with `<leader>gb` keeps a session per branch
(`save_branch_session`, `restore_branch_session`). Reading a file of another repo moves the cwd there
(auto root), but the session that is saved stays the one of the project you opened (`is_home`), until
you travel or change folder yourself. A branch picked for any other repo changes only that repo's
branch.

## Resize reference

`lua/yggdrasil/resize/`: resizing every window. Hovering a border with a window across it lights it and
draws a handle the mouse drags through (the statusline under the lowest window never gets one),
placed from the window's geometry so it rides the border while it moves. `<leader>sw` / `:Resize`
lights the borders hjkl will move and moves them (shift for bigger steps, `=` resets), `<leader>se`
/ `:ResizeReset` puts the tree and the Claude panel at their defaults and equalizes the rest. The
tree stays between `TREE_MIN` and `TREE_MAX` whatever moved it, except while Claude is fullscreen.

When the terminal changes size the layout waits `SETTLE_MS` for it to hold still. A Ghostty reload
lays its fonts out again and can bounce the size and back, and nvim hands the columns around on the
way (the Claude panel at the edge squashed to one and grown back wider). So when the size settles
where it started, the splits go back to the sizes they had before (kept on `WinResized`, `WinNew`,
`WinClosed` and `TabEnter`) as long as they are the same windows. A real new size keeps the share
each split had (`scaled` in its actions, pinned sizes stay as they are and the tree follows its own
default unless you moved it), and only `<leader>se` goes back to the defaults. mini.animate holds
still meanwhile, since it would replay the sizes nvim handed out over the restored ones.

## Queue reference

Atlas keeps six categories visible on its first tab. Click a category to filter,
click it again to clear, or move between categories with `{` and `}`. A question
mark means the source has no usable answer. A plus marks a partial count.
The Next panel describes the selected action when there is room. The highlight
settles with Motion and stays still when Motion is off.

Press `F` to inspect Reviews, PR / CI, Mentions, To do, Work and Decisions. Choose with
`j` and `k`, then press Enter. Escape cancels the picker. Press `0` to restore
the full list. These keys apply to full Atlas with the queue enabled.

Counts cover the rows already on the HUD, including its backlog limit. A ticket
can appear in several filters. A failed PR with a question shows once in the full
list, and Mentions shows the question. Enter still opens the full brief and
`K` shows every reason. Loading and error notices stay visible in filtered results.
The filter lasts for the open HUD and uses cached data.

Enter on a ticket to plan opens its brief, which asks who takes it. From there its
[quest](#quest-reference) runs until QA has it.
Desk analyses awaiting approval keep their approval step. Reviews and mentions
open the brief with the selected category first.

`lua/yggdrasil/queue/`: what to do next, on the HUD's first tab. Jira, GitHub, the quests and the desk
become one ranked list with a row per ticket, so a ticket with a broken PR and a question on it shows
once. Each row says why it is there, and the order comes from fixed rules (`build` in its actions):

| Lane | What lands in it |
| --- | --- |
| Blocking | CI failed on your PR or this branch, changes requested, a review a person asked you for, a comment where a person asks you something and has no answer from you |
| Due | Tickets due today or overdue |
| Active | [Quests](#quest-reference) under way, your approved PRs, tickets in progress |
| To decide | Analyses that wait on your approval, reviews asked by a robot, automatic progress reminders on your own tickets |
| Next | The rest by Jira priority, with blocked tickets and work untouched for `STALE_DAYS` (30) at the end. Only `NEXT_LIMIT` (8) show, the last row opens the others |

Within a lane the kind of reason goes first, then the priority, then whoever has waited longest.

| Key | Action |
| --- | --- |
| Click, wheel | Select a row, walk the list |
| Enter, double click | Go on with a quest, otherwise open the brief |
| K | Every reason it is there |
| C | Open the ticket or the PR in the browser |

Being named is not work. A comment counts only when its words to you ask for something, a question or
a request like "please" or "can you" (`actions/asks.lua`). It is cut where it turns to somebody else, so
a question for a teammate stays theirs, and quotes, code and a "cc" never count. The rules are plain
words, so an odd phrasing can slip by either way.

### Finding a ticket

`/` on the HUD, `<leader>jT` or `:Ticket [words]` look for any ticket by its key or its words
(`queue/search.lua`). Yours and the team's show at once, and from three letters on Jira adds up to 40 more,
whoever has them. Enter opens the brief with what can be done: its next step, taking it for you,
delegating it, only reading it or opening it in the browser. When somebody else has the ticket, Enter
only reads it and the brief says that the other two put it under your name first.

A ticket of yours you answered on stays up as "You answered, now plan it" for `ANSWERED_DAYS` (3) while
nobody planned it. Tickets of the backlog with the same title after their `[repo]` share one row from
`COPIES` (3) on, and Enter lists them.

The team's tickets nobody works on stay out of the ranking too: one row counts them and Enter lists
them, the blocked ones last, without epics and subtasks. They are the ones in To Do with no owner, or
under somebody named in `backlog_holders` of the [desk's](#desk-reference) config
(`[{ "name": "...", "account_id": "..." }]`), who keeps the backlog without working on it. A ticket needs
the team's field in Jira to be there at all.

The brief comes before any step (`brief.lua`): who asks you and their whole comment, or why the row is
there, then what you can do about it, then the ticket (status, owner, description, latest comments) and
the PR (size, description, failed checks, what the reviewer wants). It opens at once with what the queue
knows and fills in as Jira and GitHub answer. Enter takes the first step, a number or Enter on its line
any other, and `q` goes back with nothing started. The footer names every choice when the ticket asks
whose it is (`Enter for me · 2 delegate`), and counts the other steps on the rest.

A mention that needs no answer, like a "sure, thanks", leaves with "Nothing to answer, take it off the
queue" in its brief. The [memory](#memory-reference) keeps it by comment, so a new question on the same ticket shows up again, and Jira is not told. A ticket with other
reasons to be there keeps its row.

Claude always opens in a tab of its own, named after the ticket and as wide as the editor
(`yggdrasil/claude_panel/tab.lua`), so your side panel and its draft stay untouched. There is one per
ticket: while it works its row says so and Enter goes back to it, without the brief. `<C-q>` returns to the HUD and leaves
it working. When Claude ends, its tab closes, you are back where you were and the queue asks its
sources again. If you had already moved to another tab you stay there, and a Claude that ended with an
error keeps its tab so you can read it. A review started here does not open the browser, `C` does.

A Claude that drafts an answer leaves once Jira has your comment (`quest/answer.lua`), a few seconds
after its last words. If you were looking at it and the ticket is yours and unplanned, its brief opens
next, asking who takes it. Press a key during the goodbye and it stays, with Ctrl-N to go on.

The queue writes nothing in Jira by itself. `ticket-reply` posts only after a yes, and what a
[quest](#quest-reference) writes is listed there. The sync after a published
[review](#jira-after-a-review) is separate.

Assigned tickets and reviews come from their own modules. `feeds.lua` asks for the rest in the
background, on startup and when the focus returns, at most every five minutes (`TTL`): the team's
board, the comments of the last `MENTION_DAYS` (7) that mention you, and your open PRs in one GraphQL
request. The board stops after four pages (200 tickets) and its row says so with a plus on the count. Answers stay in memory. When a
source fails its last answer stays and the first row says the queue may be incomplete.

The board needs `team_jql` in the [desk's](#desk-reference) private config. Analyses are read from
`analyses.json` in the desk's state folder, written at the end of each work session, so an approval
shows after the next one. `vim.g.yggdrasil_queue = false`, or its switch in `:Yggdrasil`, turns the
queue off.

## Quest reference

`lua/yggdrasil/quest/`: one course for every ticket, from the HUD to QA. The queue draws it as
`● Analyze  ● Implement  ◉ Review  ○ QA`, Enter on the row goes on from the current step, and a step ends
only when Jira or GitHub says so, never because Claude said it was done.

| Step | What happens | It ends when |
| --- | --- | --- |
| Analyze | The brief asks whether the ticket is for you or to delegate, and `ticket-analyze` runs with that answer | Jira has it In Progress under your name, or under somebody else's |
| Implement | The repository the analysis found opens, the default branch is pulled and `ticket-implement` starts. When Claude stops, the next step offers the commit, as many as it takes, and the PR draft comes after them | The PR is published |
| Review | The ticket moves to Code Review on its own | Every PR of the ticket is merged |
| QA | Claude prepares the test cases and the comment for QA out of sight and calls you for one yes. `notify_qa.sh` then waits for the staging deploy, comments, assigns and moves the ticket | Jira has it in Ready for QA/QC under somebody else's name |

One step leads to the next. The bar over Claude's tab shows the course, and the
[next step](#next-step) in the bar over it says what comes:

| It says | What it does |
| --- | --- |
| `Ctrl-N open its repository and build it, by itself in 3 s` | The step is over. Claude's tab closes and the next one starts, Ctrl-N goes now and any other key stays |
| `Ctrl-N review and commit the changes` | Claude stopped with changes on the ticket's branch. Ctrl-N opens the commit draft |
| `Ctrl-N open its PR` | Everything is committed. Ctrl-N opens the PR draft |

Every change of step draws the character's own curtain (`curtain.lua`), with the ticket, the step and the
course on its sign. Going to another repository is one already, so it carries the sign instead of drawing a second.
From a quest the commit draft takes every related change and the PR goes from the branch to its base
without asking, Ctrl-D on the draft shows the diff. With files already staged the commit still asks.

Large work goes in several commits. The draft's title says how many files it takes and Ctrl-F chooses only
some, which writes a message for them. While changes are left the commit is offered again. Once all of
them are in, the PR draft opens by itself after 3 s: any key waits, and `Space n`
then offers to open it or to go back to Claude and build on. A commit during the review offers to update the PR the same way.

### When it is cut halfway

All a quest needs to go on is its record in the [memory](#memory-reference), so Enter on its row picks it up
after a crash, a restart or a closed tab:

| Cut during | Enter on its row |
| --- | --- |
| Analyze | Asks Jira first. A ticket already yours goes on to the build and one that left your hands closes its quest, else the same conversation opens. Its row can also drop it |
| Implement | Opens the clone, on the ticket's branch when it has one, and the same conversation, and tells Claude which branch it is on |
| A draft | Your edits are saved as you write and offered when the same draft opens again |
| Review | Nothing to do, GitHub is asked when the editor opens |
| QA | Opens the same conversation, and `notify_qa.sh` runs again only when your yes was already given |

Claude is told that the editor closed: it goes on where it stopped, or says that it was done, and never
takes it for a yes. When its conversation is gone the step starts over.

Nothing is committed or published until your Ctrl-S on its draft. Without a step on offer Ctrl-N is Claude's own key.

The analysis runs from the folder that holds your clones, since which one it needs is the first thing it
finds out. No repository opens and none is asked for until it ends with the ticket in your hands.

A ticket that was already yours In Progress cannot tell Jira's yes, so its analysis only offers the build
(Ctrl-N) and never starts it. One you chose to delegate is never built.

One window builds a ticket at a time. Enter in another one says so until that Claude closes or its nvim is gone.
Files a commit always leaves out, like `.env.local` or a log, never hold the PR.

A delegated ticket ends after its analysis: Claude closes, the row leaves and you are back on the HUD. One
that reached QA does the same and returns to the folder the quest began in. If you were looking at something
else you stay there and only hear about it.

Everything written in Jira goes through its REST API with your token, so it shows under your name. The
only write without a yes is the move to Code Review, for a ticket assigned to you that is not past it
yet, so a release PR never drags one back from QA. When Jira refuses it a warning says so and it is tried again.

The clone is updated only when that is safe (`clone.lua`). Uncommitted changes, a detached HEAD or a
default branch that cannot fast forward stop the quest with a message and nothing is touched. A clone
already on the ticket's branch goes on from there, and one on another branch goes back to the ticket's, local
or else from origin, asking when there are several. A branch whose work is already in the default one is
skipped, so new work starts from there under another name: its last commit is the head of a PR merged into it
(`gh`, the only trace a squash leaves) or came in with a merge commit. One with an open PR, newer commits,
changes left to commit or no commits yet is still used. The default branch is `git config pr-helper.base`,
else `staging`, `main` or `master`, else the one origin names.

A PR closed without merging takes the quest back to Implement, unless the ticket has another one open or merged. One merged outside `staging` has no
deploy `notify_qa.sh` can follow, so Claude asks you when QA can test it. GitHub is asked when the focus comes
back and every five minutes. The first nvim to see the merge does the hand off, and the others say it is in another window.
The wait for the deploy lives in that Claude, so closing its nvim pauses it and Enter on the row picks it up.

Each step lives in its own file of `quest/stages/`, with a `resume` that goes on from the record. A ticket closed, reassigned or sent back to
planning by hand in Jira ends its quest. [Campaign](#campaign-reference) keeps the local progress and XP
in step: the implementation starts recorded and follows you to the ticket's branch. One left behind by a
ticket that reached QA or was closed outside the editor closes on its own, without XP. `vim.g.yggdrasil_quest = false`,
or its switch in `:Yggdrasil`, stops what moves on its own.

The end of Claude's turn is read from its own terminal (`pulse.lua`): a working Claude redraws all the
time, and one that stands still for `QUIET_MS` is done or waits for you. Its [hooks](#claude-ui-reference)
say it sooner when they run, but an organization can turn them off with `allowManagedHooksOnly`.

## Memory reference

`lua/yggdrasil/memory/`: what the editor has to remember between sessions, in the `memory` table of
[Campaign's database](#campaign-storage), each thing with its own time to live. `spaces.lua` is the one
place that says what is kept and for how long:

| Space | What it holds | It goes away |
| --- | --- | --- |
| `quest` | Each open quest: step, clone, PRs and the id of Claude's conversation, never its text | With its quest, or 30 days after its last change when only its analysis was started |
| `draft` | Commits and PRs you edited and did not send | When it is sent, or 30 days after its last edit |
| `dismissed` | Mentions you took off the queue, by comment | After 7 days, when they are not read again |

What expired is never read, and its bytes are cleared from the database on the next write or the daily
upkeep. Snapshots leave out everything with a time to live, since they outlive it.

Reading is instant from a copy in each editor. A change shows at once and reaches the database moments
later. When another editor wrote first it is applied again over the newest value, so two windows never
undo each other and only one hands a merged ticket to QA. Other windows see it when they get the focus.
A busy database keeps the change waiting and gets another try, later each time up to 30 seconds.

The loose files of older versions (`yggdrasil_quests.json`, `yggdrasil_queue_dismissed.json` and
`yggdrasil/drafts`) move in on the first start, and are deleted once the database has them. Editors
opened before that need a restart. To remember something new, add its space and use
`memory.get`, `memory.put` or `memory.update`.

## Reviews reference

`lua/yggdrasil/reviews/`: the open PRs waiting on your review, asked to
`gh search prs user-review-requested:@me --state=open` (only requests made to you, `--review-requested` would also count every team you are on) in the background every `POLL_MS` (5 minutes),
never while nvim is unfocused, and again when the focus comes back if the last answer is older than
`FOCUS_AFTER_MS`. The statusline shows the count beside the CI run (`label` in its actions, empty when
nothing waits). Click it or use `:Reviews` or `<leader>gr` to list requests.

Click a row or press Enter to open GitHub and start Claude's `/pr-review` for an open
revision you have not reviewed. Ctrl-R skips the browser. This requires the Claude CLI
and its installed pr-review skill. A running Claude conversation keeps its draft and
the review gets a separate terminal. The standalone `:Review` command is unchanged.
A new commit after a review requests a recheck against the last reviewed SHA.
Other people's approvals do not count as yours. Claude asks before publishing.

### Jira after a review

For two hours after opening a PR here, Neovim checks GitHub on focus and once a minute
while focused. Only a new published decision by the same signed in viewer on the same
open revision can trigger a Jira write. Recommendations and plain comments do nothing.
Reopen a changed PR to track its new revision.

| GitHub decision | Jira Cloud REST action |
| --- | --- |
| Approve | Add feedback and move to Ready for Staging. Keep the assignee. |
| Request changes | Assign to the PR author, add feedback and move to In Progress. |

The branch and title must identify one ticket. The review URL, verdict, title, review
body and up to five inline notes are copied into the Jira comment. Each paragraph is
limited to 900 characters. Check that this material belongs on the ticket before publishing.
The first return to a developer asks you to search assignable Jira users and select
their account. The mapping is stored by site and GitHub username in
`yggdrasil_review_accounts.json`. You can override it with `review_accounts = { login =
"accountId" }` in your Jira configuration. Set `review_sync = false` there to disable writes.

Missing or ambiguous transitions, closed tickets and cancelled account selection stop
the sync. Assignment is a separate API call and can succeed before a transition fails.
Use `:ReviewSync` for the last opened PR or `:ReviewSync https://github.com/owner/repo/pull/42`
after restarting or missing a decision. This command **writes to Jira**. It rechecks
GitHub, and a Jira issue property records the last synchronized review ID for each PR
and viewer so sequential retries skip that decision.

A request that was not in the last answer (`fresh`) makes the week's character speak
`review_requested` (`{count}`), a companion moment in yggdrasil/voice: only the characters with
words for it speak, and the studio writes fresh takes for the cast ones. The first answer after
startup brings nothing new, those requests were already waiting. `vim.g.yggdrasil_reviews = false`
turns it off. `hub_item()` gives the HUD the count from the cached list.

## Roadmap reference

### Roadmap: Changes and pull requests

**Save with `:w` or `:wall`. Submit with Ctrl-S.** This applies to both draft editors.
Use Ctrl-D to inspect the diff, Ctrl-R to request a rewrite and Ctrl-H to restore an earlier version in Normal mode. Choose a provider per operation with `:YggProvider`.
See [Git](#git-reference) for recovery, branch checks and partial staging.

| Key | Action |
| --- | --- |
| `<leader>pc` | Draft a commit. Pick staged hunks only to preserve a partial selection. |
| `<leader>pp` | Preview branches and draft a PR. |
| `<leader>pr` | Review a PR. `:Review` also accepts a full URL. |
| `<leader>ps` / `<leader>ph` | Search changed files with a diff, or search commit history with its patch. |
| `<leader>pd` | Prepare a read-only local review. |
| `<leader>pf` | Prepare a request to address review feedback. |
| `<leader>pt` | Prepare a test plan. |
| `<leader>pa` / `<leader>pn` | Select a [quest](#campaign-reference) or continue it. |
| `<leader>js` | Choose a skill and AI provider. |

### Roadmap: AI and tickets

`:YggSkill ticket-analyze ABC-123 --preview` prepares an editable prompt. Choose Claude or Codex,
check the repository and scope, and submit in the terminal. The [20 workflows](#skills-reference)
live in this checkout. The agent needs read access to the referenced files.
Codex requests prepared through the skill picker carry a run ID. When the Sidekick
terminal displays a matching result marker, a notification shows the reported status.
This is best effort. A marker hidden by terminal redraws can be missed. The observer
never executes a result, grants approval or awards credit for edits. Existing Claude
hooks retain their own workflow. Restart an existing Codex
terminal to pick up inline scrollback. Use the wheel or Ctrl-\\ then Ctrl-N and normal motions.

- `<leader>jA` in Visual mode includes the selected text in a prompt.
- `<leader>cI` lists buffer diagnostics by severity. Enter jumps, `a` opens code actions and `i` prepares a question.
- `:YggWorkspace ABC-123` opens a local ticket workspace. Use `a` to save the current repo, branch and window layout, `n` for a note, Enter to visit and `s` for a skill. `<leader>jW` reopens the picker. Saved branch names are labels. Visiting a repo leaves its checkout intact.

A diamond marks a saved layout. Select a repository and press `r` to restore its file
splits and cursor positions in a new tab. `R` also starts fresh shells in saved window
directories. Missing files and paths outside the repository are skipped. Checkpoints
store paths and positions in local state. They omit unsaved text, scrollback, processes
and shell commands. Save the checkpoint again to update it.

### Roadmap: Spirit Operations

Open `:SpiritOps` or `<leader>jO`, or select Spirit Summons on the HUD's Today
tab. Tasks are grouped by checkout. The panel discovers existing Yggdrasil
worktrees on open and on `r`, using one asynchronous Git listing per repository.
Redrawing the HUD reads session state. A recovered worktree starts as ready until
there is a request in this session. After a restart, the primary checkout is the
default project. Check the destination path before transferring anything.

| Key | Action |
| --- | --- |
| `f` | Cycle all tasks, attention, running and review. Attention includes confirmation requests, blocked tasks and failures. |
| Enter | Open the project panel with the selected worktree focused. |
| `n` | Open the current project's Spirit Summons panel to create a worktree. |
| `d` | Review the selected worktree's changes. |
| Space, then `c` on another row | Pin A and compare it with B. Space on A clears the pin. |
| `r` / `?` / `q` | Rediscover worktrees, show help or return. |

The diamonds indicate milestones. One marks a prepared or pasted draft. Two mark
reported activity, a pause or a problem. Three mark reported completion. Four
mean the diff has been viewed. A dot next to a task means its terminal is open.
No completion is inferred from a terminal closing. Ticket, PR, priority and verdict
labels depend on the result marker. Only explicit review changes the viewed state.

The comparison reads Git statistics relative to each worktree's original base.
It shows additions and deletions for tracked text, with separate binary and
untracked counts. Shared paths are highlighted only for a common project and base.
They are a review cue, not a conflict prediction. Press Enter on a path to load
both patches, including an untracked file's contents. In the patch view, `a` and
`b` jump between sides. In the comparison summary, they open the corresponding
full review. Return with `q`. Compare again to refresh a snapshot while an agent
is editing. Comparison never applies changes.

### Roadmap: Spirit Summons

Open `:SpiritSummons` or `<leader>jg` from a Git checkout. The Today tab of the HUD
shows open terminals and results awaiting review across this Neovim session. In
`:YggWorkspace`, press `g` on a repository to use that ticket as the default scope.

1. Press `n`, choose Codex or Claude and a skill, then confirm creation. Git makes a
   detached worktree at the selected checkout's HEAD. Staged, unstaged and untracked
   changes in the source checkout stay there. The new checkout starts with committed
   files only. Install project dependencies there if needed.
2. Press `p` on a row to prepare a request. The draft stays in memory. Press Enter
   to open or revisit the corresponding CLI in a separate tab. Wait until the CLI
   shows its input prompt. In Terminal mode, press Ctrl-G followed by `p` to paste
   once. Read and edit the draft, then submit it yourself.
3. Return to the panel with `<leader>jg` in Normal mode. Press `d` for the tracked
   diff against the initial commit, including any subsequent local commits. Untracked
   files appear by name only. Use `o` to visit the directory, `y` to copy its path and
   `r` to refresh. Press `i` to review and integrate selected changes, including new files.
4. Keep any work you want before cleanup. Exit the CLI, close files and leave the
   checkout in all sessions. Press `x` to request removal. The panel checks local
   buffers, terminals and working directories. Removal requires confirmation and an
   unchanged detached HEAD with no modified, untracked or ignored files. It never forces
   removal. Git worktrees survive editor restarts under
   `stdpath("data")/yggdrasil/spirits`. CLI processes, pending requests and reported
   status are session-local.

A worktree separates working files and the index. It shares Git history, refs and
permissions with the source. The CLI runs with its usual permissions, and the prompt
asks it to leave edits for review. A reported result never triggers integration.
The panel leaves staging, commits and publication to the user.

A matching result marker updates the HUD for that worktree. Results are self-reported
and best effort. A lost marker leaves the diff available. Opening the diff marks a
reported completion as viewed. Shadowheart and Aelith can comment on the first and
every fifth such review according to their current story stage. No marker awards
approval or grants permission. The `summon` switch hides the HUD item and silences
these comments.

#### Roadmap: Integrating changes from a spirit

Open Spirit Summons in the **destination checkout**. Press `i` on the spirit row
or in its diff. Select one file with Enter to preview the patch. A new file that Git
has yet to track appears as NEW. Ignored files stay out of the list.

| Key | Action |
| --- | --- |
| `Tab` | Toggle the current hunk and advance. A check mark indicates selection. |
| `[c` / `]c` | Move between hunks without changing the selection. |
| `a` | Select all hunks in the file or clear the selection. |
| Ctrl-S | Check the destination path, branch and commit, then confirm or cancel. |
| `q` | Return without applying the selection. |

Integration applies the confirmed selection to the working tree only. New files
stay untracked. The source worktree stays intact. Select all the hunks you want
from one file in a single pass. A file with local edits, even staged ones, must be
resolved before another transfer. Changes in unrelated files can remain in place.

The preview is tied to a destination branch and HEAD. Transfer stops if either
changes, if the file differs between the base and destination commits, if the
source patch has changed, or if this editor has unsaved changes to either copy.
The final check uses `git apply --check`. There is no automatic merge or force mode.

Creation, deletion and mode changes are whole-file operations. A rename appears
as separate removal and addition. Review both paths. Integration supports regular
text files up to 2 MiB, with a 4 MiB patch limit. Use a separate review for
binary files, symlinks and submodules.

### Roadmap: Boss Rush, Time Travel and Skill Tree

#### Roadmap: Clear diagnostics across a project

Open `:BossRush` with `<leader>cB` from a file in a Git checkout. The panel lists
errors and warnings already reported for loaded, listed files in the same repository.
Each diagnostic gets its enemy name from the current world's Bestiary. Nested repos
are separate. The panel refreshes as diagnostics change, preserving the selected
entry when possible. It never starts a build or modifies the quickfix list.

Use `e` to toggle errors only, `r` to refresh, Enter to jump, `a` to request code
actions or `i` to prepare an AI question. If a diagnostic changed just before a jump,
select the updated entry. `<leader>cI` uses the same controls for the current buffer
and includes hints and information.

#### Roadmap: Trace a function through Git

Use `<leader>cT` or `:TimeTravel` inside a function. Tree-sitter picks the nearest
recognized function or method. The current line is the fallback. In Visual mode,
`<leader>cT` follows the selected lines. A range such as `:10,18TimeTravel` also works.

Press Enter for the patch, `q` to go back and `y` to copy a short revision ID.
The view follows up to 40 changes from the captured HEAD using Git line history.
Local edits above an unchanged range shift its line numbers. If the range itself
contains edits, select unchanged lines. Large buffers over 2 MiB, bigfile buffers
and files missing from HEAD are excluded. History lookup leaves the checkout alone.

#### Roadmap: Practice movements

Open `:SkillTree` or `<leader>jS` and press `p` to start. Reopen the tree to see
progress and press `p` again to pause and save. Practice starts paused each session.

| Branch | Motions |
| --- | --- |
| Footwork | `w b e W B E` |
| Precision | `0 ^ $` |
| Traversal | `{ }` |
| Alignment | `%` |
| Pursuit | `n N * #` |

Each branch reaches Scout at 10, Adept at 30 and Master at 100. A directly typed
normal-mode motion counts when Neovim observes the cursor move in the same window
and unchanged file buffer. Rapid motions can share a cursor event. The tree saves
only five aggregate counters in `yggdrasil_practice.json` on pause, focus loss
and editor exit. It stores no typed text, filenames or movement history.

### Roadmap: Companions and voice

Preview `:Companion Shadowheart smug` or `:Companion Aelith laughing` locally.
Each character has twelve transparent portraits. Expression tags and events select a still
beside the dialogue. The renderer uses terminal images or chafa and keeps the text alone
when space or image support is missing. Use `:Yggdrasil avatars` to toggle portraits.

`:YggMemories` shows up to 40 recent moments. The director tracks consecutive suite outcomes
per project and character. It can react after three or five failures and when a run finally
passes. When pytest, Go or Rust output identifies a single failed test, the director
also tracks its digest across consecutive failures. Ambiguous output falls back to
the suite counter. The recovery line changes with the relationship stage. A later
greeting can recall the win or pass the story to the other character. Each companion remembers her own last resolved case per project, so a regression
can prompt a callback. A recovery after 24 hours gets a separate line.

On later mornings a pressed orchid and a sketch of a rabbit can unfold across
three days each. Completing a story unlocks the other companion’s notes.
More urgent greetings take precedence. Mood lasts up to 30 minutes.
Idle lines draw common, unusual, rare, epic and legendary variants
with weights of 55, 25, 12, 6 and 2 percent before repetition limits.
A legendary line is unique per companion. On ordinary files up to 256 KiB
the director compares counts of lines containing TODO on read and save.
It only keeps the count in the buffer. The local `yggdrasil_companions.json` uses hashes for project and
track identity. Toggle these reactions with `:Yggdrasil director`.

New lines can use Fish Audio credits in Live mode. The optional overnight queue can prioritize
the next story page or a likely test reaction within the existing budget. A late response can populate the cache
after the four-second wait expires. The ledger coordinates reservations between editor
instances. The existing voice models and reference IDs stay in place.

### Roadmap: Music and HUD

Elizabeth uses [Atlas](#hud-atlas) with one local avatar, an illuminated logo and
instant descriptions. `:YggHUD classic` brings back the compact inventory and photos.
Each franchise keeps its own session choice. See the [daily guide](#instinct).

Open `<leader>o` and press Tab for album art and lyrics. Try `t` for translation,
`f` to favorite, `F` for favorites or `h` for history. See [music](#music-reference).
`:YggMixer` controls six local channels. Try `:YggMixer voice 80`.
Use `:YggMixer scope character` or `:YggMixer scope franchise` for saved overrides.
Both inherit untouched channels from the global mix. Reset removes overrides in
the current scope. Return with `:YggMixer scope global`. Press `v` in the player to
cycle bars, wave and off. These visuals follow a clock and pause with playback.
External music apps retain their own volume settings. See [sound](#sound-reference).

The [HUD](#hud-reference) redraws changed rows and bounds its portrait cache. With motion
enabled in classic layouts, chafa can prepare one adjacent portrait after the HUD settles.
`:YggPerformance` shows cache hits, misses and evictions, plus durations for
map queries, provider calls and live voice requests as they occur.
The statusline keeps branch and CI in terminals, highlights review context in diffs
and keeps only the branch, the song and the heart while inserting text.

#### Roadmap: Soundtrack and activity

Use `:YggWrapped` for the current year, `:YggWrapped 2026-12` for a month or
`:YggWrapped! 2026` for one repository. Press `m` on the original `:Wrapped` year
card for all projects or `w` in the music player for the current project.

| Key | Action |
| --- | --- |
| `s` | Cycle plays, listening time, trials won, commits, late night listening, PR updates and trials lost |
| `Enter` | Copy the selected track |
| `y` | Copy the playlist in the displayed order |
| `c` | Copy a text card with totals and leading songs, omitting the project name |
| `q` / `Esc` | Close the report |

Copy actions use the unnamed register. Nothing is posted or added to a streaming account.
Bars compare each track to the leader in the selected ranking. Late night covers 22:00
through 05:59 local time. First heard counts songs whose earliest recorded play or measured
listening time falls in the selected period, across all projects or just the selected one.

Listening time estimates the intervals between consecutive playing samples while Neovim
has focus. The player normally reports every three seconds. Seeking does not add time.
A song change keeps the session running and credits the last interval to the previous song.
A pause, focus loss, player change, project change, month boundary or gap over nine seconds
ends the session. Each editor instance measures its own sessions. Time is saved about once
a minute, on track or session changes, when opening the report and on normal exit.

The recap records the song playing when a Yggdrasil commit, PR publication or trial finishes.
A song can accompany work in a second project without starting another play. Silent operations
count only in totals. The local `yggdrasil_wrapped.json` contains song and artist names, monthly
counters, listening durations and project hashes. Older records retain their play counts and
activity. Unmeasured durations appear as `n/a`. The report cannot recover past listening time
or detect commits from other tools. Disabling music stops collection.

### Roadmap: Performance and profiles

Open `:YggPerformance` or `<leader>jP` and wait half a second for 25 event loop samples.
Press `r` to refresh or `d` to time one forced editor redraw. The sample includes
process CPU usage over the same interval. Redraw measures Neovim's work up to
returning control, excluding physical display latency. HUD paint, format on save
and trial durations show up after those operations run. Active operations counts
jobs registered with the progress module. The panel reports startup marks relative to engine load, setup costs,
memory, motion counts, event counts and voice usage. A missing mark means it has not been
observed. For separate terminal startup measurements use `./scripts/startup.sh 10`.

Use `:Yggdrasil profile balanced` for paced motion, `cinematic` for full effects or
`battery` to stop motion and reduce background polling. `:Yggdrasil profile off`
restores the switches from before the first profile. See [settings](#settings-reference).

#### Roadmap: Automatic power switching

`:Yggdrasil profile auto` checks macOS pmset or a Linux BAT status file once a minute
for this session. Battery power selects battery, external power selects balanced.
It respects pinned switches. Unknown readings keep the current mode. Use
`:Yggdrasil profile off` to restore the previous profile. A manual switch or a new
profile ends automatic control.

### Roadmap: Scope

Commit and PR progress updates share an ID per operation type, repository and branch.
For one hour after the latest publication, the background CI monitor reuses
the PR notification ID when repository, branch and commit all match. It follows
the latest workflow on the active branch. Other runs keep their usual indicators. The performance panel cannot measure monitor frame
delivery or processes outside the progress module. Project playlists are local lists.
The editor never reconnects to an old shell or submits a prompt on restore.

## Settings reference

`lua/yggdrasil/settings/`: every on and off switch Yggdrasil reads from `vim.g.yggdrasil_*`, in one panel.
`:Yggdrasil` or `<leader>jo` opens it, `<CR>` or `<Space>` flips the switch under the cursor and its
module follows at once (motion fires `User YggdrasilMotion`, the boss refreshes, the terminal
dresses again). `:Yggdrasil <switch>` flips one without the panel.

`SWITCHES` in its actions lists them by group, and a spec fails when one names a switch no module
reads. A switch marked `restart` (sigils, claude_ui, character_ui, tree_watch) is read once at startup, the panel
tags it `next start`. One marked `opt_in` stays off until you turn it on, and no profile turns it on for you.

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
[power controls](#roadmap-automatic-power-switching).

### Settings: Workspace profile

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

#### Settings: Remember profiles between launches

Set `vim.g.yggdrasil_workspace_profiles_persist = true` in local options to
remember assignments made through `:YggWorkspaceProfile`. With this option,
`off` also removes the current project's saved assignment. The state file
contains hashed project paths and known profile names only. It is not read
from projects themselves. Disabling the option leaves saved assignments on
disk but does not load them.

A normal switch flip or global profile selection still clears the active
workspace overlays for the current session. Saved assignments are not deleted
by that temporary override and will apply again at the next launch.

## Sigils reference

`lua/yggdrasil/sigils/`: the franchises' own marks drawn as real glyphs in `fonts/YggdrasilSigils.otf`,
one cell wide, from U+10E000 in the Supplementary Private Use Area B, which no Nerd Font uses.
`scripts/sigils.py` draws them from polygons (grace, ring, rune, herb, drop, key, heart, mask,
sparkle, then one per character: rot_flower, crescent, flame, wing, badge, butterfly, tiara,
eclipse, blade, disc, gem, fan, marigold, stars, raven, then Elizabeth's signature: monogram (a
script E in a ring) and kiss (her lipstick lips), always added at the end so the earlier
codepoints never move). The character sigils share one look, a bold geometric silhouette with one
or two cut out details that still read at one cell, drawn with the script's `petal`, `bezier`,
`mirrored`, `rotate` and `rays` helpers. Aelith wears the marigold, Jill the S.T.A.R.S. star and
the raven waits for an owner, each one theirs alone) and builds the font with fontTools (`python3 -m pip install fonttools`). `NAMES` in its
actions keeps the same order, and a spec reads the script to hold both lists together.

Each skin's `sigils`, and each region's (merged over its franchise's), maps a Nerd Font glyph to a sigil (`{ ["󰫢"] = "grace" }`). When the terminal is
Ghostty and the font is in `~/Library/Fonts` or `/Library/Fonts`, or on Linux in the `fonts` folder of
`$XDG_DATA_HOME` (`~/.local/share`), `~/.fonts`, `/usr/local/share/fonts` or `/usr/share/fonts`
(`font_folders`, `./scripts/install.sh` copies it to the first of each), `wear` trades that glyph for the sigil in every string of the skin, once per lore and
before yggdrasil/skin dresses anything, so the prompt, the level icons, the command line and every other
place that used the glyph draw the sigil. Anywhere else the skin keeps its Nerd Font glyphs, so the
skins still only name glyphs the Nerd Font has. yggdrasil/terminal maps the range to the font with
`font-codepoint-map` (`codepoint_map`), which Ghostty only reads for new tabs.
`vim.g.yggdrasil_sigils = false` keeps the Nerd Font glyphs.

## Signpost reference

`lua/yggdrasil/signpost/`: the sign every travel shows, the same for fog, door and portal: the project
or branch you arrive at in spaced capitals between two gold rules on a dark plate that fades at its
edges, solid behind the letters so it reads over anything. A travel lasts `DURATION` from
`yggdrasil/signpost/actions`, or `PROJECT_MS` into a project (`duration` in its opts), names when the screen is `COVERED` and its
`SIGN` window, and takes `{ on_covered, on_done }`: `yggdrasil/repos` swaps the session behind the cover and the `grace` banner of a
first visit waits for `on_done`, `yggdrasil/git` checks out the branch behind it. Without motion both
callbacks run at once.

`signpost.play` is the road they share. It covers the screen, loads the next place once its name is in
sight (`load_at`) and starts opening only when that is over, so a slow project never eats the way out.
One frame moves it `MAX_STEP_MS` at most (`max_step` in yggdrasil/motion's tween), so an editor still busy
with the new project pauses the travel instead of skipping part of it. Loading a session runs `:only`,
which closes every float and would leave the page in sight while the rest loads, so
`yggdrasil/repos/session` sources a copy of it that closes splits alone. If anything else closes the
travel's float or moves to another tab, the next frame takes it back (`keep_cover`). A frame that cannot
be drawn ends the travel at once, with the arrival and `on_done` still run. A session comes
back in a single tab (`one_tab`), since tools' tabs are saved empty, and one saved from the HUD or
Claude's panel lands on the file used last instead of `[No Name]`. A project with nothing to bring
back opens its HUD.
A travel is drawn over banners, toasts and the dialogue box (`ZINDEX`). While `signpost.traveling()`
is true the characters hold their lines, the dialogue box waits and the newest banner is kept, and
`User YggdrasilTravelOver` lets them go. A commit and a PR play on this same road, with a `caption`
under the name, their own `sound` and `skippable`, which lets any key end it (`signpost.skip`).

The crossings into a project live in `yggdrasil/portal/actions/crossings.lua`, one function per world
that answers how lit each cell is, nil where the page still shows:

| World | `travel` | How it crosses |
|---|---|---|
| Shadowfell | `eclipse` | Shar's moon slides in from the right with a silver rim, its corona rings the name and it leaves by the left |
| Limgrave | `grace` | Gold climbs from the ground in tongues, a ray of grace stands behind the name and it lifts off the page |
| Limbo | `disc` | A stepping disc opens on the floor and rises through the page, its runes turn around the name and it sinks back |

A new one is a function there and a row in `KINDS` (`yggdrasil/portal/actions`), with its palette slots
and, when it has one, its `sound`. Branches and Claude's fullscreen are shorter and take the
world's own way of traveling, which is the fog in Limgrave.

## Skills reference

The [skills directory](../skills) belongs to this checkout. Use the files from Claude or Codex without replacing any personal skill. For example, in an AI panel with access to the config, ask it to read and follow `~/.config/nvim/skills/code-review/SKILL.md` with `--staged`. Keep [RESULT.md](../skills/RESULT.md) alongside the skill folders when moving the bundle.

| Workflow | Scope |
| --- | --- |
| [my-style](../skills/my-style/SKILL.md) | Load the canonical repository style guide before continuing the requested work. |
| [ticket-analyze](../skills/ticket-analyze/SKILL.md) | Investigate scope, priority, delivery and workload. Use `--preview` for read-only planning. |
| [ticket-implement](../skills/ticket-implement/SKILL.md) | Revalidate the plan and compare test results against a baseline. |
| [code-review](../skills/code-review/SKILL.md) | Inspect local work, the index or committed branch changes. |
| [pr-review](../skills/pr-review/SKILL.md) | Review pinned revisions or recheck earlier findings. |
| [pr-fix](../skills/pr-fix/SKILL.md) | Address agreed review threads locally and prepare replies. |
| [ticket-verify](../skills/ticket-verify/SKILL.md) | Check acceptance criteria and QA readiness. |
| [release-check](../skills/release-check/SKILL.md) | Check delivery order, required gates and rollback before release. |
| [incident-investigate](../skills/incident-investigate/SKILL.md) | Assess operational impact, timeline and mitigations from read-only sources. |
| [release-verify](../skills/release-verify/SKILL.md) | Verify an actual deployment against the intended release, symptoms and telemetry after rollout. |
| [architecture-review](../skills/architecture-review/SKILL.md) | Compare architecture options before a design decision, including migration cost, operational ownership and an ADR draft. |
| [team-health](../skills/team-health/SKILL.md) | Identify team delivery blockers, review bottlenecks and coordination risks across tickets, pull requests and releases. |
| [standup](../skills/standup/SKILL.md) | Draft a daily or weekly update from verified engineering work, optionally covering the team with --team or a week with --weekly. |
| [tech-debt](../skills/tech-debt/SKILL.md) | Prioritize maintainability work using recurring defects, repeated changes and operational evidence. |
| [repo-onboard](../skills/repo-onboard/SKILL.md) | Map a repository for a new contributor and identify how to make and verify a first change. |
| [test-plan](../skills/test-plan/SKILL.md) | Design regression scenarios and QA coverage for a ticket, feature or change before execution. |
| [refactor-plan](../skills/refactor-plan/SKILL.md) | Plan a behavior-preserving refactor with checkpoints for compatibility, testing and rollback. |
| [dependency-impact](../skills/dependency-impact/SKILL.md) | Assess upgrading or replacing a package across repositories and identify breaking changes and rollout requirements. |
| [postmortem](../skills/postmortem/SKILL.md) | Draft a blameless incident review after stabilization from verified evidence and outstanding questions. |
| [sprint-plan](../skills/sprint-plan/SKILL.md) | Propose a sprint scope against available capacity, priorities, dependencies and release constraints. |
| [knowledge-gap](../skills/knowledge-gap/SKILL.md) | Find fragile ownership, missing runbooks and cross-training opportunities for an engineering service. |

The three ticket analysis, implementation and PR review instructions complement the corresponding personal Claude skills when installed. Calling an existing slash command directly still runs the installed copy. The portable files do not grant access to any service or change provider settings.

### Skills: Results

The Lua reader accepts a final `YGG_RESULT` line from any of these workflows. Summon reacts to the three existing named Claude skill events. A standalone text prompt or Codex reply needs its own provider event to trigger the same voice. A review verdict describes the recommendation and never posts it.

A malformed, blocked, cancelled, mismatched or failed result stays quiet. The Claude bridge preserves the result line on long reports. Legacy named skills can still use explicit review verdict lines, English or Spanish priority sections and implementation handoffs after edits. Older hooks with no transcript retain the edit-based fallback. Use the structured format when a turn may include both edits and questions.

## Skin reference

`lua/yggdrasil/skin/`: applies the franchise skin: `vim.o.winborder` (so snacks pickers, hovers and
Yggdrasil floats follow it), the cursor's shapes (`skin.cursor`, turned into `guicursor` by
`yggdrasil/themes/actions`), the small marks in `skin.glyphs` (indent guides and scope, listchars, fold
and diff fill, the lines between windows (`split`) and the mark past the end of the buffer (`eob`),
the picker prompt, which-key's icons, satellite's thumb and noice's spinner, registered as
`yggdrasil`), pushed live into each loaded plugin by `yggdrasil/skin/glyphs.lua` (every push in a pcall,
they reach into plugin internals) while the specs read them on load, diagnostic signs, lualine
separators and bufferline tabs (re-setup from their lazy specs on switch). Never hard code a float
border or a level glyph, use `require("yggdrasil.skin").border()` and `require("yggdrasil.skin").icon(level)`
(`skin.icons`, read by lualine, bufferline and every notification, snacks' own icons stay blank so
the franchise's wins), and `require("yggdrasil.skin").title(text)` for ornamented titles. Every glyph in
a lore, skin or view must exist in the Nerd Font (JetBrainsMono Nerd Font Mono): symbols the font
lacks get drawn by the terminal from another font with a different weight and size. Prefer the `md-`
Material icons (the grace is `md-star_four_points`, the petals `md-flower`). The only exception is
RE's `₧`, the merchant's currency, which has no icon. On `YggdrasilFranchise` the skin re-setups
lualine and bufferline after `forget_resolved_opts` drops lazy's cached opts, so the new franchise's
separators and tabs really apply. BMP Private Use glyphs (U+E000 to U+F8FF) get lost when written as
literal text: prefer `md-` glyphs and write a needed PUA glyph as a Lua escape (`"\u{E0BC}"`).
`tests/yggdrasil/glyphs_spec.lua` fails on any icon, glyph, sign or symbol key left `""` or `" "` outside
its allow list.

A skin may carry a `signature` (`name`, `color`, `monogram`, `kiss`): the person under every region,
like Elizabeth in every world. `signed` in the actions lays it over whatever the region chose, after
`for_region`, so the monogram leads every title (`ornament[1]`, the region keeps the right side) and
the kiss marks every cleared room (`tree.cleared`). `yggdrasil/signature` paints `YggSignature`
(italic, the handwritten name) and `YggSignatureMark` from its color, which never rotates with the
region and is only lifted until it reads on the page. Map both glyphs in the skin's `sigils`.

Every region can dress the skin its own way with a `skin` table in its lore's `regions.lua`, naming
only the pieces it changes (its frame, the glyph on every title, the prompt and spinner, the command
line, combat, the explorer's rooms, the music bar, the syntax signature and its own `sigils`).
`for_region` in the actions lays it over the franchise's: maps merge key by key, lists and plain
values are replaced whole, so a three frame spinner never mixes with a four frame one.
`follow_region` keeps every franchise's skin as its lore wrote it and refills the lore's skin table
in place, so every module holding it reads the region's pieces, then wears the sigils again.
`yggdrasil/themes` calls it on every region change before the colors load, previews included, so the
`:Region` picker shows each region's frame while you scroll. Each character's pieces come from its
lore: for Elizabeth's roles read the region's `coach_note` first (her Psylocke is Kwannon, her Aelith
is a Tarnished of his own).

Borders must be supported by every plugin: `rounded`, `double`, `single`, `solid`, `shadow` or `none`.
Franchise validation checks region borders too, since `nvim-ufo` rejects `bold`.

A region's `skin.presentation` dresses the shared UI with its character's words and timing.
`skin.chrome()` merges `presentation.chrome` over the franchise's vocabulary, and
`skin.presentation()` resolves the settings without changing the lore. Elizabeth's eleven
roles declare their profiles in `franchise/lore/elizabeth/presentation.lua`, referenced by
`regions.lua`. Other franchises keep their existing presentation unless they declare one.

```lua
skin = {
  presentation = {
    chrome = {
      modes = { normal = "READY", insert = "ENGAGE" },
      notify = { info = "All clear", error = "Critical condition" },
      cmdline = "Radio command",
      search = "Sweep the room",
    },
    motion = { mode_ms = 70, fade_ms = 110, save_ms = 480, easing = "out_cubic" },
    notify = { title_pos = "left" },
    banners = { style = { label = "S.T.A.R.S. / TACTICAL REPORT", letter_ms = 120 } },
  },
}
```

Every field is optional. Maps merge with the franchise's words; shared motion defaults are
150 ms for the mode reveal, 220 ms for its color fade and 740 ms for the save glint.
`title_pos` is `left`, `center` or `right`. The shared motion switch and pace still apply.
`banners.style` dresses celebrations; `banners.kinds` overrides individual kinds. Explicit
per-call banner fields win last. Region and zone announcements keep their quiet timings
unless named in `banners.kinds`. Preview a character with `:Region`, then `:Banner felled`.

`presentation.surface` controls the visible character treatment. Elizabeth's roles declare
one alongside their vocabulary. `motif` selects `scan`, `seal`, `bloom`, `hex`, `rift`, `strike`, `slash`,
`wings` or `ember`; `mark` is the character's glyph. `accent` and `secondary` name palette
slots. Floating backgrounds take a small tint of the accent; titles and semantic colors
are lifted toward the palette's text when needed for contrast.

`border` names a supported native border. `separators` selects `flat`, `round`, `pointed`
or `slant` statusline sections, and the lines inside a section are cut at the same angle. `enter_ms` controls panel entrances.

`command_row` is a screen percentage, `command_width` a minimum width in cells. The command
popup gains breathing room except in tactical profiles and short terminals. `picker`
selects `inventory`, `grace` or `default`; `picker_width`, `picker_height` and `preview_width`
are fractions. The default vertical fallback starts below 120 columns.

`states` may name `fine`, `changed`, `saved`, `warning` and `error`, the words `:YggUiPreview` shows
beside the character's motif.

Scarlet Witch, Shadowheart, Magik and Aelith opt into compact layouts. Their symbols
represent a hex, a seal, a dimensional rift and a strike. Standard pickers keep their side preview
from 96 columns. Narrower layouts stack the preview with a height chosen by the role.
Keep `:YggUiPreview` open while switching these roles to compare their frames and
status labels. Resizing the editor also updates the card.

`:YggUiPreview` opens a live character card and sample notification. Configure these fields
in the region's skin. Set `vim.g.yggdrasil_character_ui = false` before startup to retain
the earlier geometry and state mechanics. `:Motion` stills entrances and ornaments at their
finished frame. Other franchises keep their current surfaces unless they opt in with a profile.

## Sound reference

Open `:YggMixer` to control the local mix. Choose a fader with `j` or `k`, adjust it by five
points with `h` or `l`, mute with `0`, restore all defaults with `r` and close with `q`.
Use `:YggMixer voice 80` to set a percentage directly or `:YggMixer reset` for the original mix.
`master` starts at 60%, multiplied by `voice`, `hud`, `combat`, `ambient` or `effects`, each
at 100% by default. Ambient includes transitions and rest. Effects includes typing, Git and saves.
Values persist in `yggdrasil_mix.json` under Neovim state. The Mac resident player adjusts
current clips live. Fallback players use the new mix on the next clip and stop immediately on mute.
A muted voice falls back to written lines. External players keep their own volume controls.

`lua/yggdrasil/sound/`: plays `sounds/<franchise>/<event>.{wav,mp3,aiff,m4a,ogg}` (variants as
`event_2.wav`) for title, door, fog, portal, rest, boss, merchant, phantom, continue (opening a
repo visited before), summon, comfort, bought, welcome, weapon, expedition, the HUD's `hud_open`,
`hud_close`, `hud_move`, `hud_select`, `hud_back`, `hud_tab`, `hud_page`, `hud_menu`, `hud_use`,
`hud_check`, `hud_combine` (each new HUD one falls back to the older one it refines through
`play_first`), the desk's `save` (every real file written), `yank` (a `y` or a yanky put), `typing`
(a ground message written), `undo`, the git keys' `branch`, `pulled`, `pushed`, `stash`, `unstash`,
`accessing` (every headless Claude run) and `accessed` (when it ends), `map`, `files` (the chronicle
and the bestiary) and every banner kind, `vim.g.yggdrasil_sound = false`, `:Sound <event>` previews.
Some files are clips from the games, the rest are built by `scripts/sounds.py` (stdlib synthesis and
ffmpeg), a recipe per event in its `RECIPES` table. A recipe may return a third value to finish it
its own way (`FINISH`: the echo tail, the loudness, a gain and trimming the silence at the end):
sounds that follow every keypress are built dry, short and quieter (`UI`), and every Elizabeth sound
is trimmed so none rings past its moment (`FRANCHISE_FINISH`). All of hers are synthesized, timed to
what they play under: the portal to its 2.6 s animation (the rings close on a rising
hum, the music box announces the place and they open at 1.65 s), and the title and the rest to their own scenes.

The music lives in `scripts/score.py`: a harp, strings, a choir, horns, a celesta and timpani built
from the standard library, playing one theme (`THEME`). The opening follows the tree's `M.TIMES`: the
ground hums, the harp quickens with the leaves, nine notes climb with the thread, one for each place on the tree,
and the theme lands as the name rises (`NAME_AT`, a test keeps it on the beat). The rest plays it
slowly for 80 seconds. `sounds.py --music` rebuilds every piece, each on its own core, plays them in a
stone hall and levels them (`MUSIC`, in LUFS), as stereo `.m4a` since they are long.

Every open world has an opening and a rest of its own, original pieces in the manner of its game,
written in `scripts/worlds.py` and kept in `sounds/<franchise>/worlds/<region>/` (a spec fails when an
open region lacks one):

| World | Opening | Rest |
|---|---|---|
| Shadowfell | A lute, a bass that walks down while the moon is covered, one voice | The lute in six, a low string and later the voice, bells of moonlight |
| Limgrave | Circling basses, a murmuring choir, then brass, timpani and the whole choir | A lone fiddle over open fifths, wind and a fire |
| Limbo | A muted guitar and a drum that quicken, the Soulsword struck on the downbeat, the fight | A slow synthesizer, a far heartbeat, embers and small bells |

`play` looks in the world's folder first (`places` in its actions), so any other event can get a file
per world too, and falls back to the shared one. The journey plays the tree's own theme
(`{ shared = true }`) until you arrive, and the world you chose opens with its music.

 The game clips are listed in `CLIPS` and finished by `--clips`
(silence trimmed at both ends, a fade where one runs past its moment's `max`, evened out to the
loudness the built sounds share, HUD clips left quieter), and `--import SOURCE FRANCHISE EVENT`
brings a new clip in finished the same way. A typewriter save can be composed by
`--typewriter` from the carriage and a run of keystrokes (`TYPEWRITER_KEYS`). Every moment that
announces itself has a file (`tests/yggdrasil/sound_actions_spec.lua` checks it). Sounds travel on two channels: the HUD's (each one cuts the last,
no buzz) and the moments' (`WEIGHT` in its actions: a heavier moment cuts a lighter one, a lighter
one stays quiet). On macOS sounds play through a resident player (`yggdrasil/sound/player.swift`,
compiled by `swiftc` into `stdpath("cache")/yggdrasil/sound_player` whenever its source is newer,
run by `yggdrasil/sound/player.lua`): an `AVAudioEngine` that rests after 20 quiet seconds, so an open nvim never keeps the Mac awake, with a decoded audio cache targeting 64 MiB or 96 clips,
since afplay took a second to wake the audio device on every sound and the HUD channel cut most of
them before they were heard. afplay, paplay or ffplay are the fallback until it is built or where it
cannot be. A spoken line fires `User YggdrasilVoiceStarted` when it starts and `YggdrasilVoiceEnded` when it is over, which `yggdrasil/music` follows to lower the music under it.
With several nvims open only the one used last speaks out loud (`yggdrasil/sound/holder.lua`): it writes
its pid to `yggdrasil_voice_holder` in state when it opens, gains the focus or gets a typed key
(checked at most once a second, `proves_use` and `holds_voice` in its actions), and the others fall
back to the written line until the holder is used again or closed. Keys a plugin feeds, the wheel
and a hover prove nothing. Whoever speaks also signs `yggdrasil_speaking.json` in state
(`yggdrasil/sound/speaking.lua`), and every other editor and Claude's hook stay quiet until that line
is over, its process is gone or `LINE_S` passed. An nvim that never got its `FocusLost` (a terminal inside it can
swallow one) stays quiet once you work in another. Nothing plays while nvim is unfocused except a `:Sound` preview (a key pressed in nvim
brings the focus back, since a terminal inside it can swallow the focus events), and a sound never
repeats the variant it played last. `scripts/sounds.py` builds `VARIANTS` of the frequent sounds
(`--variants`), and `CLIPS` may tame a clip's `peak`.

## Standup reference

`lua/yggdrasil/standup/`: `:Standup` / `<leader>gy` drafts the daily standup in a float, `y` copies
it to the clipboard (with any edit made in the float) and `q` closes it. It looks back to the last
workday (`since` in its actions: Monday and the weekend look back to Friday, any other day to the
day before) and reads:

- your commits in every repo `yggdrasil/repos` knows, ranked by visits and activity and capped at
  `MAX_REPOS`, one `git log --all --no-merges --author=<user.email>` per repo, all at once, without
  stashes. A commit two clones share counts once, and clones in folders with the same name show their parent
- your PRs gh found touched in that window (`gh search prs --author=@me --updated`), and the ones
  merged in it (`--merged-at`), so the draft says Merged, Opened, Closed or Worked on (`pr_deed`)

The draft lists the PRs first, what shipped leading, then the commits per repo, the busiest first,
and leaves `Today` and `Blockers` for you to fill. Days are local, and a GitHub that did not answer is
said so instead of reading as a day without PRs. Everything runs in the background and reports
through `yggdrasil.progress`. Jira is left out: tickets moved in that window are not read.

It gathers once per workday when the HUD first asks for its item, never before `WARM_MS` after startup, so
an nvim that only edits a file reads nothing. The commit and PR count shows once it is there.

## Summon reference

`lua/yggdrasil/summon/`: Claude Code's panel (`<leader>acc`, `:Summon`) dressed by the franchise and aware
of what Claude does. Claude's hooks run `claude/hook.lua`, which sends each event trimmed by
`yggdrasil/claude_ui/actions/bridge` (`payload`: the tool, the file, the patch's line ranges, the tasks,
never a file's contents) to the editor over `$NVIM`, the socket Claude inherits from nvim's terminal,
with a notification and a fast `nvim_get_mode` request so the hook never exits with the event unsent,
giving up after `PATIENCE_MS` on an editor too busy to read.
The installer matches the tool hooks to `TOOLS` (edits, `TodoWrite`, `Bash`, `Task` and its newer name `Agent`), so a read or a
search runs no hook. The statusline script forwards the model, the cost, the session's lines and the
context used (`context_used`, or the last usage in the transcript's tail) as a `Status` event.
`receive` schedules the work and returns, `actions.reduce` folds the event into the state (`phase`
from `PHASES`, `mode`, `crew`, `todos`, the running `turn` and the `last_turn` summary), then the
pieces follow, each loaded the first time it is needed.

Each session keeps its own state (`sessions.lua`). A Claude starts with its place in
`YGGDRASIL_CLAUDE_PLACE` (`panel` or `tab:<id>`), which its hooks report back: the crown and the aura
read the panel's session, `<leader>acp` goes to the one that waits, and each prompt clears only its
own trail. A session at work whose terminal stands still (the pulse quests use) goes back to idle,
since Esc sends no hook, and so does one that says `SessionEnd` or whose terminal closes. The pieces:

- `ritual`: with no Claude running, the menu from `CHOICES` (new, continue, resume, plan mode), then
  a second one asking how Claude opens (`layouts`, titled `summon.layout`): a copilot beside the code
  or an agent with the whole editor (`summon.layout_copilot` and `summon.layout_agent` in each lore),
  the answer saved in `yggdrasil_claude_layout` in state and offered first the next time. As an agent the panel
  goes fullscreen through [claude_panel](#claude-panel-reference) every time it shows up. As a copilot
  a cover in the panel's floor slides off it toward the edge (`covered_at`) while the `summon`
  mechanic's sprite (`sprites.lua`: `sign`, `radio`, played by `yggdrasil.pixel.play`) pops
  with no sound, so the character's `claude_summoned` line is the only voice. Sending it off slides
  the cover back over it. The panel keeps its width the whole way, since a width per frame made Claude's terminal lay itself out on every one and its TUI
  came out at the wrong size. A second press while it leaves hides it at once. Stilled or
  fullscreen, it just appears
- `crown`: the panel's winbar (`pieces`, `fit` by priority, `render`): the mode's sigil and the
  phase in the lore's `summon.<phase>` line, the context meter, the helpers, the tasks, the model and
  the cost. `compact_frames` plays the `context` mechanic's compaction on the meter (estus drunk and
  filled, the typewriter's page typed anew, the reel spun)
- `aura`: `YggSummonAura` (the panel's `WinSeparator`) and the crown's phase wear `color` for the
  `aura` mechanic and phase, moving on a `yggdrasil/motion` loop only while `moves` says so
- `trail`: each edit reloads its buffer, glows where it landed (`ranges_for`: the patch, or the
  replacement found in the buffer), keeps the lore's trail glyph as a sign until the next prompt and
  lights the file in the tree. `:Trail` / `<leader>acj` picks them. `collides` warns before an edit
  lands on a buffer with unsaved changes
- `quest`: `step` turns each `TodoWrite` into one `yggdrasil/boss` moment over the code buffer
- `loot`: a turn worth a card (`worth_a_card`, `LONG_TURN_MS` or failed) ends on one after
  `SETTLE_MS`, silent since the hook already rang
- `alert`: a permission request notifies unless you look at the Claude that asks, `<leader>acp` answers
- `forge`: `:Forge` / `<leader>aci` (a range starts with its at mention), sent as one bracketed
  paste, `<C-s>` submits. The `typewriter` context strikes `typing` at the end of each word

The character speaks as the one doing Claude's work. `moments.detect` (`summon/actions/moments.lua`)
reads each event for the moment it is worth: `claude_waiting` on a permission prompt,
`claude_compacted`, `claude_wrapped` when a long turn ends well and `claude_failed` when one fails,
`claude_tests_passed` and `claude_tests_failed` when a command in `TEST_RUNNERS` passes or fails
(`PostToolUseFailure`, an interrupted one says nothing), `claude_committed`, `claude_pushed`
(`{branch}`) and `claude_pr_opened` (`{number}`) from the `gitOperation` Claude Code reports after a
Bash call (seen in its transcripts, not documented, so the bridge checks every field),
`claude_todos_done` when a list of two or more gets done, and `claude_subagent` for the first scout
of a turn. Only what changes something speaks: after she says one, the small ones keep quiet for
`CALM_MS`, while `PRESSING` ones (a call to answer, a failure, a new PR) and finished skills always
speak. A moment kept quiet still counts toward her arc (`voice.witness`). The moments past the first
three are optional in yggdrasil/voice (`CLAUDE_WORK`), so only the characters with takes for them
speak them: Shadowheart, Aelith and Magik, at every stage of their arcs.

Claude's day lives in `yggdrasil_claude_day.json` in state (`summon/actions/day.lua`), shared by
every editor: each turn that ends counts (`add_turn`, with its time, whether it failed and how many
files it changed, the last `KEPT_ENDS` kept), and so does the highest cost each session reported
through the statusline's `Status` event (`add_cost`, less what it had cost before midnight, kept in `base`), written when a turn ends and on
`VimLeavePre` when a cost arrived after it. Waking from `yggdrasil/rest`
calls `recap_since` with the moment the rest began: right after `woke`, the character tells what
got done meanwhile (`away`, `recap`) with `claude_while_away` (`{turns}`, `{files}`, said by
Shadowheart, Aelith and Magik at every stage), or `claude_failed` when every turn failed, and nothing when
no turn ended. `hub_item()` gives the HUD one item about the day (turns, failures, the cost of every
session together, the last turn) read from that file, Check adds the session's cost and context,
and using it opens the panel.

The skills she follows live in `SKILLS` (`summon/actions/skills.lua`): `ticket-analyze`,
`ticket-implement` and `pr-review`. The bridge reports a skill loaded through the `Skill` tool or
typed as a slash command (`slash_skill`), and Claude's last answer on `Stop` (`last_assistant_message`,
or `reply_from_tail` from the transcript). The session keeps the skill it ran last, and the first turn
that finishes its work (`outcome`, an implementation needs files changed) says its moment once
(`ticket_analyzed`, `ticket_implemented`, `pr_reviewed`) in place of `claude_wrapped`, with what came
out of it as holes: `{ticket}`, `{priority}` and `{developer}` read from the analysis, `{files}` from
the turn, `{number}` and `{verdict}` from the review. Those moments are optional in yggdrasil/voice
(`SKILLS`): only roles with takes for them speak, and each counts toward the character's approval.
The hooks follow the `Skill` and `Agent` tools and `SessionEnd` once `nvim -l claude/install.lua` runs again. Words live under `summon.*` in
`lua/yggdrasil/franchise/lines.lua`, glyphs in each lore's `claude.glyphs` (`crew`, `trail`, `context`,
`meter`, `modes`), both checked by `:checkhealth yggdrasil`. `User YggdrasilClaude` fires after every
event with `{ event, state }`. `vim.g.yggdrasil_summon = false` leaves the panel plain.

## Tasks reference

`:YggTask` lists detected build, test, lint, typecheck and server commands for the
current Git root. The picker shows the exact command and starts a process only
when you choose a task. Nothing is executed just by opening a project.

`:YggTasks` shows active processes and the last twelve finished tasks in the
current session. Enter opens up to 64 KiB of recent output. Press `r` to refresh,
`c` to request cancellation or `Q` to parse the log into quickfix while the
captured project is the current working directory. Cancellation sends a
termination signal to the process, not necessarily its entire process tree.
Tasks have no time limit, so a dev server runs until you cancel it or close nvim.

Add trusted per project arguments in local options:

```lua
vim.g.yggdrasil_tasks = {
  ["/path/to/project"] = {
    build = { "npm", "run", "build" },
    check = { "npm", "run", "typecheck" },
  },
}
```

Commands are argument arrays, not shell strings. Custom names override detected
tasks. The runner does not read executable task definitions from arbitrary project
files; standard manifest scripts are only run on explicit selection. `:Trial`
still runs the original narrative test workflow, and a generic task does not
award affinity or infer that a PR is ready.

For optional history across sessions, set `vim.g.yggdrasil_task_history = true`.
Open **Task history** in `:Quest` for the current project. [Campaign](#campaign-reference)
keeps the latest 200 outcomes globally for up to 30 days by default. It records
the task name, project hash, completion time, status and duration. Arguments
and terminal output stay out of the database.

## Terminal reference

`lua/yggdrasil/terminal/`: OSC 11 paints the terminal background with the region base, iTerm switches to
the skin's profile when `vim.g.yggdrasil_iterm_profiles = true` (profiles in
`terminal/iterm/Yggdrasil.json`), Kitty takes `kitty_opacity` with `vim.g.yggdrasil_kitty_remote =
true`, Ghostty reloads `~/.config/ghostty/yggdrasil` written from the skin's `ghostty` table
(`vim.g.yggdrasil_ghostty_config = true`), only when the file changes. macOS reloads it through
AppleScript. Linux sends `SIGUSR2` to the Ghostty found among nvim's parents, only from Ghostty 1.2 on,
follows `XDG_CONFIG_HOME` and leaves the `macos-` settings out (`terminal/actions/ghostty.lua`). Only the nvim in
front writes it, one behind keeps its change until `FocusGained`. Each nvim leaves
its pid in `yggdrasil_ghostty/` in state and only the last one to leave empties the file. After a
reload `User YggdrasilTerminalSettled` fires and the HUD portraits draw again, sending the image
anew. A reload drops the images of every tab, so the nvim that reloads leaves its pid in
`yggdrasil_ghostty_settled` in state and every other nvim dressing Ghostty polls it and fires the
event too. `:Opacity [90|skin]` or `<leader>uo` overrides the skin's opacity in Kitty and Ghostty,
saved in `yggdrasil_opacity` in state and read again before every use, so no tab undoes the choice of
another. Any opacity under 1 also writes `background-opacity-cells = true`
(`with_cell_opacity`): Ghostty keeps cells with their own background opaque by default, so every
float on `mantle` read darker than the body around it, which lets the desktop through. The Ghostty file is written atomically (a temp file and a
rename), a suspend only resets OSC 11, and quitting leaves the reload running on its own.

Ghostty also wears the skin's `shaders`: GLSL files under `shaders/<franchise>/` (any franchise's
folder, a character can borrow another's trail), stacked in order as
repeated `custom-shader` lines with `custom-shader-animation = true` (they only run while Ghostty is
focused). Shaders never touch the text at rest: a bloom, scanlines or color fringing made the code
look blurry, so only the cursor trail stays, drawn from Ghostty's cursor uniforms (embers, a laser
sight, floating hearts) in the cursor's own color so it follows the mode and the region. A trail only
plays on jumps of at least 1.5 cell heights. While the shader draws the trail smear-cursor steps
aside (`draws_cursor_trail`). The shaders follow motion's switch, so `<leader>um` and an expedition
take them off, and `vim.g.yggdrasil_shaders = false` turns them off for good. Turning them on or off
is a Ghostty reload, which drops the images of every tab like any other reload.

Every character wears its own trail, scene, font and Neovide particles through `terminal` in its
region's skin (`yggdrasil/skin` merges it over the franchise's, the `ghostty` table and the rest stay):
Malenia's scarlet rot petals falling, Aelith's embers, Jill's laser sight, Ada's grappling hook, Wanda's chaos braiding the path,
Shadowheart's dark moon opening where the cursor lands, Psylocke's katana cut with the psychic
butterfly, Magik's stepping discs and Mai's fan fire, with Morrigan wearing the hearts and Malevola the fire. The trails share their
helpers by copy (Ghostty has no includes) and all follow the same rules: the cursor's color, jumps
of 1.5 cells or more, and a box around the jump outside which every pixel returns at once.

Each skin's `ghostty` table also dresses the Dock icon (`macos-icon = custom-style` with the
franchise's frame, ghost color and screen gradient). `progress(state, fraction)` sets Ghostty's own
progress bar (`progress_bar`, OSC 9;4) and `notify_desktop(title, body)` posts a desktop notification
(`desktop_notification`, OSC 777, semicolons and control characters turned into spaces), both only
in the terminals of `NATIVE_PROGRESS` and `DESKTOP_NOTIFICATIONS`. `focused()` tells whether the
terminal is in front. Quitting clears the bar.

Ghostty also hangs the backdrop behind the cells (`with_backdrop`, `background-image` with
`cover`): `yggdrasil/backdrop` paints the scene the skin's `terminal.backdrop` names (the franchise's own
when it names none) as an SVG with the region's palette (`backdrop/actions` `SCENES`: one per
character, like Limgrave's broken arcs in a golden haze, Raccoon City's rain, the rot in bloom, Shar's dark moon,
the Danger Room's grid, Limbo's stepping disc, Makai's full moon with its bats and castle or the city under Malevola's hellfire),
every bright piece kept at the edges so the middle where the code sits stays plain, and renders it once
with `rsvg-convert` into `yggdrasil_backdrop/` in state, named after the franchise, the region and
the SVG's hash. The first time it renders in the background, into a file of its own renamed when it is
whole, and Ghostty is dressed once it lands. Past the newest `KEPT` images the old ones are deleted
(`stale`), never the one in use. The body
keeps its background: Ghostty's opacity reaches every cell (`with_cell_opacity`), so the backdrop
shows through that opacity, and every effect that blends (banners, fog, drift, the pixel sprite)
mixes with the page instead of with black, which a cleared body made them do. Only Kitty, which has
no such setting, clears the body's background (`body_groups`) while its chosen opacity is under 1. A region preview (`themes.previewing`)
never reloads Ghostty, only the region that stays does. `vim.g.yggdrasil_backdrop = false` turns it
off.

Each skin can name its `fonts` (`family`, `italic`, `features`): Monaspace patched with Nerd Fonts
(`font-monaspice-nerd-font` in the Brewfile), Argon for Elizabeth, with the handwritten Radon for italics and texture healing plus ligatures on.
`with_fonts` only swaps a family in when its files are in `~/Library/Fonts` or `/Library/Fonts`
(`font_file_prefix`), so a machine without them keeps the skin's JetBrains Mono.

## Themes reference

Theme: catppuccin mocha recolored per region of the franchise in use. Color math lives in
`lua/yggdrasil/themes/actions/`, switch with `<leader>jr` or `:Region`. One region per week, so its
character keeps you company from Monday to Sunday, the same in every repo and every launch
(`of_the_week`, from the week's Monday and the franchise). Picking one with `<leader>jr`, `:Region` or
the HUD holds until the week ends (`yggdrasil_region` in state keeps the week's Monday and the name), and traveling between repos never changes it. `vim.g.yggdrasil_region` pins one
everywhere. Each region has a `character` and a `portrait` in `images/portraits/` (pre-cropped to
828x1008, three times the 276:336 box the layouts use, game art with contrast and color lifted, the
real photos in `PHOTOS` only lightly sharpened) that the hub shows when the file exists. Every
portrait carries 72 DPI in its JFIF header (`stamp_density` in `scripts/portraits.py`, checked by
`tests/yggdrasil/portraits_spec.lua`): ffmpeg wrote its pixel aspect there and snacks, which sizes images
by DPI, drew them a twentieth of their box. A region may also have a `figure`, the whole photo
(662x1186, shaped 331:593 like `FIGURE_RATIO` in `yggdrasil/hud/actions`), which views with
`SHOWS_FIGURES` draw instead of the portrait (`image_for`). The
originals live in `images/` and `scripts/portraits.py` crops them (`FACES` says where each face
sits, `FIGURES` which ones also get a figure). Adding a region means a palette in the lore's
`regions.lua`, plus its `weather` and `bosses` entries. A region may carry its own `hub_messages`,
which the HUD reads instead of the lore's so a role only speaks of its own character: every
Elizabeth role has them, and her shared lines, templates and landmarks name no character. Never hard
code hex colors in plugin specs, read `require("yggdrasil.themes").palette()` so they follow the region.
Each skin has a syntax signature (`skin.syntax`: a color, a derived name or a palette slot, and a
style per role, `italic = false` strips every italic). `yggdrasil/themes/actions.syntax` resolves it so
keyword, function and type stay apart from the error color and from each other. A function whose color is `muted` (saturation under `MUTED_FUNCTION`, the text's own gray) and whose signature gives it no style is drawn in bold, so it never reads like a variable. `derive` gives
`keyword`, `func` (under the text), `comment` (`COMMENT_CONTRAST`, 4.5 on the insert cursor line and
under the parameters), `border` and `search`, so the accent marks focus (cursor number, mode, scope,
titles) instead of every token. Every palette meets `SLOT_FLOORS` (overlay0 3.0, overlay1 4.0,
overlay2 4.5, the accent 4.5 and red 4.5 on its own error background, measured by `slot_contrast`),
so line numbers, delimiters, footers, inlay hints and error messages read in every region: lift a
slot toward the region's `text` when a new palette falls short, never touch the character's hue. The
gutter's fade stops at `GUTTER_FLOOR`. Dim text is measured on the surface it is really read on
(`STRIP_FLOORS`, `lift`, `readable_tint`): blame, inlay hints, picker folders, breadcrumbs, footers, inactive tabs,
folds, delimiters, code lenses and comments under a selection or a diff reach 4.5 in every open region and phase
while each level still looks dimmer than the next, and `reading_spec` guards every pair. `validate.lua` checks the signature, the hue gap, the comment
contrast and the floors. `franchise_actions_spec` walks every region through every daylight phase:
the code roles read at 4.5 on every tint code sits on (cursor lines, selection, diffs, errors) and
comments on the selection and diffs, and every slot over its floor.

The hour lights the region (`DAYLIGHT`, `daylight`) and darkens it as the day goes on, every
phase built in OKLCH (`themes/actions/oklch.lua`, gamut mapped by lowering only the chroma) from
one main color, the region's accent (`yellow`). Each phase sets the page's lightness (`page`):
the morning (8) is the lightest, dawn (6), noon (12), afternoon (15) and the golden hour (17)
a little darker each, and the night (20) the darkest. `lit_palette` builds the neutrals on that
page with `LADDER`, each slot a lightness `lift` over the base and a share of the main color's
chroma in its hue (`PAGE_TINT` keeps the base's tint in range), so every background and gray wears
the region's color. Every accent keeps its own hue, its lightness and chroma clamped to
`ACCENT_LIGHTNESS` and `ACCENT_CHROMA`, and `readable` raises only its lightness until it reaches
`ACCENT_CONTRAST` (7.2) on the page, so the code reads the same at every hour. The night also dims
the accents by `dim`. A region writes its own night in the lore (`night = { color, palette }`):
`color` is the slot that becomes the main color instead of the accent, and `palette` slots are worn
as they are over everything derived (Shadowheart's moon turns her accent colder, Aelith's grace
wears moonlit grass). After the light, `lift_to_floors` lifts any slot a leaning base sank under
`SLOT_FLOORS` toward the text. `in_tone_of` pulls a mixed color back into the page's OKLCH hue and
chroma, so HUD cards and brightened text stay in the page's tone. `validate.lua` checks each
region's night the same way it checks the region. Catppuccin compiles per franchise, region and
phase.

A region may also be `calm = { color, page, main, accents }`: the most chroma its page, its main color and
its accents keep in every phase, and the slot that tints the page when the phase names none. Limbo is,
since red and gold tire the eye sooner than blue. Its errors keep their full red.

With Elizabeth selected, `:Region limgrave` gives Aelith the fields of Limgrave: a green page, fern
strings, misty teal keywords and a cursor the color of sunlit grass. Dawn is teal mist, the golden hour
dries the grass to straw and the night is a stormy teal. The gold of Grace is only a detail (`peach`:
constants, warnings, the site of grace in her scene). Her `editor.use_surfaces` setting uses `surface0`
for panels, `surface1` for the active line and `surface2` while typing.

`:Daylight` / `<leader>jl` (or `D` on the HUD) holds a phase until midnight instead of the hour's:
`:Daylight dawn`, `morning`, `noon`, `afternoon`, `golden` or `night`, and `:Daylight auto`
lets the hour decide again. The pick lives in `yggdrasil_daylight` in state with its day
(`phase_choice_for`), so it lets go at midnight like the region. With `vim.g.yggdrasil_daylight =
false` there is no light to hold, every hour wears noon, so the command only warns and the HUD leaves the key out.

Character surface colors come from `skin.presentation.surface` palette slots. Chrome tints
floating backgrounds by 6.5% of the primary accent over `mantle`, and keeps titles and severity
text at contrast 4.5 on that surface. The quieter ornament meets 3.0. Native hover and diagnostic
floats share the surface; warnings and errors keep their semantic colors.

The theme loader selects `catppuccin-mocha` explicitly. Neovim 0.13 also ships a
`catppuccin` colorscheme, which can precede the plugin on the runtime path and ignore the
region's palette. The plugin's specific name keeps character colors and syntax in effect.

## Threads reference

`lua/yggdrasil/threads/`: the PR's open review threads through `gh api graphql`, as virtual text at the
end of their lines, kept per repo and branch and asked on the first file read or a branch change (`vim.g.yggdrasil_threads = false`
turns that off). `<leader>mc` / `:Threads` refetches and lists, `<leader>mo` opens the conversation,
`<leader>mr` resolves after asking. Threads that arrive between two answers (`arrived` in its
actions, the session's first answer brings no news) make the week's character say `review_arrived`
with their `{count}`. Words in `threads` in the lore. Refreshed after 5 minutes on
FocusGained, after a push and after the PR helper publishes. `:Threads` on a branch without a PR
says `threads.no_pr`, and a `gh` that fails says its error and keeps the threads. `require("yggdrasil.threads").statusline()` (in lualine beside CI) and `.count()`
(in the HUD's quest) give the open count, `]r`/`[r` jump between threads.

## Tree reference

`lua/yggdrasil/tree/`: the explorer dressed by the franchise. Guides and folders come from `skin.tree`
(no expanders, the open or closed folder says it). A folder that is a room of `:Map` with errors or
TODOs left carries `skin.tree.left`, or `skin.tree.todo` when only TODOs are left, cleared rooms stay bare, and folders carry no git status or
diagnostics. Files carry their open review threads with a count (`yggdrasil.threads.open_threads`, `User
YggdrasilThreads`) and their ground messages (`User YggdrasilMessages`), and the file just saved
glows (`YggTreeFresh`). bufferline's offset is the explorer's one title (`chrome.tree` in the
ornaments, `YggTreeTitle`, on the panel's own color), and the root row names the project. A file's
git mark says what changed, and a check joins it only once it is staged.

## Voice reference

`lua/yggdrasil/voice/`: the region's character speaks in the dialogue box, titled with their name, when
`:Trial` passes or fails, CI finishes, a push lands or an unstaged boss falls
(`require("yggdrasil.voice").say(moment, vars)`). Lines live per region and moment in the lore's
`voices.lua` (`{branch}`, `{boss}` holes), written from the voice sheets in `docs/voices/`.
`MOMENTS` in its actions is the list `:checkhealth` asks every region for, and `:Franchise new`
copies `template/voices.lua` too. A region without lines stays quiet, `vim.g.yggdrasil_voice =
false` silences all. `MOMENTS` also has `committed` ({branch}), `pr_opened` ({number}),
`region_arrived` (a region picked with an announce), `morning`, `conflicts_cleared` and `woke`
(waking from rest). `M.setup()` greets on the first nvim of the day (`yggdrasil_morning` in state).
A boss cast in the lore's `foes` speaks under its own name with `say(moment, vars, { as = name })`, and `next` chains a moment right after another ([ladder](#ladder-reference)): it never goes stale or loses its place, an urgent moment that comes meanwhile speaks after it, and once the line before was heard it speaks out of focus too, since a new PR opens the browser halfway. A line that stayed written keeps the box until it can be read. A new PR is celebrated with `shipped_<kind>` and `{deed}` by the characters who have words for it ([deed](#deed-reference)). A character with an arc speaks from the stage her approval reached ([approval](#approval-reference)): her entries in `voices.lua` and `script.lua` keep a table per stage under `stages`, and each stage is its own role in the studio. A region's `spoken` in `voices.lua` maps moments to clips in `sounds/<franchise>/voices/<region>/`
(file name without extension to the words it says, brought in with `scripts/sounds.py --voice`), and
`say` plays one out loud on the voice channel of `yggdrasil/sound` (`speak`, over the moments and the
HUD) with its words in the dialogue box, falling back to the written line when sound is off, nvim
is unfocused or another nvim was used after it (only one speaks, see [sound](#sound-reference)). A spoken line stays up until its voice is over, a cached clip or a
Fish Audio take still on its way alike (`on_done` through `yggdrasil/sound`'s `speak`), then lingers
`LINGER_MS` and never leaves before `SHOWN_MIN_MS` (`linger` in its actions), with `SHOWN_MAX_MS`
as a cap for a voice that never says it ended. `SPOKEN` lists the moments only heard out loud (btb's lesson, solves in a row and a
failed submit from `solve_moment`, hint, boss appearing, rest, expedition, the first travel to a
repo, commit and PR drafting, `:Trial` starting, `:Review` asking Claude, the map, bestiary and
chronicle opening, a ground message written, the title screen), quiet without a clip, and
`SKILLS` lists the moments a finished Claude skill says (yggdrasil/summon), optional like the
celebrations. `COMPANION` lists what she says about the rest of the day, optional too: a feat
unlocked (`{feat}`, yggdrasil/feats, the first of a save), a focus block ending (`{rank}`,
yggdrasil/expedition), new review threads on the PR (`{count}`, yggdrasil/threads), conflict
markers a merge just left (`{count}` files, yggdrasil/conflicts). Music no longer dispatches
the legacy `song_noticed` moment. `say(moment, vars, { quiet = true })` leaves the words off screen where the moment already shows its
own.

Only one character speaks at a time, and nobody is ever cut. Each moment has a priority
(`PRIORITY` in its actions: `URGENT` for verdicts, bosses, a new PR and the lesson's solves,
`ASIDE` for openings and drafts, `NORMAL` for the rest), and `admit` decides what a new moment does
while a voice is speaking: an aside stays quiet, anything else waits for the voice to end. One
moment waits at most (`enqueue` keeps the louder, or the newest), and it goes stale after
`QUEUE_TTL_MS`. Only the voice speaking now releases the queue, by id, and one that never says it
ended releases it after `SHOWN_MAX_MS`. A take still on its way from Fish Audio when its moment no
longer holds the voice stays cached and quiet on arrival, so it never talks over another voice and
leaves its words on screen over the wrong audio.

Nobody talks over the title screen's music: while it plays (`music_playing()` in `yggdrasil/title`),
every moment is held in the order it came (`hold` in its actions, once per moment), and they speak
`AFTER_TITLE_MS` after it ends (`User YggdrasilTitleMusicOver`), so the morning greeting, the
title's own line and `region_arrived` after a switch all wait for the franchise to be announced.
They speak one at a time: each one waits for the voice before it to end.
`MUSIC_MAX_MS` in the title's actions caps the wait for a player that never says the music ended.

Every moment fills `{weekday}`, `{daypart}` and `{repo}` (`context` in its actions) under its own
holes. The lines said lately per moment live in `yggdrasil_voice_recent.json` in state
(`yggdrasil/voice/recent.lua`, `RECENT_SIZE`), so a line comes back only after the others had their
turn, across restarts too. The written fallback of a moment in `MOMENTS` also reads every take of
the role's script and fresh ones as words (`written` in the studio's actions), so a new line can be
read when it cannot be heard. `:Voice last` shows what was said last and how.

The dialogue box (`yggdrasil/voice/dialogue.lua`) is one float centered at the bottom, right above the
statusline, with the character's name on the skin's frame. Notifications keep the top right, so
what a character says and what the editor reports never share a stack. A new line replaces the one
on screen (`speak`), except a written line arriving while a voice speaks, which waits for it to
end (`write`). A written line stays `reading_ms` (`READ_MS_PER_CHAR`, never under `SHOWN_MIN_MS`), and `dialogue_place` in its actions sizes it
(`DIALOGUE_SHARE` and `DIALOGUE_MIN_WIDTH` when space allows, `DIALOGUE_GAP` rows above
the statusline). The decorated title counts toward the width. Text wraps in terminal cells and can
use more of the editor when rows run short, with an ellipsis only when the full line cannot fit.
`avatar_place` holds a portrait at its own size, centered beside the words with an empty row above
and below. The frame grows for longer lines and falls back to plain dialogue when space runs out.
Both layouts are drawn again on resize. Commit and PR drafting, the commit landing and a new PR speak there too, and their
progress notification keeps only its own words. Every one of Elizabeth's roles speaks through the
studio (Aelith borrows Shadowheart's voice), their audio lives out of the repo.

### Voice: Studio

`lua/yggdrasil/voice/studio/`: a role cast with a Fish Audio voice speaks its takes out loud. The takes
live in each lore's `script.lua`, two per moment written with Drama 3 direction (`[how it is said]`
before the words, `<emphasis>`, `<whisper>`, `<soft>`, `<slow>`, `[break]`), and `voice` is the Fish
Audio voice id the role is cast with. A role without `voice` stays written, and `say` falls back to
the recorded clips and the written lines whenever the studio has nothing to play.

A role that speaks another language than the one it is read in sets `language` (Elizabeth's Mai
speaks Japanese, `language = "ja"`), and each of its takes is `spoken words || English subtitle`.
Fish Audio only gets the spoken part (`spoken`, `for_model`), the dialogue box and the written
fallback only show the subtitle (`plain`), the checks measure the subtitle, and the writer asks
Codex for both parts. A spec fails when such a role has a take without its subtitle, or any other
role has one with it.

- A script take recorded by hand in the repo (`sounds/<franchise>/voices/<region>/`, named
  `<moment>-<fingerprint>` from what the take says out loud, `clip_name` in its actions) counts as
  voiced: it plays first and is never baked again. Editing the take's words changes its name, so an
  old clip never plays under new words, the take is voiced again instead.
- The dialogue box waits for the voice: a take still on its way to Fish Audio shows its words only
  when its audio starts, and one that never plays (late, failed) shows them as a written line, so
  the words on screen are always the ones being heard. Clips made by hand in the Fish Audio app can also go straight into
  the cache under their take's name (`store.path(voice, "drama-3", take)`), the way Claire's 64 did.
- Text generation runs independently of Fish. Install and sign in to the Codex CLI for
  automatic batches. Set `vim.g.yggdrasil_dialogue_writer = false` to disable generation.
  `:Voice local` controls Fish only. New ledgers start in local mode. Saved modes persist.
- By default the active role gets up to three automatic batches a day across editor instances
  (`vim.g.yggdrasil_studio_writes`), spaced at least 30 minutes apart. A recent boss can take
  the second slot. The writer rotates through underrepresented events, prioritizes the last
  observed reaction and requests up to three scene variants per batch. Once unlocked, a joke
  is stored as one pair and played in two takes. Explicit caller text stays verbatim except
  for recognized choice replies and PR templates. Unavailable or invalid variants fall back
  to the authored lines. Existing choices and story outcomes remain under the director's control.
- The CLI runs in a temporary directory with a read-only sandbox. Its prompt includes lore,
  existing and banned takes, stage, lifetime affinity, weekday, daypart and up to eight recent
  event labels. Project memory adds up to 32 event labels or recognized scripted
  exchanges from the last 30 days, including their age and whether they belong
  to this task. Repository and task identifiers stay local as hashes. The writer
  receives no project files, repository names, branch names or music.
  Use `:Voice forget` to clear project history without changing affinity, saved
  takes or the audio budget. Set `vim.g.yggdrasil_dialogue_memory = false`
  to stop recording and recalling it. When scenes have equal coverage, a recent
  commit or push gives the current boss victory priority.
  Placeholders such as `{branch}` and `{number}` are filled locally. Live Fish receives
  the final spoken text, which may contain these values.
- Audio plays from the cache when available. On a miss, Live mode requests the selected line.
  Responses after the playback deadline can populate the cache without interrupting the editor.
  Only `vim.g.yggdrasil_studio_preload = true` enables speculative synthesis, the night queue
  and advance audio for unselected choices. These share the same budget as live playback.
- Every new take is leveled to the same loudness (`LOUDNESS`, `loudnorm_command` in its fish
  actions) by ffmpeg in the background once it lands, and put over the take when done, so it plays
  at once and later plays sound as loud as the rest. Takes already cached, imported or recorded by
  hand are left as they are, and without ffmpeg nothing is leveled.
- `:Voice ban` bans the take said last: it leaves the role and the library, its audio goes, and the
  writer is told to write nothing like it. Bans live in `banned.json` beside `lines.json`, travel
  with an export, survive `:Voice prune all` and stop an import from bringing the take back.
- Estimated Drama 3 limits default to USD 0.10 daily (`vim.g.yggdrasil_studio_daily`)
  and USD 2 monthly (`vim.g.yggdrasil_studio_monthly`), with a USD 0.50 balance floor
  (`vim.g.yggdrasil_studio_floor`). Pending reservations count against both limits.
  Above either cap, at the known balance floor or after HTTP 402, Live uses the existing
  `s2.1-pro-free` fallback. Estimates use the local byte rate in `actions/budget.lua`.
  They cannot enforce provider billing or track other machines or apps.
- Audio and fresh takes live in `stdpath("data")/yggdrasil/voices`, out of the repo:
  `<voice id>/<model>-<hash>-<length>.mp3` at 64 kbps, and `lines.json` for the fresh takes.
- The key comes from `FISH_API_KEY` or `~/.config/fish-audio/key`
  (`vim.g.yggdrasil_fish_key_file`).
- `:Voice status` shows the mode, the money and how much of the role is voiced. `:Voice stats`
  shows the prepaid balance (Fish Audio's wallet, read again in the background), today's spend
  and what is left for Drama 3, the month, and this week's tallies (`TALLIES` in its budget
  actions, `stats` in the ledger, starting over every Monday): takes played from the cache against
  the ones voiced on the spot (`hit_rate`), and takes voiced by Drama 3 against the free model.
  `hub_item()` gives the HUD the same in one item from the ledger alone. `:Voice local`
  never calls Fish Audio again and plays only what is cached, `:Voice live` brings it back.
  `:Voice write` asks Codex for an extra batch outside the automatic quota. `:Voice prune` deletes free takes that have a paid
  version and takes no role says anymore once they are a month old (it also runs once a day on its
  own), `:Voice prune all` empties the cache and leaves the recorded clips alone. `:Voice export [file]` packs the audio and fresh
  takes into a `.tar.gz` (the desktop by default), `:Voice import <file>` adds one without
  overwriting what is cached. That is how the voices reach another machine, Windows included
  (`tar` and `curl` ship with Windows 10 and later, the cache lands in its own
  `stdpath("data")`). `vim.g.yggdrasil_studio = false` turns the studio off.

#### Voice: Dialogue presentation

`:YggDialogue` opens the presentation picker. The `compact` mode shows words without
a portrait, `immersive` retains the original layout, and `cinematic` uses a larger
portrait and more space in a wide terminal. Smaller terminals still use the normal
portrait or the text fallback. The choice applies to the current session; set
`vim.g.yggdrasil_dialogue_mode` in local options for a permanent default.

Written dialogue can stay longer with `vim.g.yggdrasil_dialogue_reading_factor = 1.5`.
The multiplier is bounded from 0.5 to 3; it does not change spoken audio timing.
