-- :Map opens the project map in a float: every top folder is a wing and every room a box in it, red
-- while errors or TODOs hide inside, blue once cleared, the room you stand in marked. Tab steps
-- between rooms and <CR> walks into one with the file picker.
local actions = require("yggdrasil.map.actions")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_map")

local function define_highlights()
  local p = require("yggdrasil.themes").palette()
  local groups = {
    YggMapLeft = { fg = p.red },
    YggMapLeftName = { fg = p.red, bold = true },
    YggMapCleared = { fg = p.sapphire },
    YggMapClearedName = { fg = p.text, bold = true },
    YggMapHere = { fg = p.yellow },
    YggMapHereName = { fg = p.yellow, bold = true },
    YggMapPath = { fg = p.overlay1, italic = true },
    YggMapWing = { fg = p.subtext0, bold = true },
  }
  for name, attrs in pairs(groups) do
    vim.api.nvim_set_hl(0, name, attrs)
  end
end

local function open_errors()
  local errors = {}
  for _, diagnostic in ipairs(vim.diagnostic.get(nil, { severity = vim.diagnostic.severity.ERROR })) do
    local path = vim.api.nvim_buf_get_name(diagnostic.bufnr)
    errors[path] = (errors[path] or 0) + 1
  end
  return errors
end

--- Gathers the files and TODO counts of a project in the background.
---@param root string repo root
---@param done fun(survey: { files: string[], todos: table<string, integer> })
function M.survey_async(root, done)
  local background = require("yggdrasil.hud.background")
  background.git(root, { "ls-files" }, function(files)
    background.git(root, { "grep", "-I", "-c", "-E", "TODO|FIXME" }, function(lines)
      done({ files = files, todos = actions.parse_counts(table.concat(lines, "\n")) })
    end)
  end)
end

--- The rooms of a project from a survey gathered earlier, with the errors open right now.
---@param root string repo root
---@param gathered { files: string[], todos: table<string, integer> }
---@return table[]
function M.rooms_from(root, gathered)
  return actions.rooms(root, gathered.files, gathered.todos, open_errors())
end

-- the zone of the file you were in before opening the map, nil outside the project
local function here(root)
  local file = vim.api.nvim_buf_get_name(0)
  return file ~= "" and require("yggdrasil.zones.actions").zone_key(vim.fs.normalize(file), root)
    or nil
end

local function paint(buf, drawn)
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, drawn.lines)
  for _, mark in ipairs(drawn.marks) do
    vim.api.nvim_buf_set_extmark(
      buf,
      ns,
      mark.row,
      mark.col,
      { end_col = mark.end_col, hl_group = mark.group }
    )
  end
  vim.bo[buf].modifiable = false
end

-- moves the cursor onto the name of the next (or previous) room
local function step(win, drawn, direction)
  local cursor = vim.api.nvim_win_get_cursor(win)
  local current = actions.room_at(drawn.rooms, cursor[1] - 1, cursor[2])
  local index = 0
  for at, spot in ipairs(drawn.rooms) do
    if spot.key == current then
      index = at
    end
  end
  local target = drawn.rooms[(index - 1 + direction) % #drawn.rooms + 1]
  vim.api.nvim_win_set_cursor(win, { target.row + 1, target.col + 2 })
end

local function focus_room(win, drawn, key)
  for _, spot in ipairs(drawn.rooms) do
    if spot.key == key then
      vim.api.nvim_win_set_cursor(win, { spot.row + 1, spot.col + 2 })
      return
    end
  end
  step(win, drawn, 1)
end

local function open_float(rooms, root)
  local glyphs = require("yggdrasil.skin").current().tree
  local here_key = here(root)
  local function layout()
    return actions.layout(rooms, {
      width = math.max(20, vim.o.columns - 8),
      here = here_key,
      glyphs = { left = glyphs.left, cleared = glyphs.cleared },
    })
  end
  local drawn = layout()
  local function selected(win)
    local cursor = vim.api.nvim_win_get_cursor(win)
    return actions.room_at(drawn.rooms, cursor[1] - 1, cursor[2])
  end
  local function resize(win, buf)
    local key = selected(win)
    drawn = layout()
    paint(buf, drawn)
    local width = 20
    for _, line in ipairs(drawn.lines) do
      width = math.max(width, vim.api.nvim_strwidth(line))
    end
    local bounds =
      require("yggdrasil.ui.panel").geometry(vim.o.columns, vim.o.lines, width, #drawn.lines)
    vim.api.nvim_win_set_config(win, bounds)
    focus_room(win, drawn, key)
  end
  local cleared, total = actions.progress(rooms)
  local words = require("yggdrasil.franchise").current().words
  local win, buf = require("yggdrasil.ui.panel").open({
    title = ("%s · %s"):format(words.map, require("yggdrasil.themes").current().title),
    footer = ("%d of %d rooms cleared · Tab move · Enter open"):format(cleared, total),
    lines = drawn.lines,
    width = vim.o.columns - 6,
    on_resize = resize,
    keys = {
      ["<Tab>"] = function()
        step(vim.api.nvim_get_current_win(), drawn, 1)
      end,
      ["<S-Tab>"] = function()
        step(vim.api.nvim_get_current_win(), drawn, -1)
      end,
      ["<CR>"] = function(_, close)
        local key = selected(vim.api.nvim_get_current_win())
        if key then
          close()
          Snacks.picker.files({ cwd = root .. "/" .. key })
        end
      end,
    },
  })
  vim.wo[win].cursorline = false
  paint(buf, drawn)
  focus_room(win, drawn, here_key)
end

local generation = 0
--- Opens the map of the project you stand in.
function M.open()
  local root = require("yggdrasil.repos").root()
  if not root then
    return vim.notify(
      "No map here, this folder is not in a repo",
      vim.log.levels.INFO,
      { title = "Map" }
    )
  end
  generation = generation + 1
  local ticket, win, buf =
    generation, vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
  local started = vim.uv.hrtime()
  M.survey_async(root, function(gathered)
    require("yggdrasil.engine").duration("map.survey", started)
    if
      ticket ~= generation
      or win ~= vim.api.nvim_get_current_win()
      or buf ~= vim.api.nvim_get_current_buf()
      or root ~= require("yggdrasil.repos").root()
    then
      return
    end
    local rooms = M.rooms_from(root, gathered)
    if #rooms == 0 then
      return vim.notify(
        "This project has no rooms yet, only files at its root",
        vim.log.levels.INFO,
        { title = "Map" }
      )
    end
    require("yggdrasil.sound").play("map")
    require("yggdrasil.voice").say("map_opened", nil, { quiet = true })
    open_float(rooms, root)
  end)
end

function M.setup()
  define_highlights()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("yggdrasil_map", { clear = true }),
    callback = define_highlights,
  })
  vim.api.nvim_create_user_command("Map", M.open, { desc = "Open the project map" })
end

return M
