-- What a key heard through vim.on_key was, for the scenes any key ends: the terminal reports the mouse
-- as keys too, and with mousemoveevent every small move of it is one more. Pure logic only.
local M = {}

--- What someone did to send a key: a "key" of the keyboard, a "click" of a mouse button or the
--- "mouse" doing anything else (moving, dragging, scrolling, letting go).
---@param typed string the key as typed, through keytrans, empty when a mapping or a plugin sent it
---@return "key"|"click"|"mouse"|nil kind nil when nobody typed it
function M.kind(typed)
  if typed == "" then
    return nil
  end
  if typed:find("^<.*Mouse>$") then
    return "click"
  end
  local moved = typed:find("^<.*MouseMove>")
    or typed:find("^<.*ScrollWheel")
    or typed:find("^<.*Drag>")
    or typed:find("^<.*Release>")
  return moved and "mouse" or "key"
end

--- Tells whether a key was pressed on the keyboard.
---@param typed string|nil the raw key vim.on_key hands over as typed
---@return boolean
function M.pressed(typed)
  return M.kind(vim.fn.keytrans(typed or "")) == "key"
end

return M
