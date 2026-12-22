-- The bosses as they rise behind the page when a commit hits them or a PR fells them
-- (yggdrasil/cinema/battle), by the name they have in `bosses` and `ladders`, a file per world. A figure
-- stands 100 units tall with its middle at 0, its parts go from the back to the front and its colors mix
-- two slots of the palette, so any world can light it. The blows land between -20 and 20 across and 30
-- and 65 down, so that is where its body goes. `shadow` stands in for the ones not drawn yet.
local figures = {
  shadow = {
    colors = { cloak = { "surface2", "overlay1", 0.35 }, eye = { "red", "text", 0.25 } },
    parts = {
      {
        path = "M -9 14 Q -30 26 -34 52 Q -38 80 -46 100 L 46 100 Q 38 80 34 52 Q 30 26 9 14 Q 0 8 -9 14",
        tone = "cloak",
        fill = 0.3,
        edge = 0.7,
        light = 0.45,
      },
      {
        path = "M -11 22 Q -12 6 0 3 Q 12 6 11 22 Q 8 34 0 36 Q -8 34 -11 22",
        tone = "cloak",
        fill = 0.1,
        edge = 0.9,
        light = 0.4,
      },
    },
    eyes = { { x = -4.5, y = 20 }, { x = 4.5, y = 20 } },
  },
}

for _, world in ipairs({ "limgrave", "shadowfell", "limbo" }) do
  local drawn = require("yggdrasil.franchise.lore.elizabeth.figures." .. world)
  figures = vim.tbl_extend("error", figures, drawn)
end

return figures
