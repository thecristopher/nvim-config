# Franchise

Franchise: `lua/yggdrasil/franchise/` picks the world the whole config speaks, rotating one per week
(Elden Ring, Resident Evil, Elizabeth), so there is time to live in each world and polish it.
The week starts on Monday (`week_of` and `of_the_week` in its actions, `M.week()` gives the key the
franchise and the region are saved under). `:Franchise` or `<leader>jf` switches until the week ends,
`vim.g.yggdrasil_franchise` pins one. `vim.g.yggdrasil_rotation` (a list of `franchise/region`, like
`{ "elizabeth/moonrise_towers", "elizabeth/limgrave" }`) hands each week to the next turn of the list
(`rotation_of_the_week`), franchise and region together, so a few characters take turns for good. A
pick with `:Franchise` or `:Region` still wins for its week. A lore with `opt_in = true` (Elizabeth's) only plays where
`vim.g.yggdrasil_opt_in` names it, set in `lua/yggdrasil/options_local.lua`, a git ignored file
`yggdrasil/options` loads and the `claude/*.lua` entry points read too. `names()` in
`yggdrasil/franchise/actions` is what this machine plays, `all_names()` every folder, for checkhealth and
the specs. Each franchise is a lore folder in `lua/yggdrasil/franchise/lore/<name>/`, discovered on its
own (no list to register it in): `regions.lua` with the palettes, `skin.lua` with how components
look, `lines.lua` with what the helpers and the HUD say, and `init.lua` with bosses, weather,
banners, hub messages, message templates, landmarks, places, item categories and words. Modules read
`require("yggdrasil.franchise").current()` instead of keeping their own copies, so never hard code
franchise text in a module. `mechanics` in each lore picks the version a module plays (`travel` fog,
door, curtain or shutter, `boss` duel, stalker or scene, `status` grace, ecg, heartbeat or
lightmeter, `rest` embers,
typewriter or golden_hour, `ranking`, and for Claude's panel `summon` sign, radio or clapper, `context` estus, typewriter or reel, `aura` breath, ecg or stage_lights), read it with `require("yggdrasil.franchise").mechanic(name)`.
`ladders` gives a region a week of bosses that rise in difficulty ([ladder](ladder.md)). `currency`, `merchant` and `banner_styles` (per kind overrides like the dripping death) live there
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
