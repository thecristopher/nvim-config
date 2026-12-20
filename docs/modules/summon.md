# Summon

`lua/yggdrasil/summon/`: Claude Code's panel (`<leader>acc`, `:Summon`) dressed by the franchise and aware
of what Claude does. Claude's hooks run `claude/hook.lua`, which sends each event trimmed by
`yggdrasil/claude_ui/actions/bridge` (`payload`: the tool, the file, the patch's line ranges, the tasks,
never a file's contents) to the editor over `$NVIM`, the socket Claude inherits from nvim's terminal,
with an `rpcnotify` and a fast `nvim_get_mode` request so the hook never exits with the event unsent.
The installer matches the tool hooks to `TOOLS` (edits, `TodoWrite`, `Bash`, `Task`), so a read or a
search runs no hook. The statusline script forwards the model, the cost, the session's lines and the
context used (`context_used`, or the last usage in the transcript's tail) as a `Status` event.
`receive` schedules the work and returns, `actions.reduce` folds the event into the state (`phase`
from `PHASES`, `mode`, `crew`, `todos`, the running `turn` and the `last_turn` summary), then the
pieces follow, each loaded the first time it is needed:

- `ritual`: with no Claude running, the menu from `CHOICES` (new, continue, resume, plan mode), then
  a second one asking how Claude opens (`layouts`, titled `summon.layout`): a copilot beside the code
  or an agent with the whole editor (`summon.layout_copilot` and `summon.layout_agent` in each lore),
  the answer saved in `yggdrasil_claude_layout` in state and offered first the next time. As an agent the panel
  goes fullscreen through [claude_panel](claude_panel.md) every time it shows up. As a copilot
  a cover in the panel's floor slides off it toward the edge (`covered_at`) while the `summon`
  mechanic's sprite (`sprites.lua`: `sign`, `radio`, `clapper`, played by `yggdrasil.pixel.play`) pops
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
- `alert`: a permission request notifies unless the panel has focus, `<leader>acp` answers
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
speak them: Shadowheart, Triss and Magik, at every stage of their arcs.

Claude's day lives in `yggdrasil_claude_day.json` in state (`summon/actions/day.lua`), shared by
every editor: each turn that ends counts (`add_turn`, with its time, whether it failed and how many
files it changed, the last `KEPT_ENDS` kept), and so does the highest cost each session reported
through the statusline's `Status` event (`add_cost`), written when a turn ends and on
`VimLeavePre` when a cost arrived after it. Waking from `yggdrasil/rest`
calls `recap_since` with the moment the rest began: right after `woke`, the character tells what
got done meanwhile (`away`, `recap`) with `claude_while_away` (`{turns}`, `{files}`, said by
Shadowheart, Triss and Magik at every stage), or `claude_failed` when every turn failed, and nothing when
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
The hooks follow the `Skill` tool once `nvim -l claude/install.lua` runs again. Words live under `summon.*` in
`lua/yggdrasil/franchise/lines.lua`, glyphs in each lore's `claude.glyphs` (`crew`, `trail`, `context`,
`meter`, `modes`), both checked by `:checkhealth yggdrasil`. `User YggdrasilClaude` fires after every
event with `{ event, state }`. `vim.g.yggdrasil_summon = false` leaves the panel plain.
