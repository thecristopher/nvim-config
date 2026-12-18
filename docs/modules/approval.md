# Approval

`lua/yggdrasil/approval/`: the week's character keeps count of how you work. Only a region whose
`script.lua` entry has an `arc` does (Shadowheart, `moonrise_towers`, and Triss, `limgrave`). Every
moment that goes through `require("yggdrasil.voice").say` is witnessed first (`witness`), whether a
voice speaks or not, and moves her approval by `DELTAS` in its actions: green tests, CI, commits,
pushes, PRs, felled bosses, cleared conflicts and finished skills (`ticket_analyzed`,
`ticket_implemented`, `pr_reviewed`, see [summon](summon.md)), a feat unlocked and a focus block
seen through (`feat_unlocked`, `expedition_done`) win her over, failed tests and broken CI
cost you. Claude's own work counts too: a long turn that ends well (`claude_wrapped`), a failed one
(`claude_failed`) and the suites it runs (`claude_tests_passed`, `claude_tests_failed`), in the
editor through yggdrasil/summon and outside it through Claude's hooks (`tally`, which counts without
opening a scene, so the editor's next check plays the scene it reached through `settle`).
An arc may value moments its own way: `deltas` in the arc overrides `DELTAS` moment by moment and
can add moments the shared table leaves out (`delta` in its actions). Shadowheart, a cleric, values
what mends (green tests, cleared conflicts, shipped fixes) and judges a death softer, and Triss, a
fighter, values felled bosses, CI and what ships and shrugs off a red test.
Approval never sinks below `FLOOR`, and it lives in `yggdrasil_approval.json` in state with the
week's Monday and the role, so it starts over every Monday and whenever another character takes
the week. Every moment she counts is kept by day and moment in `history` (`witness` takes the day),
so `:Approval` can show what each day of the week was worth (`by_day`).

Approval puts her in one of the `STAGES` of her arc:

- `guarded` until `arc.doubt_at`
- `thawing` from there, which plays the `doubting` scene once on the way in
- `turned` once approval reaches `arc.turn_at`, which plays the `turned` scene once. An arc with
  `turn_needs` also waits until the week witnessed one of those moments (`ready_to_turn`): Triss
  only defies the Fingers once a boss fell (`boss_felled`, or `boss_fell` when the boss says its
  last words). Until then the statusline marks her with a sword (`waiting_on`) and `:Approval` says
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

A staged entry keeps its shared fields (`voice`, `arc`) and puts the rest under `stages`, one table
per stage: in `script.lua` each stage has a `brief` (what the studio's writer is told about where
she stands, through `bond` in the studio's actions) and its own `takes`, in `voices.lua` each stage
has its own written lines. `staged(entry, stage)` flattens an entry to one stage, so the voice, the
studio, the prune, `:checkhealth` and the specs read a stage like any other role, and
`every_stage` lists them all. Each stage is its own role in the studio (`franchise/region/stage`),
with its own fresh takes and bans. `:Approval` shows her stage, her approval and the next line.

The statusline always shows her approval and the next line to reach (`statusline`, `meter` in its
actions, like `14/30`), colored by her stage (`YggApproval<stage>`), and repaints on every witnessed
moment. It reads the state through `read_json_state` in yggdrasil/utils, which only goes back to the
disk when the file changed, and `:checkhealth`'s franchise check refuses an arc that counts a moment
no voice says.
