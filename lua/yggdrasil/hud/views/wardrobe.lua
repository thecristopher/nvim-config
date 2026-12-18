-- Elizabeth's dressing room, with her as the star: her whole figure in a vanity mirror ringed
-- with hearts on the left, as tall as the screen allows, over a dressing table with the role's name
-- and her signature under it. Beside
-- her the marquee sign, the clothes rail the tabs hang from as tags, the rack of the tab's pieces
-- with a close up of the selected one under a soft spotlight, and the stages with the call sheet of
-- the quest you left open (scene, cast, location and call time). Everything sits centered on screen
-- at any size. Pure: model in, rows out.
local hud = require("yggdrasil.hud.actions")
local surface = require("yggdrasil.hud.actions.surface")
local ambient = require("yggdrasil.hud.actions.ambient")
local parts = require("yggdrasil.hud.views.parts")

local M = {}

M.MARGIN = 2
M.GAP = 3
M.TAB_WIDTH = { min = 4, max = 6 }
-- the narrowest each column may get beside the mirror, and the widest it ever grows
M.RACK_WIDTH = { min = 22, max = 44 }
M.STAGE_WIDTH = { min = 26, max = 50 }
-- she is the star: her photo stands as tall as the rows the mirror leaves, up to max
M.PORTRAIT = { min = 4, max = 60 }
-- the mirror stands on the left while its photo is at least this share of the tallest one any
-- shape allows, otherwise it stands above everything
M.LEFT_SHARE = 0.85
-- the hearts ring the portrait: a heart and a space on each side, a row of hearts above and below
M.MIRROR_COLS = 4
M.MIRROR_ROWS = 2
-- under the mirror: the dressing table, the character's name, the signature of who plays her and
-- the stage
M.NAME_ROWS = 4
M.QUEST_CHANGE_ROWS = 3
-- above the columns the sign, a gap, the rail and its tags and a gap; under them a gap and the hints
M.TOP_ROWS = 7
M.BOTTOM_ROWS = 2
-- the close up card holds the piece's name and two lines about it
M.CLOSE_UP_ROWS = 3
-- the columns grow no taller than this, so a tall mirror is flanked by cabinets, not empty towers
M.SIDE_MAX = 22
-- the marker, key, icon and gap before a piece's name
M.ROW_PREFIX = 7
-- the narrowest a column of changed files reads well at
M.CHANGE_COLUMN = 30
-- the view shows whole figures, so the HUD hands it a region's figure when there is one
M.SHOWS_FIGURES = true

-- md-heart, the light that chases around the mirror and the sign
M.HEART = "\u{F02D1}"

-- sizes -----------------------------------------------------------------------------------

local function fixed_rows()
  return M.TOP_ROWS + M.BOTTOM_ROWS
end

-- the rack's frame and the close up card
local function rack_rows_for(side)
  return side - 2 - (M.CLOSE_UP_ROWS + 2)
end

-- the call sheet's head: scene, cast, location and call, one row each
M.SHEET_ROWS = 4
-- the labels of the call sheet line up their values after this many cells
M.SHEET_LABEL = 10

-- the stages' frame and the call sheet: its top edge, its head, the last file, the changes and its
-- bottom edge
local function stage_rows_for(side, quest_rows)
  return side - 2 - (2 + M.SHEET_ROWS + quest_rows + 1)
end

-- the shortest columns that still show three pieces and two stages
local function side_min(quest_rows)
  local rack = 3 + 2 + M.CLOSE_UP_ROWS + 2
  local stages = 2 + 2 + 2 + M.SHEET_ROWS + quest_rows + 1
  return math.max(rack, stages)
end

-- the hearts need one on both corners, so the mirror is always an odd number of cells wide
local function mirror_width(portrait)
  local width = portrait.width + M.MIRROR_COLS
  return width % 2 == 0 and width + 1 or width
end

local function mirror_height(portrait)
  return portrait.height + M.MIRROR_ROWS + M.NAME_ROWS
end

local function body_width(rack, stage)
  return rack + M.GAP + stage
end

-- the rack and the stages share the width the mirror leaves, the stages taking a little more
local function column_widths(space)
  local rack = hud.clamp(math.floor((space - M.GAP) * 0.45), M.RACK_WIDTH.min, M.RACK_WIDTH.max)
  local stage = hud.clamp(space - M.GAP - rack, M.STAGE_WIDTH.min, M.STAGE_WIDTH.max)
  return rack, stage
