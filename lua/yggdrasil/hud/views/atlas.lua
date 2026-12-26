-- A single sheet. All dimensions, including the gaps, are terminal cells.
local hud = require("yggdrasil.hud.actions")
local parts = require("yggdrasil.hud.views.parts")
local fit = require("yggdrasil.ui.text").fit
local M = {}
local size = vim.api.nvim_strwidth
local surface = require("yggdrasil.hud.actions.surface")
local function line(text, hl)
  return { { text, hl } }
end
local function fill(row, width, hl)
  local out = hud.pad_chunks(row, width)
  for _, ch in ipairs(out) do
    ch.bg = hl
  end
  return out
end
local function split(left, right, width)
  return vim.list_extend(hud.pad_chunks(left, width - hud.width(right)), right)
end
-- a list's own name and where you are in it. The tab over the main list already names it, so that one
-- keeps only the count
local function label(name, tail, width)
  if not name then
    return {
      { ("─"):rep(math.max(0, width - size(tail) - 1)) .. " ", "YggHudRule" },
      { tail, "YggHudKey" },
    }
  end
  local title = fit(vim.fn.toupper(name), width - size(tail) - 6)
  return {
    { "◆ ", "YggHudTitle" },
    { title, "YggHudName" },
    { " " .. ("─"):rep(math.max(0, width - size(title) - size(tail) - 4)) .. " ", "YggHudRule" },
    { tail, "YggHudKey" },
  }
end

