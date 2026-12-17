# Ladder

`lua/yggdrasil/ladder/`: the week's boss ladder for a region whose lore lists one (`ladders` in the
lore's `init.lua`, by region name, Shadowheart's walks Auntie Ethel, Dror Ragzlin, Balthazar,
Ketheric Thorm and Viconia DeVir, and Triss's walks Margit, Godrick the Grafted, Rennala, Morgott
and Gideon Ofnir). Monday stands on the first rung and Friday on the fifth, the weekend stays on
the last (`rung` in its actions). Today's boss is the region's boss everywhere
(`boss.region_boss`), so branch fights and merge conflicts are fought against it.

You start every day at `MAX` health (`yggdrasil_ladder.json` in state). Every moment that goes
through `voice.say` is witnessed after the week's approval:

- a failure in `HITS` (tests, CI, a wrong answer in a drill) is a blow from today's boss, harder
  each rung by `RUNG_FURY`, so Friday hits twice as hard as Monday
- a success in `HEALS` (green tests and CI, conflicts cleared, waking from rest, a felled boss, a
  shipped PR) mends you, more as the character warms to you (`CARE`, by the stage of her arc in
  [approval](approval.md))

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

The statusline shows your health beside the runes, green, peach under 60 and red under 30
(`condition`, `YggLadder*` groups), with today's deaths. `:Ladder` shows the week with today's rung
marked. `revived` is an optional moment of yggdrasil/voice (`OPTIONAL`), urgent and voiced like the
others, quiet for a character without words for it.
