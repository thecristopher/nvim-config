--- Fits Studio controls and portrait placements to the available terminal cells.
local M = {}
local api = vim.api
local fit = require("yggdrasil.ui.text").fit
local player = require("yggdrasil.voice.motion.player")
local highlights = api.nvim_create_namespace("YggCompanionStudio")
local main, small = "companion_studio", "companion_studio_editor"

--- Chooses a side by side layout when both previews fit.
---@param columns integer
---@param rows integer
---@return table
function M.layout(columns, rows)
  local wide = columns >= 62
  local room = columns - 4 - (wide and 34 or 0)
  local height = math.min(26, math.floor(room / 2), rows - 9)
  local width = wide and height * 2 + 34 or math.max(32, height * 2)
  return { height = height, width = width, wide = wide }
end

local function write(s, row, lines)
  vim.bo[s.buf].modifiable = true
  api.nvim_buf_set_lines(s.buf, row, row + #lines, false, lines)
  vim.bo[s.buf].modifiable = false
end

local function sidebar(s)
  local lines = vim.fn["repeat"]({ "" }, s.height)
  if s.wide or s.compact then
    for i, face in ipairs(s.spec.faces) do
      local mark = face == s.face and "› " or "  "
      lines[i] = ("%s%-12s %d/7"):format(mark, fit(face, 12), s.sheets[face].count)
    end
    local row = 10
    local left = lines[row]
    lines[row] = left .. (" "):rep(s.width - 13 - vim.fn.strdisplaywidth(left)) .. "Editor 14×7"
  end
  return lines
end

local function highlight(s)
  api.nvim_buf_clear_namespace(s.buf, highlights, 0, -1)
  local function accent(row, group)
    api.nvim_buf_set_extmark(s.buf, highlights, row, 0, {
      end_row = row + 1,
      hl_group = group,
    })
  end
  if s.wide or s.compact then
    accent(vim.fn.index(s.spec.faces, s.face), "Title")
  end
  accent(s.height, "Special")
end

--- Removes both placements, including all prepared poses.
function M.close()
  player.close(main)
  player.close(small)
end

--- Shows the current sheet at its review and editor sizes.
---@param s table
---@param target table
---@param drawable boolean
function M.show(s, target, drawable)
  local lines = sidebar(s)
  local title = (" %s · %s · %s"):format(s.spec.name, s.outfit, s.face)
  if s.wide then
    title = title .. ("   %s · %d/7"):format(s.label, s.sheets[s.face].count)
  elseif s.outfit == "classic" then
    title = (" %s · %s · %d/7"):format(s.spec.name, s.face, s.sheets[s.face].count)
  end
  table.insert(lines, fit(title, s.width))
  table.insert(lines, "")
  table.insert(
    lines,
    s.wide and " j/k face   h/l cast   Space pause   [ ] step   +/- speed"
      or " j/k face  h/l cast  v view  [ ]"
  )
  table.insert(
    lines,
    s.wide and " s save  f fail  p pass m commit  r restart  o outfit"
      or " s save  f fail  p pass m commit"
  )
  write(s, 0, lines)
  highlight(s)
  if not drawable then
    return M.close()
  end
  local opts = { sheet = target, manual = true }
  local z = api.nvim_win_get_config(s.win).zindex + 2
  local size = s.height * 2
  if s.wide or not s.compact then
    local col = s.wide and 19 or (s.width - size) / 2
    player.show(
      s.win,
      target.file,
      { row = 0, col = col, width = size, height = s.height, zindex = z },
      main,
      opts
    )
  else
    player.close(main)
  end
  if s.wide or s.compact then
    player.show(
      s.win,
      target.file,
      { row = 1, col = s.width - 14, width = 14, height = 7, zindex = z },
      small,
      opts
    )
  else
    player.close(small)
  end
end

--- Updates both images and only the playback line when a hold changes.
---@param s table
---@param pose string
---@param index integer
---@param count integer
---@param ms integer
function M.render(s, pose, index, count, ms)
  if not api.nvim_win_is_valid(s.win) then
    return
  end
  player.seek(main, pose)
  player.seek(small, pose)
  local mode = s.clock.paused and "Paused" or s.event or "Loop"
  local text = ("%s  %d/%d %s %dms  %gx"):format(mode, index, count, pose, ms, s.clock.speed)
  if not s.wide then
    text = ("%s %d/%d %s %dms %gx"):format(mode, index, count, pose, ms, s.clock.speed)
  end
  if count == 1 then
    text = s.label .. " · " .. s.sheets[s.face].count .. "/7"
  end
  write(s, s.height + 1, { fit((s.wide and " " or "") .. text, s.width) })
end

return M
