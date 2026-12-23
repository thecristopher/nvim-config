-- Everything Yggdrasil can do in one picker, each row with its key so the key sticks: the
-- curated entries first, then every other key in the leader map. <leader><leader> or ? on the
-- HUD opens it.
local actions = require("yggdrasil.palette.actions")

local M = {}

-- every row lines its name, description and key up in columns, so the keys read as one list
local function formatter(widths)
  return function(item, picker)
    local cells = vim.api.nvim_win_get_width(picker.list.win.win)
    local name, desc = actions.columns(widths, cells)
    local row = {
      { item.entry.icon .. " ", "SnacksPickerIcon" },
      { actions.fit(item.entry.name, name), "SnacksPickerFile" },
    }
    if desc > 0 then
      table.insert(row, { "  " .. actions.fit(item.entry.desc, desc), "SnacksPickerComment" })
    end
    table.insert(row, { "  " .. (item.entry.key or ""), "SnacksPickerSpecial" })
    return row
  end
end

local function layout(widths, atlas)
  local function offset()
    local columns = vim.o.columns
    if not atlas or columns < 76 then
      return 0
    end
    local sheet = math.min(columns - 4, 156)
    return math.floor((columns - sheet) / 2)
      + math.min(34, math.floor(sheet * 0.29), sheet - 56)
      + 4
  end
  local function width()
    return math.max(
      1,
      math.min(actions.window_width(widths, vim.o.columns), vim.o.columns - offset() - 4)
    )
  end
  return {
    preset = "select",
    config = function(opts)
      local framed = require("yggdrasil.chrome.picker").frame(opts)
      local box = framed.layout
      box.min_width, box.width = 1, width
      box.col = function()
        return math.floor((vim.o.columns + offset() - width() - 2) / 2)
      end
      return framed
    end,
  }
end

local function run(entry)
  if entry.feed then
    -- "m" lets the mapping remap, so toggles, handlers and calls all run the way the key does
    return vim.api.nvim_feedkeys(vim.keycode(entry.feed), "m", false)
  end
  if actions.wants_args(entry) then
    return vim.api.nvim_feedkeys(":" .. entry.cmd, "n", false)
  end
  vim.cmd(entry.cmd)
end

---Opens the palette.
---@param atlas? boolean
function M.open(atlas)
  local leader = require("yggdrasil.leader.actions")
  local entries = actions.with_bindings(actions.ENTRIES, leader.BINDINGS, leader.group_of)
  local widths = actions.column_widths(entries)
  local items = vim.tbl_map(function(entry)
    return { text = actions.search_text(entry), entry = entry }
  end, entries)

  require("yggdrasil.sound").play_first({ "hud_menu", "hud_open" })
  Snacks.picker({
    -- the picker layout already frames every title in the skin's ornaments
    title = require("yggdrasil.franchise").current().words.arts,
    items = items,
    format = formatter(widths),
    layout = layout(widths, atlas == true),
    on_show = function(picker)
      require("yggdrasil.chrome.surface").focus(picker.list.win.win)
    end,
    on_close = function()
      if atlas == true then
        require("yggdrasil.hud.life").pulse_selection(true)
      end
    end,
    confirm = function(picker, item)
      picker:close()
      if item then
        vim.schedule(function()
          run(item.entry)
        end)
      end
    end,
  })
end

return M