end

-- the cells and rows a shape leaves the portrait: on the left as tall as the screen, or above
-- everything
local function mirror_room(shape, inner, room, quest_rows)
  local ring = M.MIRROR_ROWS + M.NAME_ROWS
  -- one more cell for the padding an even width gets
  local cols = M.MIRROR_COLS + 1
  if shape == "left" then
    local columns = body_width(M.RACK_WIDTH.min, M.STAGE_WIDTH.min)
    return inner - columns - M.GAP - cols, room - ring
  end
  return inner - cols, room - fixed_rows() - side_min(quest_rows) - 1 - ring
end

local function fit_portrait(model, shape, inner, room, quest_rows)
  if not model.portrait then
    return nil
  end
  local width, height = mirror_room(shape, inner, room, quest_rows)
  local ratio = model.figure and hud.FIGURE_RATIO or nil
  return hud.portrait_fit(width, math.min(height, M.PORTRAIT.max), M.PORTRAIT.min, ratio)
end

-- how tall both columns stand: what the room leaves, up to SIDE_MAX
local function side_for(shape, portrait, room, quest_rows)
  local low = side_min(quest_rows)
  local above = shape == "above" and mirror_height(portrait) + 1 or 0
  return hud.clamp(room - fixed_rows() - above, low, M.SIDE_MAX)
end

