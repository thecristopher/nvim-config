-- The numbers a menu shows choose: pressing 2 takes the second option instead of searching for a 2.
local M = {}

-- with more options than keys a number may be the start of a longer one, so it is typed
M.MAX = 9

--- Whether a number chooses, or is typed because a search already began or no option has it.
---@param number integer
---@param count integer options in the menu
---@param typed string what the search has
---@return boolean
function M.takes(number, count, typed)
  return typed == "" and count <= M.MAX and number <= count
end

local function press(picker, number)
  local input = picker.input.win
  if not M.takes(number, #picker.finder.items, input:text():gsub("\n", "")) then
    return vim.api.nvim_feedkeys(tostring(number), "n", false)
  end
  for index, item in ipairs(picker:items()) do
    if item.idx == number then
      picker.list:view(index)
      return picker:action("confirm")
    end
  end
end

--- The options every vim.ui.select menu opens with.
---@return table
function M.source()
  local source = { actions = {}, win = { input = { keys = {} } } }
  for number = 1, M.MAX do
    local name = "ygg_choose_" .. number
    source.actions[name] = function(picker)
      press(picker, number)
    end
    source.win.input.keys[tostring(number)] = { name, mode = { "i", "n" } }
  end
  return source
end

return M
