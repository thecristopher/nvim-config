# Approval

`lua/yggdrasil/approval/`: the week's character keeps count of how you work. Only a region whose
`script.lua` entry has an `arc` does (Shadowheart, `moonrise_towers`, Triss, `limgrave`, and Magik, `limbo`). Every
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

Approval puts her in one of the `STAGES` of her arc:

- `guarded` until `arc.doubt_at`
- `thawing` from there, which plays the `doubting` scene once on the way in
- `turned` once approval reaches `arc.turn_at`, which plays the `turned` scene once. An arc with
  `turn_needs` also waits until the week witnessed one of those moments (`ready_to_turn`): Triss
  only defies the Fingers once a boss fell (`boss_felled`, or `boss_fell` when the boss says its
  last words). Magik needs a resolved conflict, a shipped fix or a defeated boss. Until then the statusline marks her with a sword (`waiting_on`) and `:Approval` says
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
of 30 for Shadowheart, Triss and Magik), after a turned one a quarter of the way (7), after a sealed one
at zero. `current` adds it once when it starts the week over and keeps it in `head_start`, so
`:Approval` can say where the week began. The rest of the week still has to be earned.

Some scenes ask for an answer (`choices` in the lore, by region, stage and scene, Elizabeth's in
`lore/elizabeth/choices.lua`): Shadowheart, Triss and Magik ask it on `last_call` (guarded and thawing)
and on `doubting`. Magik also offers a choice on `turned`. Once her line starts (`voice.last()` names the scene, or after
`ANSWER_WAIT_MS` when it never does) a `vim.ui.select` titled by `yggdrasil.skin.title` offers
two or three answers. The one picked moves her approval by its `delta` (`choose`, never below
`FLOOR`), is kept in `chose` so each scene is answered once a week (`can_choose`), and she says
her `reply` as a written line in the dialogue box. An answer that crosses a line plays that scene
(`settle`). Closing the menu answers nothing and changes nothing.

`hub_item()` gives the HUD her stage, meter and what she waits for as one item, read from the
saved state only, `use` opens `:Approval` and `check` lists the same report.

A staged entry keeps its shared fields (`voice`, `arc`) and puts the rest under `stages`, one table
per stage: in `script.lua` each stage has a `brief` (what the studio's writer is told about where
she stands, through `bond` in the studio's actions) and its own `takes`, in `voices.lua` each stage
has its own written lines. `staged(entry, stage)` flattens an entry to one stage, so the voice, the
studio, the prune, `:checkhealth` and the specs read a stage like any other role, and
`every_stage` lists them all. Each stage is its own role in the studio (`franchise/region/stage`),
with its own fresh takes and bans. `:Approval` shows her stage, her approval and the next line.

The statusline shows her approval and the next line to reach from 120 columns, leaving with the branch (`statusline`, `meter` in its
actions, like `14/30`), colored by her stage (`YggApproval<stage>`), and repaints on every witnessed
moment. It reads the state through `read_json_state` in yggdrasil/utils, which only goes back to the
disk when the file changed, and `:checkhealth`'s franchise check refuses an arc that counts a moment
no voice says.
