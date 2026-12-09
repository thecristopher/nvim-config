# Approval

`lua/yggdrasil/approval/`: the week's character keeps count of how you work. Only a region whose
`script.lua` entry has an `arc` does (Shadowheart, `moonrise_towers`). Every moment that goes
through `require("yggdrasil.voice").say` is witnessed first (`witness`), whether a voice speaks or
not, and moves her approval by `DELTAS` in its actions: green tests, CI, commits, pushes, PRs,
felled bosses and cleared conflicts win her over, failed tests and broken CI cost you. Approval
never sinks below `FLOOR`, and it lives in `yggdrasil_approval.json` in state with the week's Monday
and the role, so it starts over every Monday and whenever another character takes the week.

Approval puts her in one of the `STAGES` of her arc:

- `guarded` until `arc.doubt_at`
- `thawing` from there
- `turned` once approval reaches `arc.turn_at`, which plays the `turned` scene once
- `devoted` once turned and past `arc.devoted_at`, which plays the `devoted` scene once

A week that reaches Saturday before she turned is sealed (`seal`, checked a moment after startup):
the `sealed` scene plays once and she stays `guarded` until Monday. The scenes are moments of the
stage they open (`SCENES`, urgent in yggdrasil/voice), so they queue behind the line speaking.

A staged entry keeps its shared fields (`voice`, `arc`) and puts the rest under `stages`, one table
per stage: in `script.lua` each stage has a `brief` (what the studio's writer is told about where
she stands, through `bond` in the studio's actions) and its own `takes`, in `voices.lua` each stage
has its own written lines. `staged(entry, stage)` flattens an entry to one stage, so the voice, the
studio, the prune, `:checkhealth` and the specs read a stage like any other role, and
`every_stage` lists them all. Each stage is its own role in the studio (`franchise/region/stage`),
with its own fresh takes and bans. `:Approval` shows her stage, her approval and the next line.
