# Claude UI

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
runs in (see [summon](summon.md)), and only `SOUND_HOOKS` go on to the sound. Outside the editor (no
`$NVIM`) the week's character still takes Claude's work: the hook reads the moment with
`moments.outside` (a long turn, a failed one, a call to answer, a suite, a commit, a push, a PR),
counts it toward her arc (`approval.tally`, the scene it reaches plays the next time nvim checks), and
plays a take of hers that already has audio (`studio.cached_line`) in place of the franchise's
sound, keeping the same calm (`spoke` in `yggdrasil_claude` in state), the permission burst rule
and expeditions. A moment with no voiced take yet falls back to the sound.
A region whose `claude.persona` is on (Shadowheart, Triss and Magik) speaks as Claude Code itself: nvim
writes `~/.claude/output-styles/yggdrasil.md` (`persona.document`, `keep-coding-instructions` on)
with her character, the brief of the stage her arc reached and the rules she keeps: her voice only
in a short opening, closing and the odd aside, the technical content plain, and never in code,
commits, PRs, docs, Jira or anything a tool parses. A week without a persona writes a style that
changes nothing. It is rewritten on every region or franchise change and when a scene moves her
stage (`User YggdrasilApprovalStage`), and Claude Code reads it when a session starts. The installer
names it in `outputStyle` unless another style is already chosen, and the headless runs that draft
commits, PRs and reviews pass `--settings` with the default style (`PLAIN_SETTINGS`) so they never
wear her voice. The entry points put
the repo on the runtimepath too, since `nvim -l` only finds the lores there.
