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
local function label(name, tail, width)
  local title = fit(vim.fn.toupper(name), width - size(tail) - 6)
  return {
    { "◆ ", "YggHudTitle" },
    { title, "YggHudName" },
    { " " .. ("─"):rep(math.max(0, width - size(title) - size(tail) - 4)) .. " ", "YggHudRule" },
    { tail, "YggHudKey" },
  }
end

-- Five-pixel lettering, packed two scanlines to a cell.
local glyphs = {
  Y = { 17, 17, 10, 4, 4 },
  G = { 15, 16, 23, 17, 15 },
  D = { 30, 17, 17, 17, 30 },
  R = { 30, 17, 30, 18, 17 },
  A = { 14, 17, 31, 17, 17 },
  S = { 15, 16, 14, 1, 30 },
  I = { 31, 4, 4, 4, 31 },
  L = { 16, 16, 16, 16, 31 },
}
local logo = {}
for y = 1, 5, 2 do
  local letters = {}
  for letter in ("YGGDRASIL"):gmatch(".") do
    local pixels = ""
    local g = glyphs[letter]
    for x = 4, 0, -1 do
      local top = math.floor(g[y] / 2 ^ x) % 2
      local base = math.floor((g[y + 1] or 0) / 2 ^ x) % 2
      pixels = pixels .. ({ " ", "▀", "▄", "█" })[1 + top + 2 * base]
    end
    local i = #letters + 1
    table.insert(letters, { pixels .. (i < 9 and " " or ""), "YggHudMarquee" .. math.abs(i - 5) })
  end
  table.insert(logo, letters)
end

