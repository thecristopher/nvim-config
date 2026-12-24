-- How each world fights, by the name its `finisher` mechanic gives (see franchise/lore/<name>/universes).
-- A commit throws the move once and a PR ends the fight with it. Pure logic only.

---@class BattleMove
---@field light string the palette slot of its light
---@field behind? string the slot of what shows once the screen breaks, its light by default
---@field spots { x: number, y: number, side: integer, angle?: number }[] where a branch's commits land, in order, in
---units of the boss's figure, with the side it comes from
---@field cracks boolean whether it cracks the screen like glass
---@field flash { kick: number, shatter: number } how white the screen burns at the last blow and as it breaks
---@field cut? number the angle of its last blow, for a move that leaves cuts
---@field clash? string face shown opposite the boss before the final stroke
---@field sweep? fun(scene: BattleScene, age: number, swing: number): fun(along: number): number, number
---@field dusk? number the light left on everything right before the last blow
---@field arm fun(scene: BattleScene, blow: table): number, number where a commit's lines gather, columns and doubled rows
---@field charge fun(layer: OpeningCanvas, scene: BattleScene, blow: table, full: number, elapsed: number) what they gather into, full from 0 to 1
---@field blow fun(layer: OpeningCanvas, scene: BattleScene, blow: table, age: number) one blow, age in ms from when it lands, negative before
---@field scar? fun(layer: OpeningCanvas, scene: BattleScene, mark: BattleMark) what a blow leaves besides the cracks
---@field final fun(layer: OpeningCanvas, scene: BattleScene, age: number, swing: number) the last blow, swing is how long it takes to arrive
---@field wave? fun(scene: BattleScene, x: number, y: number, seconds: number): number, number, number, number, number
---@field scatter fun(scene: BattleScene, cells: table, seconds: number, left: number): table<integer, table> the screen coming apart, left is its light
---@field backlight fun(scene: BattleScene, power: number, elapsed: number): fun(column: integer, line: integer): number

---@class BattleMark
---@field x number columns
---@field y number doubled rows
---@field reach number doubled rows it spreads
---@field angle? number
---@field last? boolean the one that ends the fight

---@type table<string, BattleMove>
return {
  fists = require("yggdrasil.cinema.actions.moves.fists"),
  moonlight = require("yggdrasil.cinema.actions.moves.moonlight"),
  soulsword = require("yggdrasil.cinema.actions.moves.soulsword"),
}