-- the tags share the rail, narrower when there are many tabs on a narrow rack
local function tab_width(model, width)
  local tabs = math.max(1, #(model.tabs or {}))
  return hud.clamp(math.floor((width - 4) / tabs), M.TAB_WIDTH.min, M.TAB_WIDTH.max)
end

local function shape_plan(model, shape)
  local inner = model.width - 2 * M.MARGIN
  local room = model.height - 2 - parts.FOOTER_ROWS
  -- the call sheet's changes are the first rows to go on a short screen
  local quest_rows = room - fixed_rows() >= side_min(M.QUEST_CHANGE_ROWS) + 2
      and M.QUEST_CHANGE_ROWS
    or 0
  local portrait = fit_portrait(model, shape, inner, room, quest_rows)
  local placed = portrait and shape or "none"
  local mirror = portrait and mirror_width(portrait) or 0
  local space = placed == "left" and inner - mirror - M.GAP or inner
  local rack, stage = column_widths(space)
  local width = body_width(rack, stage)
  local stage_width = width + (placed == "left" and mirror + M.GAP or 0)
  local side = side_for(placed, portrait, room, quest_rows)
  return {
    shape = placed,
    portrait = portrait,
    stacked = placed == "above",
    mirror_width = mirror,
    rack_width = rack,
    stages_width = stage,
    tab_width = tab_width(model, width),
    side_rows = side,
    rack_rows = rack_rows_for(side),
    stage_rows = stage_rows_for(side, quest_rows),
    quest_rows = quest_rows,
    body_width = width,
    stage_width = stage_width,
    indent = math.max(0, math.floor((model.width - stage_width) / 2)),
  }
end

-- every way the dressing room can stand, the one it is known for first
local SHAPES = { "left", "above" }

--- Decides how big everything is for a window. She is the star: the mirror stands on the left
--- as tall as the screen allows as long as its photo is at least LEFT_SHARE of the tallest one,
--- otherwise the shape where it stands tallest wins.
---@param model table needs width, height and portrait, figure when the image is a whole figure
---@return table plan { shape, portrait?, stacked, mirror_width, rack_width, stages_width, tab_width, side_rows, rack_rows, stage_rows, quest_rows, body_width, stage_width, indent }
function M.plan(model)
  local plans = vim.tbl_map(function(shape)
    return shape_plan(model, shape)
  end, SHAPES)
  local left, best = plans[1], hud.biggest_portrait(plans) or plans[1]
  local tallest = best.portrait and best.portrait.height or 0
  if left.portrait and left.portrait.height >= tallest * M.LEFT_SHARE then
    return left
  end
  return best
end

-- frames ----------------------------------------------------------------------------------

local function frame_hl(focused)
  return focused and "YggHudFrameSel" or "YggHudFrame"
end

-- the top edge with its title on the left and a note on the right, like how many pieces it holds
local function top_edge(title, note, width, focused)
  local label = " " .. hud.fit_name(title, width - 8) .. " "
  local tail = (note and note ~= "") and (" " .. note .. " ") or ""
  local fill = width - 4 - vim.api.nvim_strwidth(label) - vim.api.nvim_strwidth(tail)
  return {
    { "╭─", frame_hl(focused) },
    { label, focused and "YggHudTitle" or "YggHudLabel" },
    { ("─"):rep(math.max(0, fill)), frame_hl(focused) },
    { tail, "YggHudCount" },
    { "─╮", frame_hl(focused) },
  }
end

local function bottom_edge(note, width, focused)
  local tail = (note and note ~= "") and (" " .. note .. " ") or ""
  return {
    {
      "╰" .. ("─"):rep(math.max(0, width - 3 - vim.api.nvim_strwidth(tail))),
      frame_hl(focused),
    },
    { tail, "YggHudDim" },
    { "─╯", frame_hl(focused) },
  }
end

-- one row inside a frame on the panel's tone, cut or padded to the frame's inner width
local function framed(chunks, width, focused)
  local inner = width - 4
  local body = { { " " } }
  vim.list_extend(body, hud.pad_chunks(hud.clip(chunks, inner), inner))
  table.insert(body, { " " })
  local row = { { "│", frame_hl(focused) } }
  vim.list_extend(row, surface.fill(body, width - 2, "YggHudPanel"))
  table.insert(row, { "│", frame_hl(focused) })
  return row
end

-- the rack and the stages ------------------------------------------------------------------

-- one name column for a whole list, so every branch starts at the same cell: as wide as the
-- longest name, since a name always shows whole before any branch does
local function name_column(items, width)
  local longest = 0
  for _, item in ipairs(items) do
    longest = math.max(longest, vim.api.nvim_strwidth(item.slot or item.name))
  end
  return math.min(longest + 1, width)
end

local function label_chunks(item, width, selected, bg, name_width)
  local name_hl = selected and "YggHudBanner" or "YggHudName"
  local label = item.slot or item.name
  if not item.branch then
    return { { hud.pad(hud.fit_name(label, width), width), name_hl, bg = bg } }
  end
  name_width = math.min(name_width or (vim.api.nvim_strwidth(label) + 1), width)
  -- the branch shows where it breaks, or not at all
  local branch = hud.fit_words(item.branch, width - name_width - 1)
  return {
    { hud.pad(hud.fit_name(label, name_width), name_width), name_hl, bg = bg },
    { hud.pad(branch and (" " .. branch) or "", width - name_width), "YggHudDesc", bg = bg },
  }
end

-- the spotlight: the selected piece in full light, the ones beside it in its spill
local function spot_bg(selected, near)
  if selected then
    return "YggHudSlotSel"
  end
  return near and "YggHudSpotNear" or nil
end

local function list_row(item, selected, width, near, name_width)
  local bg = spot_bg(selected, near)
  local count = item.count and tostring(item.count) or ""
  local row = {
    { selected and "▸ " or "  ", "YggHudFrameSel", bg = bg },
    { hud.pad(item.key or "", 2), "YggHudKey", bg = bg },
    {
      hud.pad(vim.trim(item.icon or "·"), 2),
      item.icon_hl or "YggHudIcon",
      bg = bg,
      spot = selected and "cursor" or nil,
    },
    { " ", bg = bg },
  }
  -- the count steps aside before the name would be cut
  local label = item.slot or item.name
  if count ~= "" and vim.api.nvim_strwidth(label) > width - M.ROW_PREFIX - #count - 1 then
    count = ""
  end
  local label_width = width - M.ROW_PREFIX - (count == "" and 0 or #count + 1)
  local label_column = name_width and math.min(name_width, label_width) or nil
  vim.list_extend(row, label_chunks(item, label_width, selected, bg, label_column))
  if count ~= "" then
    table.insert(row, { " ", bg = bg })
    table.insert(row, { count, "YggHudCount", bg = bg })
  end
  return row
end

local function list_line(list, index, cursor, focused)
  local item = list.items[index]
  if item then
    local near = focused and math.abs(index - cursor) == 1
    local width = list.width - 4
    local names = name_column(list.items, width - M.ROW_PREFIX)
    return list_row(item, focused and index == cursor, width, near, names)
  end
  -- an empty list says so across its first rows, whole or not at all
  local empty = hud.wrap_whole(list.empty, list.width - 4, list.rows) or {}
  if #list.items == 0 and empty[index] then
    return { { empty[index], "YggHudDim" } }
  end
  return {}
end

---@param list { focus: string, title: string, items: table[], width: integer, rows: integer, empty: string }
local function list_box(model, list)
  local cursor = model.cursor[list.focus] or 1
  local offset = hud.scroll(cursor - 1, list.rows, model.offset[list.focus] or 0)
  local focused = model.focus == list.focus
  local count = #list.items > 0 and tostring(#list.items) or ""
  local title = top_edge(list.title, count, list.width, focused)
  if list.focus == "items" then
    title[2].spot = "fallback"
  end
  local rows = { title }
  for index = offset + 1, offset + list.rows do
    table.insert(rows, framed(list_line(list, index, cursor, focused), list.width, focused))
  end
  local below = #list.items - offset - list.rows
  table.insert(rows, bottom_edge(below > 0 and ("▼ " .. below) or "", list.width, focused))
  return rows, { columns = 1, count = #list.items, offset = offset, cursor_row = cursor - 1 }
end

local function close_up(model, width)
  local item = parts.selected(model)
  local lines = hud.reveal(
    item and hud.wrap_rows(item.desc or "", width - 4, M.CLOSE_UP_ROWS - 1) or {},
    model.typed
  )
  local rows = { top_edge(model.examine or "Close up", nil, width, false) }
  local name = item and hud.fit_name(item.name, width - 4) or ""
  -- the piece's category on a pill at the right, when the name leaves it room
  local category = item
      and item.category
      and surface.pill(item.category, "YggHudCategoryPill", "YggHudCategoryEdge")
    or {}
  table.insert(
    rows,
    framed(hud.corner({ { name, "YggHudName" } }, category, width - 4), width, false)
  )
  for index = 1, M.CLOSE_UP_ROWS - 1 do
    table.insert(rows, framed({ { lines[index] or "", "YggHudDesc" } }, width, false))
  end
  table.insert(rows, bottom_edge("", width, false))
  return rows
end

-- what the call sheet calls each of its lines, in the world's words
local SHEET_LABELS = { scene = "SCENE", cast = "CAST", location = "LOCATION", call = "CALL" }

local function sheet_label(model, key)
  return ((model.hud or {}).stats or {})[key] or SHEET_LABELS[key]
end

-- a line of the call sheet: its label and the first of the value's forms that fits whole, a name
-- cut where it breaks as the last resort
local function sheet_line(model, key, forms, hl, width)
  local room = width - M.SHEET_LABEL
  local value = hud.first_fit(forms, room) or hud.fit_name(forms[1] or "·", room)
  return {
    { hud.pad(sheet_label(model, key), M.SHEET_LABEL), "YggHudDim" },
    { value, hl },
  }
end

-- the call time: when the session started and how much changed since, shortening to the time
-- alone before it would ever be cut
local function call_times(model)
  local status = model.status or {}
  local count = status.changes and #status.changes or nil
  local tally = count == nil and "counting…" or count == 0 and "clean" or (count .. " changed")
  if not model.session_start then
    return { tally }
  end
  return {
    ("since %s  ·  %s"):format(model.session_start, tally),
    "since " .. model.session_start,
    model.session_start,
  }
end

-- the call sheet's head: the scene is the branch, the cast the region's character, the location
-- the project and the call when the session began
local function sheet_head(model, width)
  local status = model.status or {}
  if not status.project then
    local rows = {}
    for _, line in ipairs(hud.wrap_whole(parts.word(model, "no_quest"), width, M.SHEET_ROWS) or {}) do
      table.insert(rows, { { line, "YggHudDim" } })
    end
    while #rows < M.SHEET_ROWS do
      table.insert(rows, {})
    end
    return rows
  end
  local cast = model.character or status.character or "·"
  return {
    sheet_line(model, "scene", { status.branch or "·" }, "YggHudBanner", width),
    sheet_line(model, "cast", { cast, cast:match("^%S+") }, "YggHudName", width),
    sheet_line(model, "location", { status.project }, "YggHudName", width),
    sheet_line(model, "call", call_times(model), "YggHudCount", width),
  }
end

local function sheet_last(model, width)
  local status = model.status or {}
  if not status.last_file then
    return {}
  end
  local selected = parts.quest_selection(model)
  local bg = selected and "YggHudSlotSel" or nil
  return {
    { selected and "▸ " or "  ", "YggHudFrameSel" },
    { "󰘍 last  ", "YggHudDim", bg = bg, spot = selected and "cursor" or nil },
    {
      hud.fit_name(status.last_file, width - 10),
      selected and "YggHudBanner" or "YggHudName",
      bg = bg,
    },
  }
end

-- the quest you left open, framed like a call sheet: the head, the last file and the changes
local function call_sheet(model, plan, width)
  local focused = model.focus == "quest"
  local inner = width - 4
  local quest = parts.word(model, "quest")
  local label = focused and quest .. " ▼" or quest .. "  j"
  local rows = { top_edge(label, nil, width, focused) }
  for _, line in ipairs(sheet_head(model, inner)) do
    table.insert(rows, framed(line, width, focused))
  end
  table.insert(rows, framed(sheet_last(model, inner), width, focused))
  -- a card narrower than two readable paths lists the changed files in one column
  local change_columns = inner - 4 >= 2 * M.CHANGE_COLUMN and 2 or 1
  local _, change = parts.quest_selection(model)
  local changes = parts.changes(
    (model.status or {}).changes or {},
    inner - 2,
    plan.quest_rows,
    change,
    change_columns
  )
  for index = 1, plan.quest_rows do
    table.insert(rows, framed(hud.indent({ changes[index] or {} }, 2)[1], width, focused))
  end
  table.insert(rows, bottom_edge("", width, focused))
  return rows
end

local function columns(model, plan)
  local rack, rack_grid = list_box(model, {
    focus = "items",
    title = model.tabs[model.tab].title,
    items = model.tabs[model.tab].items,
    width = plan.rack_width,
    rows = plan.rack_rows,
    empty = parts.word(model, "empty"),
  })
  vim.list_extend(rack, close_up(model, plan.rack_width))
  local stages, stage_grid = list_box(model, {
    focus = "chest",
    title = model.chest.title,
    items = model.chest.items,
    width = plan.stages_width,
    rows = plan.stage_rows,
    empty = parts.word(model, "no_sites"),
  })
  vim.list_extend(stages, call_sheet(model, plan, plan.stages_width))
  return rack, stages, { items = rack_grid, chest = stage_grid }
end

-- the mirror ------------------------------------------------------------------------------

local function heart_row(width)
  local hearts = vim.fn.strcharpart((M.HEART .. " "):rep(math.ceil(width / 2)), 0, width)
  return { { hearts, "YggHudHeart" } }
end

local function mirror(model, plan)
  local portrait, width = plan.portrait, plan.mirror_width
  local right_pad = width - portrait.width - M.MIRROR_COLS
  local rows = { heart_row(width) }
  for row = 1, portrait.height do
    -- every other row carries a heart, so the sides read as a ring and not as a wall
    local heart = row % 2 == 0 and M.HEART or " "
    table.insert(rows, {
      { heart, "YggHudHeart" },
      { " " },
      { "", spot = row == 1 and "portrait" or nil },
      { (" "):rep(portrait.width + 1 + right_pad) },
      { heart, "YggHudHeart" },
    })
  end
  table.insert(rows, heart_row(width))
  table.insert(rows, { { ("▀"):rep(width), "YggHudDesk" } })
  table.insert(
    rows,
    hud.center({ { parts.champion_name(model.character or "", width), "YggHudTitle" } }, width)
  )
  -- signed under the photo by the one wearing the costume, in her handwriting
  table.insert(rows, parts.whole_line(model.signature, "YggSignature", width))
  table.insert(rows, parts.whole_line(model.area, "YggHudSection", width))
  return rows
end

-- the sign and the rail ------------------------------------------------------------------

-- a row of the marquee's bulbs, numbered around the sign so their light chases all the way round
local function bulb_row(count, first, step)
  local row = {}
  for place = 0, count - 1 do
    local index = first + place * step
    table.insert(row, { place > 0 and " " or "" })
    table.insert(row, { ambient.BULB, ambient.bulb_group(index) })
  end
  return row
end

-- the marquee: the hub's name between hearts, framed by bulbs that take turns lighting up
local function sign(model, width)
  local hub = require("yggdrasil.banner.actions").spaced(model.hub or "")
  local hearts = vim.trim((M.HEART .. " "):rep(3))
  local inner = vim.api.nvim_strwidth(hub) + 2 * vim.api.nvim_strwidth(hearts) + 8
  -- a bulb on both corners needs an odd width
  local extra = (inner + 2) % 2 == 0 and 1 or 0
  local per_row = (inner + 2 + extra + 1) / 2
  local right, left = per_row + 1, 2 * per_row + 2
  local rows = {
    bulb_row(per_row, 1, 1),
    {
      { ambient.BULB, ambient.bulb_group(left) },
      { " " },
      { hearts, "YggHudHeart" },
      { "   " .. hub .. "   " .. (" "):rep(extra), "YggHudTitle" },
      { hearts, "YggHudHeart" },
      { " " },
      { ambient.BULB, ambient.bulb_group(right) },
    },
    bulb_row(per_row, 2 * per_row + 1, -1),
  }
  return vim.tbl_map(function(row)
    return hud.center(row, width)
  end, rows)
end

-- the tabs hang from a rail as tags, the active one from a heavier hook
local function rail(model, width, tag_width)
  local half = math.floor(tag_width / 2)
  local rail_row = { { "╓─", "YggHudRule" } }
  local tags = { { "  " } }
  for index, tab in ipairs(model.tabs) do
    local active = index == model.tab
    table.insert(rail_row, {
      ("─"):rep(half) .. (active and "┳" or "┬") .. ("─"):rep(tag_width - half - 1),
      active and "YggHudRuleSel" or "YggHudRule",
    })
    table.insert(tags, { (" "):rep(half - 1) })
    table.insert(tags, {
      (active and "┗" or "╰") .. hud.pad(vim.trim(tab.icon), 1) .. (active and "┛" or "╯"),
      active and "YggHudTabSel" or "YggHudTab",
    })
    table.insert(tags, { (" "):rep(tag_width - half - 2) })
  end
  local used = 2 + #model.tabs * tag_width
  table.insert(rail_row, { ("─"):rep(math.max(0, width - used - 1)) .. "╖", "YggHudRule" })
  -- which tab out of how many, when the rail has room left for it
  local position = ("%d / %d"):format(model.tab, #model.tabs)
  if width - used >= #position + 2 then
    table.insert(tags, { (" "):rep(width - used - #position - 1) })
    table.insert(tags, { position, "YggHudDim" })
  end
  return { rail_row, tags }
end

local function hint_row(model, width)
  -- most important first, a narrow screen drops them from the end
  local hints =
    hud.hint_chunks(parts.hints(model, parts.USE_HINTS), width, "YggHudKey", "YggHudHint")
  return hud.center(hints, width)
end

-- the sign over the rail over both columns, with the mirror beside or above them
local function body(model, plan)
  local width = plan.body_width
  local rows = sign(model, width)
  table.insert(rows, {})
  vim.list_extend(rows, rail(model, width, plan.tab_width))
  table.insert(rows, {})
  local rack, stages, grids = columns(model, plan)
  vim.list_extend(rows, hud.beside(rack, plan.rack_width, stages, M.GAP))
  table.insert(rows, {})
  table.insert(rows, hint_row(model, width))
  return rows, grids
end

-- the mirror on the left of the whole body, or above it on a narrow screen
local function place_mirror(model, plan, rows)
  if plan.shape == "above" then
    local left = math.floor((plan.body_width - plan.mirror_width) / 2)
    local placed = hud.indent(mirror(model, plan), left)
    table.insert(placed, {})
    return vim.list_extend(placed, rows)
  end
  if plan.shape == "left" then
    local column = mirror(model, plan)
    local height = math.max(#column, #rows)
    return hud.beside(
      hud.middle(column, height),
      plan.mirror_width,
      hud.middle(rows, height),
      M.GAP
    )
  end
  return rows
end

--- Lays out the whole dressing room for a model.
---@param model table HUD state: tabs, tab, focus, cursor, offset, chest, status, message, width, height
---@return table view { lines, marks, cursor, grids, anchors, plan }
function M.render(model)
  local plan = M.plan(model)
  local rows, grids = body(model, plan)
  grids.quest = {
    columns = 1,
    count = parts.quest_count(model.status or {}, plan.quest_rows),
    offset = 0,
    cursor_row = (model.cursor.quest or 1) - 1,
  }
  rows = place_mirror(model, plan, rows)
  vim.list_extend(rows, parts.footer(model, plan.stage_width))
  local lines, marks, spots = hud.compose(hud.indent(rows, plan.indent))
  local cursor = spots.cursor or spots.fallback
  local anchors = {}
  if plan.portrait and spots.portrait then
    anchors.portrait = vim.tbl_extend("force", spots.portrait, plan.portrait)
  end
  return {
    lines = lines,
    marks = marks,
    grids = grids,
    anchors = anchors,
    plan = plan,
    cursor = { row = cursor.row + 1, col = cursor.col },
  }
end

return M