-- the world's name in the title screen's block letters, packed two scanlines to a cell
local function logo(name)
  local font = require("yggdrasil.title.actions")
  local rows, count = {}, #name
  for y = 1, font.HEIGHT, 2 do
    local letters = {}
    for i = 1, count do
      local shape = font.FONT[name:sub(i, i)] or font.GAP
      local top, base = vim.fn.split(shape[y], "\\zs"), vim.fn.split(shape[y + 1] or "", "\\zs")
      local pixels = {}
      for x = 1, #top do
        local bits = (top[x] == "█" and 1 or 0) + (base[x] == "█" and 2 or 0)
        pixels[x] = ({ [0] = " ", "▀", "▄", "█" })[bits]
      end
      -- the light starts at the middle letter and leaves through both ends
      local distance = math.min(4, math.floor(math.abs(i - (count + 1) / 2)))
      local text = table.concat(pixels) .. (i < count and " " or "")
      letters[i] = { text, "YggHudMarquee" .. distance }
    end
    rows[#rows + 1] = letters
  end
  return rows
end

-- where you are and when: the project with its branch, or what waits across projects, and the date.
-- The list of changed files under the tabs keeps its own count
local function facts(m, space)
  local status = m.status
  local state = m.overview or status.branch and (" " .. status.branch) or ""
  return {
    date = (space < 29 and m.date_short) or m.date or "",
    place = status.project or "",
    state = state,
  }
end

-- the room the facts keep beside the logo
local FACTS = 20

local function header(m, w)
  local name = (m.area or m.hub or "Yggdrasil"):upper()
  local rows = logo(name)
  local letters = hud.width(rows[1])
  if w - letters - 3 < FACTS then
    letters = size(name)
    rows = { line(name, "YggHudMarquee0"), {}, {} }
  end
  local space = math.max(0, w - letters - 3)
  local at = facts(m, space)
  local meta = {
    line(fit(at.date, space), "YggHudDim"),
    line(fit(at.place, space), "YggHudName"),
    line(fit(at.state, space), "YggHudKey"),
  }
  for i, text in ipairs(rows) do
    rows[i] = split(text, meta[i], w)
  end
  return rows
end

-- what the companion says, for the worlds where she has no portrait to stand beside
local function spoken(m)
  return not m.face and (m.reaction or m.message) or ""
end

-- the scene carries the name and the date, so one line of facts is left
local function heading(m, w)
  local at = facts(m, w)
  local place = fit(at.place, math.floor(w * 0.4))
  local left = {}
  if place ~= "" then
    left = { { place, "YggHudName" }, { "   " } }
  end
  table.insert(left, { fit(at.state, w - hud.width(left)), "YggHudKey" })
  local rows = { hud.center(left, w) }
  if not m.face then
    table.insert(rows, 1, hud.center(line(fit(spoken(m), w), "YggHudSection"), w))
  end
  return rows
end

-- the cells of every tab: what its name needs, the open one wider with what is left over
local function rail_widths(needs, open, w)
  local total = 0
  for _, need in ipairs(needs) do
    total = total + need
  end
  if total > w then
    return vim.tbl_map(function(need)
      return math.floor(need * w / total)
    end, needs)
  end
  local share = math.floor((w - total) / (#needs + 1))
  local widths = vim.tbl_map(function(need)
    return need + share
  end, needs)
  widths[open] = (widths[open] or 0) + w - total - share * #needs
  return widths
end

-- every tab says its name, and gives its icon up before the name when the row is tight
local function rail(m, w)
  local function texts(with_icon)
    return vim.tbl_map(function(tab)
      local icon = with_icon and tab.icon and vim.trim(tab.icon) .. " " or ""
      return icon .. tab.title
    end, m.tabs)
  end
  local function needs(names)
    return vim.tbl_map(function(name)
      return size(name) + 3
    end, names)
  end
  local names = texts(true)
  local wanted = 0
  for _, need in ipairs(needs(names)) do
    wanted = wanted + need
  end
  if wanted > w then
    names = texts(false)
  end
  local row, widths = {}, rail_widths(needs(names), m.tab, w)
  for i, name in ipairs(names) do
    local active, len = m.tab == i, widths[i]
    local chunks =
      hud.center(line(fit(name, len - 2), active and "YggHudActive" or "YggHudTab"), len - 1)
    local tab = hud.pad_chunks(chunks, len - 1)
    if active then
      for _, ch in ipairs(tab) do
        ch[2] = "YggHudActive"
      end
    end
    tab[1].hit = { tab = i, width = len - 1 }
    vim.list_extend(row, tab)
    table.insert(row, { " " })
  end
  return hud.pad_chunks(row, w)
end

local function entry(item, active, w)
  -- nothing to count is no count at all
  local count = item.count ~= 0 and item.count or nil
  local tail = tostring(item.badge or item.git_code or item.key or count or "")
  if count and item.key then
    tail = tostring(count) .. "   " .. tail
  end
  tail = fit(tail, math.min(9, w - 12))
  if item.ticket and w >= size(item.ticket) + 17 then
    tail = item.ticket .. "  " .. (item.key or "")
  end
  local prefix = active and "▎ " or "  "
  local icon = fit(vim.trim(item.git_code and "›" or item.icon or "·"), 2)
  local name = fit(item.name or item.slot or "", w - 8 - size(tail))
  local row = {
    { prefix, "YggHudTitle" },
    { hud.pad(icon, 3), item.icon_hl or "YggHudKey", spot = active and "cursor" or nil },
    { name, active and "YggHudName" or "YggHudDesc" },
  }
  local badge = item.badge_hl or "YggHudKey"
  if item.git_code then
    local code = item.git_code:sub(1, 1)
    badge = ({
      A = "YggHudFine",
      M = "YggHudCaution",
      D = "YggHudDanger",
      U = "YggHudDanger",
      ["?"] = "YggHudDim",
    })[code] or badge
  end
  row = split(row, line(tail .. " ", badge), w)
  return active and fill(row, w, "YggHudSlotSel") or row
end

local function list(m, grids, focus, title, items, w, h)
  local idx = m.cursor[focus] or 1
  local offset = hud.scroll(idx - 1, h, math.min(m.offset[focus] or 0, math.max(0, #items - h)))
  grids[focus] = { count = #items, columns = 1, offset = offset, cursor_row = idx - 1 }
  local rows = { label(title, #items > 0 and (idx .. " / " .. #items) or "0", w) }
  if focus == "items" then
    rows[1][1].spot = "fallback"
  end
  for i = 1, h do
    local item = items[offset + i]
    local row = {}
    if item then
      row = entry(item, m.focus == focus and idx == offset + i, w)
      row[1].hit = { focus = focus, index = offset + i, width = w }
    elseif i == 1 then
      row = line(fit(parts.word(m, focus == "chest" and "no_sites" or "empty"), w), "YggHudDim")
    end
    table.insert(rows, row)
  end
  return rows
end

-- the changed files take what the main list leaves, and never less than a glance
local function files_room(changed, left)
  return math.min(math.max(1, changed), math.max(3, math.min(8, left)))
end

-- the main list's share of the width beside the projects, and the least it keeps when a long project
-- name asks for more room
local MAIN = { share = 0.64, least = 0.52 }
-- what an entry takes besides its name: the marker, the icon, the counts and the key
local ENTRY = 17

local function main_width(chest, room)
  local longest = 0
  for _, item in ipairs(chest.items) do
    longest = math.max(longest, size(item.name or item.slot or ""))
  end
  local wanted = room - longest - ENTRY
  return math.max(math.floor(room * MAIN.least), math.min(math.floor(room * MAIN.share), wanted))
end

local function categories(tab, width, selected)
  local row = {}
  local cell = math.floor(width / #tab.categories)
  local compact = false
  for _, item in ipairs(tab.categories) do
    if size(item.icon .. " " .. item.name .. item.badge) + 3 > cell then
      compact = true
      break
    end
  end
  local chosen = selected and selected.filter or tab.active_filter
  for i, item in ipairs(tab.categories) do
    local active = item.name == chosen
    local title = item.icon .. " " .. (compact and item.short or item.name)
    if cell < 10 then
      title = item.short
    end
    local caption = fit(title, cell - size(item.badge) - 2) .. " " .. item.badge
    local gap = i < #tab.categories and 1 or 0
    local label_width = cell - gap
    local chunks =
      hud.center(line(caption, active and "YggHudFilterSel" or item.icon_hl), label_width)
    local block = fill(chunks, label_width, active and "YggHudFilterSel" or "YggHudPanel")
    block[1].hit = { filter = item.name, width = label_width }
    vim.list_extend(row, block)
    table.insert(row, { (" "):rep(gap) })
  end
  return hud.center(row, width)
end

local function next_action(item)
  if not item then
    return "F  Choose a category"
  end
  if item.filter then
    return "Enter  Show " .. item.name .. "    0  All"
  end
  if item.next_step then
    return "Enter  " .. item.next_step
  end
  if item.repo then
    return "Enter  Open " .. item.name
  end
  if item.use then
    return "Enter  " .. (item.name or "Open selection")
  end
  return "F  Filters    0  All"
end

local function guidance(tab, item, w)
  local hint = next_action(item)
  local note = ""
  for _, category in ipairs(tab.categories) do
    if category.badge == "?" or category.badge:find("+", 1, true) then
      note = "? unavailable   + partial"
      break
    end
  end
  if size(hint .. note) + 14 > w then
    note = ""
  end
  local left = { { "  NEXT   ", "YggHudTitle" }, { fit(hint, w - 12), "YggHudName" } }
  return fill(split(left, line(note .. "  ", "YggHudCount"), w), w, "YggHudPanel")
end

local function pane(m, w, h, grids)
  local tab = m.tabs[m.tab]
  local count = math.max(#tab.items, m.chest and #m.chest.items or 0)
  local details = h >= 19 and 4 or 3
  local guide = tab.categories and h >= 13 and not m.menu
  local roomy = tab.categories and h >= 18
  local extra = (guide and 1 or 0) + (roomy and 2 or 0)
  local files = m.overview and 0 or files_room(#(m.quest or {}), h - details - 5 - count - extra)
  local slots = math.min(math.max(3, count), h - files - details - 5 - extra)
  local out = { rail(m, w) }
  if roomy then
    table.insert(out, {})
  end
  table.insert(out, tab.categories and categories(tab, w, m.selected) or {})
  if roomy then
    table.insert(out, {})
  end
  local left = m.chest and main_width(m.chest, w - 3) or w
  local lists = list(m, grids, "items", tab.heading, tab.items, left, slots)
  if m.chest then
    local room = w - left - 3
    local projects = list(m, grids, "chest", m.chest.title, m.chest.items, room, slots)
    lists = hud.beside(lists, left, projects, 3)
  end
  vim.list_extend(out, lists)
  local selected = m.selected
  local desc = selected and selected.desc
  local lines = hud.wrap_rows(desc or "", w - 6, details - 2)
  table.insert(out, {})
  if guide then
    table.insert(out, guidance(tab, selected, w))
  end
  if m.menu then
    local top = { { "  " } }
    for i, opt in ipairs(m.menu.entries) do
      table.insert(top, {
        " " .. opt.label .. " ",
        i == m.menu.index and "YggHudActive" or opt.enabled and "YggHudName" or "YggHudDim",
      })
    end
    table.insert(out, fill(top, w, "YggHudPanel"))
  end
  for i = 1, details - 2 do
    table.insert(
      out,
      fill(line("  " .. fit(lines[i] or "", w - 4), "YggHudDesc"), w, "YggHudPanel")
    )
  end
  table.insert(out, {})
  if m.overview then
    return out
  end
  local remaining = h - #out - 1
  local quest = m.quest or {}
  local q = list(m, grids, "quest", parts.word(m, "quest"), quest, w, math.max(1, remaining))
  if #quest == 0 then
    q[2] = line(
      fit(
        m.status.last_run
          or (
            m.status.project
              and (m.status.changes and "Working tree clean" or "Reading working tree…")
            or "No project open"
          ),
        w
      ),
      "YggHudSection"
    )
  end
  vim.list_extend(out, q)
  return out
end

-- the rows the sheet keeps for itself, and the ones the tree needs over it: from `named` on it also
-- carries the name on the water and the sheet drops its own logo
-- `share` is the part of a tall window the lists get
local SHEET = { min = 23, max = 40, share = 0.58, logo = 3, width = 156 }
local SCENE = { min = 10, named = 17, max = 44 }

-- how the window is shared between the tree's scene and the sheet under it
local function share(height)
  local free = height
    - 1
    - math.max(SHEET.min, math.min(SHEET.max, math.floor(height * SHEET.share)))
  if free >= SCENE.named then
    return math.min(free, SCENE.max), true
  end
  free = free - SHEET.logo
  return free >= SCENE.min and free or 0, false
end

-- blank rows the living tree is drawn on, the first one marks the spot
local function clearing(width, height)
  local rows = {}
  for i = 1, height do
    rows[i] = { { (" "):rep(width), spot = i == 1 and "tree" or nil } }
  end
  return rows
end

local function companion(m, w, h, planted)
  local rows, grove = {}, nil
  local portrait = m.face and hud.portrait_fit(w, h - 8, 6, 2)
  if portrait then
    for i = 1, portrait.height do
      rows[i] = {
        { (" "):rep(math.floor((w - portrait.width) / 2)) },
        {
          "",
          spot = i == 1 and "face" or nil,
        },
      }
    end
  elseif planted and h >= 18 and w >= 24 then
    grove = { width = w, height = math.min(h - 8, 16) }
    vim.list_extend(rows, clearing(w, grove.height))
  end
  local function center(text, hl)
    table.insert(rows, hud.center(line(fit(text, w), hl), w))
  end
  table.insert(rows, {})
  center(parts.champion_name(m.character or m.hub or "Yggdrasil", w), "YggHudTitle")
  local stage = ({ guarded = 1, thawing = 2, turned = 3, devoted = 4 })[m.bond]
  if stage then
    local lights = {}
    for i = 1, 4 do
      table.insert(
        lights,
        { i <= stage and "◆" or "◇", i <= stage and "YggHudKey" or "YggHudDim" }
      )
      if i < 4 then
        table.insert(lights, { " " })
      end
    end
    table.insert(rows, hud.center(lights, w))
  end
  local room = math.min(3, h - #rows - 1)
  if room > 0 then
    table.insert(rows, {})
    for _, text in ipairs(hud.wrap_rows(m.reaction or m.message or "", w, room)) do
      center(text, "YggHudDesc")
    end
  end
  -- A longer line should never move or restart the image renderer.
  local height = (portrait or grove or { height = 0 }).height + 8
  local column = {}
  for _ = 1, math.max(0, math.floor((h - height) / 2)) do
    table.insert(column, {})
  end
  return vim.list_extend(column, rows), portrait, grove
end

function M.render(m)
  local w = math.min(m.width - 4, SHEET.width)
  local roof, named = share(m.height)
  local h = m.height - roof - 1
  if roof == 0 then
    h = math.min(h, SHEET.max)
  end
  local rows = named and heading(m, w) or header(m, w)
  table.insert(rows, {})
  local grids = {}
  local player = parts.player(m.music, w)
  local body = h - #rows - 2 - (player and 1 or 0)
  local avatar, grove
  if named and not m.face then
    vim.list_extend(rows, pane(m, w, body, grids))
  else
    local pw = math.min(34, math.floor(w * 0.29), w - 56)
    local left
    left, avatar, grove = companion(m, pw, body, roof == 0)
    vim.list_extend(rows, hud.beside(left, pw, pane(m, w - pw - 4, body, grids), 4))
  end
  if player then
    table.insert(rows, player)
  end
  table.insert(rows, surface.fade_rule(w, "both"))
  local hints = hud.hint_chunks(
    parts.hints(
      m,
      { { "⏎", "use" }, { "K", "check" }, { "C", "combine" }, { "⇥", "tabs" }, { "q", "quit" } }
    ),
    w,
    "YggHudKey",
    "YggHudDesc"
  )
  table.insert(rows, hud.center(hints, w))
  local lines, marks, spots, hits = hud.compose(
    vim.list_extend(clearing(m.width, roof), hud.indent(rows, math.floor((m.width - w) / 2)))
  )
  local cursor = spots.cursor or spots.fallback
  local anchors = {}
  if avatar then
    anchors.face = vim.tbl_extend("force", spots.face, avatar)
  end
  if spots.tree then
    local place = roof > 0 and { width = m.width, height = roof, scene = true, named = named }
      or grove
    anchors.tree = vim.tbl_extend("force", spots.tree, place)
  end
  return {
    lines = lines,
    marks = marks,
    hits = hits,
    anchors = anchors,
    grids = grids,
    cursor = { row = cursor.row + 1, col = cursor.col },
    plan = {},
  }
end
return M
