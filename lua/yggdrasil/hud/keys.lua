-- The keys every HUD offers: what each does, its icon, and the short name its slot prints.
local M = {}

local function words()
  return require("yggdrasil.franchise").current().words
end

--- Returns every HUD key, offered or not: icon, key, what it does, the short name its slot
--- prints, when it is not the HUD's use sound the sound it plays, and when it is not always offered
--- whether it is now.
---@return table[]
function M.every()
  return {
    {
      icon = "󰍉 ",
      key = "f",
      desc = "Find File",
      action = function()
        Snacks.picker.files()
      end,
      slot = "Files",
    },
    {
      icon = "󰊄 ",
      key = "g",
      desc = "Live Grep",
      action = function()
        Snacks.picker.grep()
      end,
      slot = "Grep",
    },
    {
      icon = "󰋚 ",
      key = "r",
      desc = "Recent Files",
      action = function()
        Snacks.picker.recent()
      end,
      slot = "Recent",
    },
    {
      icon = "󰊢 ",
      key = "p",
      desc = words().sites,
      action = function()
        require("yggdrasil.repos").pick()
      end,
      slot = words().sites,
    },
    {
      icon = "󰉋 ",
      key = "e",
      desc = "Explorer",
      action = ":Neotree toggle",
      slot = "Explorer",
    },
    {
      icon = "󰝰 ",
      key = "o",
      desc = "Open Folder",
      sound = "files",
      action = function()
        require("yggdrasil.repos").open_folder()
      end,
      slot = "Folder",
    },
    {
      icon = "󰝒 ",
      key = "n",
      desc = "New File",
      action = ":ene | startinsert",
      slot = "New",
    },
    {
      icon = "󰆔 ",
      key = "s",
      desc = "Restore Session",
      action = function()
        require("persistence").load()
      end,
      slot = "Session",
    },
    {
      icon = "󰏘 ",
      key = "t",
      desc = words().choose_region,
      action = function()
        require("yggdrasil.themes").pick()
      end,
      slot = "Region",
    },
    {
      icon = "󰹉 ",
      key = "i",
      desc = "Choose Photo",
      action = function()
        require("yggdrasil.hud.photos").pick()
      end,
      slot = "Photo",
      available = function()
        return require("yggdrasil.hud.actions").has_other_looks(
          require("yggdrasil.themes").current()
        )
      end,
    },
    {
      icon = "󰖔 ",
      key = "D",
      desc = "Daylight",
      action = function()
        require("yggdrasil.themes").pick_daylight()
      end,
      slot = "Daylight",
      available = function()
        return require("yggdrasil.themes").daylight_on()
      end,
    },
    {
      icon = "󰒓 ",
      key = "c",
      desc = "Config",
      action = function()
        Snacks.picker.files({ cwd = vim.fn.stdpath("config") })
      end,
      slot = "Config",
    },
    {
      icon = "󰑮 ",
      key = "b",
      desc = require("yggdrasil.franchise").current().coach.training,
      action = function()
        require("back-to-basics").lesson()
      end,
      slot = "Training",
      -- the day left to train reads in the description, and the icon calls out while it waits
      status = function()
        return require("yggdrasil.btb").day()
      end,
    },
    {
      icon = "󰃭 ",
      key = "d",
      desc = "Desk",
      action = function()
        require("yggdrasil.desk").open()
      end,
      slot = "Desk",
    },
    { icon = "󰒲 ", key = "L", desc = "Lazy", action = ":Lazy", slot = "Lazy" },
    { icon = "󰏗 ", key = "m", desc = "Mason", action = ":Mason", slot = "Mason" },
    { icon = "󰐥 ", key = "q", desc = "Quit", action = ":qa", slot = "Quit" },
    {
      icon = "󰕰 ",
      key = "a",
      desc = "Project Map",
      action = function()
        require("yggdrasil.map").open()
      end,
      slot = "Map",
    },
  }
end

--- Returns the HUD keys offered right now, the ones with nothing to do left out.
---@return table[]
function M.keys()
  return require("yggdrasil.hud.actions").offered(M.every())
end

return M
