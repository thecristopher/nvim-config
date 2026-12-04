-- lualine loads themes with dofile on every ColorScheme, so this always matches the region
local themes = require("yggdrasil.themes")
return require("yggdrasil.themes.actions").lualine_theme(themes.palette())
