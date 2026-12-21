# Yggdrasil field guide

## Changes and pull requests

**Save with `:w` or `:wall`. Submit with Ctrl-S.** This applies to both draft editors.
Use Ctrl-D to inspect the diff, Ctrl-R to request a rewrite and Ctrl-H to restore an earlier version in Normal mode. Choose a provider per operation with `:YggProvider`.
See [Git](git.md) for recovery, branch checks and partial staging.

| Key | Action |
| --- | --- |
| `<leader>pc` | Draft a commit. Pick staged hunks only to preserve a partial selection. |
| `<leader>pp` | Preview branches and draft a PR. |
| `<leader>pr` | Review a PR. `:Review` also accepts a full URL. |
| `<leader>ps` / `<leader>ph` | Inspect local status or the last 50 commits. |
| `<leader>pd` | Prepare a read-only local review. |
| `<leader>pf` | Prepare a request to address review feedback. |
| `<leader>pt` | Prepare a test plan. |
| `<leader>pa` / `<leader>pn` | Select a [quest](campaign.md) or continue it. |
| `<leader>js` | Choose a skill and AI provider. |

## AI and tickets

`:YggSkill ticket-analyze ABC-123 --preview` prepares an editable prompt. Choose Claude or Codex,
check the repository and scope, and submit in the terminal. The [20 workflows](skills.md)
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

## Spirit Operations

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

## Spirit Summons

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
reported completion as viewed. Shadowheart and Triss can comment on the first and
every fifth such review according to their current story stage. No marker awards
approval or grants permission. The `summon` switch hides the HUD item and silences
these comments.

### Integrating changes from a spirit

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

## Boss Rush, Time Travel and Skill Tree

### Clear diagnostics across a project

Open `:BossRush` with `<leader>cB` from a file in a Git checkout. The panel lists
errors and warnings already reported for loaded, listed files in the same repository.
Each diagnostic gets its enemy name from the current world's Bestiary. Nested repos
are separate. The panel refreshes as diagnostics change, preserving the selected
entry when possible. It never starts a build or modifies the quickfix list.

Use `e` to toggle errors only, `r` to refresh, Enter to jump, `a` to request code
actions or `i` to prepare an AI question. If a diagnostic changed just before a jump,
select the updated entry. `<leader>cI` uses the same controls for the current buffer
and includes hints and information.

### Trace a function through Git

Use `<leader>cT` or `:TimeTravel` inside a function. Tree-sitter picks the nearest
recognized function or method. The current line is the fallback. In Visual mode,
`<leader>cT` follows the selected lines. A range such as `:10,18TimeTravel` also works.

Press Enter for the patch, `q` to go back and `y` to copy a short revision ID.
The view follows up to 40 changes from the captured HEAD using Git line history.
Local edits above an unchanged range shift its line numbers. If the range itself
contains edits, select unchanged lines. Large buffers over 2 MiB, bigfile buffers
and files missing from HEAD are excluded. History lookup leaves the checkout alone.

### Practice movements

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

## Companions and voice

Preview `:Companion Shadowheart smug` or `:Companion Triss laughing` locally.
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

New lines can use Fish Audio credits in Live mode. The overnight queue can prioritize
the next story page or a likely test reaction within the existing budget. A late response can populate the cache
after the four-second wait expires. The ledger coordinates reservations between editor
instances. The existing voice models and reference IDs stay in place.

## Music and HUD

Elizabeth uses [Atlas](hud.md#atlas) with one local avatar, an illuminated logo and
instant descriptions. `:YggHUD classic` brings back the dressing room and photos.
Each franchise keeps its own session choice. See the [Spanish guide](../guia.md).

Open `<leader>o` and press Tab for album art and lyrics. Try `t` for translation,
`f` to favorite, `F` for favorites or `h` for history. See [music](music.md).
`:YggMixer` controls six local channels. Try `:YggMixer voice 80`.
Use `:YggMixer scope character` or `:YggMixer scope franchise` for saved overrides.
Both inherit untouched channels from the global mix. Reset removes overrides in
the current scope. Return with `:YggMixer scope global`. Press `v` in the player to
cycle bars, wave and off. These visuals follow a clock and pause with playback.
External music apps retain their own volume settings. See [sound](sound.md).

The [HUD](hud.md) redraws changed rows and bounds its portrait cache. With motion
enabled in classic layouts, chafa can prepare one adjacent portrait after the HUD settles.
`:YggPerformance` shows cache hits, misses and evictions, plus durations for
map queries, provider calls and live voice requests as they occur.
The statusline keeps branch and CI in terminals, highlights review context in diffs
and reduces distractions while inserting text.

### Soundtrack and activity

Use `:YggWrapped` for the current year, `:YggWrapped 2026-12` for a month or
`:YggWrapped! 2026` for one repository. Press `m` on the original `:Wrapped` year
card or `w` in the player to explore the soundtrack. Enter copies a title and `y`
copies the playlist. Neither command changes a streaming account.

The recap starts collecting when installed and music is enabled. It counts track
changes in the active project and records the song playing when a Yggdrasil commit,
PR publication or trial finishes. A song can accompany work in a second project
without starting another play. Silent operations count only in totals. The local
`yggdrasil_wrapped.json` contains song labels, monthly counters and project hashes.
It cannot reconstruct historical associations or detect commits from other tools.

## Performance and profiles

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
restores the switches from before the first profile. See [settings](settings.md).

### Automatic power switching

`:Yggdrasil profile auto` checks macOS pmset or a Linux BAT status file once a minute
for this session. Battery power selects battery, external power selects balanced.
It respects pinned switches. Unknown readings keep the current mode. Use
`:Yggdrasil profile off` to restore the previous profile. A manual switch or a new
profile ends automatic control.

## Scope

Commit and PR progress updates share an ID per operation type, repository and branch.
For one hour after the latest publication, the background CI monitor reuses
the PR notification ID when repository, branch and commit all match. It follows
the latest workflow on the active branch. Other runs keep their usual indicators. The performance panel cannot measure monitor frame
delivery or processes outside the progress module. Project playlists are local lists.
The editor never reconnects to an old shell or submits a prompt on restore.