local function header(m, w)
  local status = m.status
  local changes = status.changes
  local info = status.project
      and (not changes and "…" or #changes == 0 and "clean" or #changes .. " changed")
    or ""
  local space = w - 56
  local meta = {
    line(fit((space < 29 and m.date_short) or m.date or "", space), "YggHudDim"),
    line(fit(status.project or m.area or "Neovim", space), "YggHudName"),
    line(
      fit(status.branch and (" " .. status.branch .. "   " .. info) or info, space),
      "YggHudKey"
    ),
  }
  local rows = {}
  local heading = m.command_center
      and {
        line("YGGDRASIL", "YggHudDim"),
        line("COMMAND CENTER", "YggHudTitle"),
        line("Workspace · Activity · Tools", "YggHudKey"),
      }
    or logo
  for i, text in ipairs(heading) do
    rows[i] = split(text, meta[i], w)
  end
  return rows
end

local function rail(m, w)
  local row = {}
  local n = math.max(2, #m.tabs)
  local tail = ("%02d / %02d"):format(m.tab, n)
  local space = w - size(tail) - 1
  local available = space - (n - 1) * 5
  local active_width = math.min(available, math.max(12, math.floor(space / n) + 5))
  local other = math.floor((space - active_width) / (n - 1))
  for i, t in ipairs(m.tabs) do
    local active = m.tab == i
    local prefix = t.icon and vim.trim(t.icon) or tostring(i)
    local len = active and active_width or other
    local text = active and size(t.title) + 4 <= len and prefix .. " " .. t.title or prefix
    local chunks =
      hud.center(line(fit(text, len - 2), active and "YggHudActive" or "YggHudTab"), len - 1)
    local tab = hud.pad_chunks(chunks, len - 1)
    if active then
      for _, ch in ipairs(tab) do
        ch[2] = "YggHudActive"
      end
    end
    vim.list_extend(row, tab)
    table.insert(row, { " " })
  end
  return split(row, line(tail, "YggHudDim"), w)
end

local function entry(item, active, w)
  local tail = tostring(item.git_code or item.key or item.count or "")
  if item.count and item.key then
    tail = tostring(item.count) .. "   " .. tail
  end
  tail = fit(tail, math.min(9, w - 12))
  local prefix = active and "▎ " or "  "
  local icon = fit(vim.trim(item.git_code and "›" or item.icon or "·"), 2)
  local name = fit(item.name or item.slot or "", w - 8 - size(tail))
  local row = {
    { prefix, "YggHudTitle" },
    { hud.pad(icon, 3), item.icon_hl or "YggHudKey", spot = active and "cursor" or nil },
    { name, active and "YggHudName" or "YggHudDesc" },
  }
  local badge = "YggHudKey"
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
    elseif i == 1 then
      row = line(fit(parts.word(m, focus == "chest" and "no_sites" or "empty"), w), "YggHudDim")
    end
    table.insert(rows, row)
  end
  return rows
end

local function pane(m, w, h, grids)
  local tab = m.tabs[m.tab]
  local count = math.max(#tab.items, m.chest and #m.chest.items or 0)
  local details = h >= 19 and 4 or 3
  local files = math.max(2, math.min(8, math.floor(h / 4)))
  local slots = math.min(math.max(3, count), h - files - details - 5)
  local out = { rail(m, w), {} }
  local left = m.chest and math.floor((w - 3) / 2) or w
  local lists = list(m, grids, "items", tab.title, tab.items, left, slots)
  if m.chest then
    local room = w - left - 3
    local projects = list(m, grids, "chest", m.chest.title, m.chest.items, room, slots)
    lists = hud.beside(lists, left, projects, 3)
  end
  vim.list_extend(out, lists)
  local selected = m.selected
  local desc = selected and selected.desc or m.message
  local lines = hud.wrap_rows(desc or "", w - 6, details - 2)
  table.insert(out, {})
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

local sky = {
  "     ✧          ·       ",
  "  ·       ▄██▄       ✦  ",
  "         ██████         ",
  "    ✦    ▀████▀    ·    ",
  "     ╱╲    ▀▀   ╱╲      ",
  "  ╱╲╱  ╲  ╱╲   ╱  ╲╱╲   ",
  " ╱      ╲╱  ╲╱╲      ╲  ",
  "▂▃▅▆▇▅▃▂▁▂▃▅▇██▆▅▃▂▁▂▃▅▆",
}
local function companion(m, w, h)
  local rows = {}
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
  elseif h >= 14 and w >= 24 then
    for _, art in ipairs(sky) do
      table.insert(rows, hud.center(line(art, "YggHudCrestBase"), w))
    end
  end
  local function center(text, hl)
    table.insert(rows, hud.center(line(fit(text, w), hl), w))
  end
  table.insert(rows, {})
  center(parts.champion_name(m.character or m.hub or "Yggdrasil", w), "YggHudTitle")
  center(m.area or "", "YggHudSection")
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
  local height = (portrait and portrait.height or (w >= 24 and #sky or 0)) + 8
  local column = {}
  for _ = 1, math.max(0, math.floor((h - height) / 2)) do
    table.insert(column, {})
  end
  return vim.list_extend(column, rows), portrait
end

function M.render(m)
  local w = math.min(m.width - 4, 126)
  local h = math.min(m.height - 1, 33)
  local rows = header(m, w)
  table.insert(rows, {})
  local grids = {}
  local player = parts.player(m.music, w)
  local body = h - 6 - (player and 1 or 0)
  local pw = math.min(34, math.floor(w * 0.29), w - 56)
  local left, avatar = companion(m, pw, body)
  local main = pane(m, w - pw - 4, body, grids)
  vim.list_extend(rows, hud.beside(left, pw, main, 4))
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
  local lines, marks, spots = hud.compose(hud.indent(rows, math.floor((m.width - w) / 2)))
  local cursor = spots.cursor or spots.fallback
  local anchors = {}
  if avatar then
    anchors.face = vim.tbl_extend("force", spots.face, avatar)
  end
  return {
    lines = lines,
    marks = marks,
    anchors = anchors,
    grids = grids,
    cursor = { row = cursor.row + 1, col = cursor.col },
    plan = {},
  }
end
return M
