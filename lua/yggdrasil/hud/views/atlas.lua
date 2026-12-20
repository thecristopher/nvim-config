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
    table.insert(letters, pixels)
  end
  table.insert(logo, table.concat(letters, " "))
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
  for i, text in ipairs(logo) do
    rows[i] =
      split(line(text, ({ "YggHudCrest", "YggHudTitle", "YggHudCrestBase" })[i]), meta[i], w)
  end
  -- Center a small constellation between the crest and the project block.
  local room = w
    - size(logo[1])
    - math.max(hud.width(meta[1]), hud.width(meta[2]), hud.width(meta[3]))
  if room >= 29 then
    local group = m.condition and "YggHudLamp" or m.bond and "YggHudBulb" or nil
    for i, text in ipairs({
      "·      ˚      ·",
      "✧ ── ◇ ── ✧",
      "·      ˚      ·",
    }) do
      local center = hud.center(
        line(text, group == "YggHudBulb" and group .. i or group or "YggHudCrestBase"),
        room
      )
      local crest = { rows[i][1] }
      rows[i] = split(vim.list_extend(crest, center), meta[i], w)
    end
  end
  return rows
end

local function vitals(m, w)
  local run = m.session or {}
  local stats = {
    { "◷", math.floor((run.seconds or 0) / 60) .. " min" },
    { "󰆓", tostring(run.saves or 0) .. " saves" },
    { "󰁨", tostring(run.fixes or 0) .. " fixes" },
  }
  if m.condition then
    table.insert(stats, { "♥", m.condition.word })
  elseif m.status.purse and m.status.purse ~= "" then
    table.insert(stats, { "✧", m.status.purse })
  end
  local row = {}
  for _, stat in ipairs(stats) do
    local text = " " .. stat[2] .. "    "
    if hud.width(row) + size(text) + 2 > w then
      break
    end
    table.insert(row, { stat[1], "YggHudTitle" })
    table.insert(row, { text, "YggHudDesc" })
  end
  return row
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
    local text = active and prefix .. " " .. t.title or prefix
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
    if #m.chest.items == 0 and slots >= 3 then
      projects[3] = vitals(m, room)
      if m.status.last_run then
        projects[4] = line(fit(m.status.last_run, room), "YggHudDim")
      end
    end
    lists = hud.beside(lists, left, projects, 3)
  end
  vim.list_extend(out, lists)
  local selected = m.selected
  local title = selected and selected.name or tab.title
  local desc = selected and selected.desc or m.message
  local lines = hud.reveal(hud.wrap_rows(desc or "", w - 6, details - 2), m.typed)
  table.insert(out, {})
  local top = { { "  ❖  ", "YggHudTitle" }, { fit(title, w - 7), "YggHudName" } }
  if m.menu then
    top = { { "  " } }
    for i, opt in ipairs(m.menu.entries) do
      table.insert(top, {
        " " .. opt.label .. " ",
        i == m.menu.index and "YggHudActive" or opt.enabled and "YggHudName" or "YggHudDim",
      })
    end
  end
  table.insert(out, fill(top, w, "YggHudPanel"))
  for i = 1, details - 2 do
    table.insert(
      out,
      fill(line("  " .. fit(lines[i] or "", w - 4), "YggHudDesc"), w, "YggHudPanel")
    )
  end
  table.insert(out, {})
  local remaining = h - #out - 1
  local quest = m.quest or {}
  if remaining > 5 and #quest < remaining - 3 and m.shortcuts and #m.shortcuts > 0 then
    local short = {}
    for _, item in ipairs(m.shortcuts) do
      if not item.key then
        break
      end
      local name = " " .. (item.slot or item.name) .. "   "
      if hud.width(short) + size(name) + 3 > w then
        break
      end
      table.insert(short, { " " .. item.key .. " ", "YggHudChip" })
      table.insert(short, { name, "YggHudDesc" })
    end
    table.insert(out, short)
    table.insert(out, {})
    remaining = remaining - 2
  end
  if remaining - #quest >= 3 and not (m.chest and #m.chest.items == 0) then
    table.insert(out, vitals(m, w))
    table.insert(out, {})
    remaining = remaining - 2
  end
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
local function gallery(m, w, h)
  local rows = {}
  local picture = m.portrait
    and hud.portrait_fit(w - 4, h - 5, 6, m.figure and hud.FIGURE_RATIO or hud.PORTRAIT_RATIO)
  local top = picture and 2 + math.floor((h - 5 - picture.height) / 2)
  local half = math.floor((w - 3) / 2)
  local edge = ("─"):rep(half - 3) .. "╴◇ ✦ ◇╶" .. ("─"):rep(w - half - 6)
  rows[1] = line("╭" .. edge .. "╮", "YggHudCrestBase")
  for i = 2, h - 4 do
    local mid = {}
    if picture and i == top then
      mid = { { (" "):rep(math.floor((w - 2 - picture.width) / 2)) }, { "", spot = "portrait" } }
    elseif not picture then
      local art = sky[i - math.floor((h - 5 - #sky) / 2) - 1]
      if art then
        mid = hud.center(line(fit(art, w - 2), "YggHudTitle"), w - 2)
      end
    end
    local distance = math.abs(math.floor((h - 3) / 2) - i)
    local glyph = ({ [0] = "✦", [1] = "◇", [2] = "┊" })[distance] or "│"
    local color = distance <= 2 and "YggHudCrest" or "YggHudRule"
    local row = { { glyph, color } }
    vim.list_extend(row, hud.pad_chunks(mid, w - 2))
    table.insert(row, { glyph, color })
    rows[i] = row
  end
  rows[h - 3] = line("╰" .. edge .. "╯", "YggHudCrestBase")
  rows[h - 2] =
    hud.center(line(parts.champion_name(m.character or m.hub or "Yggdrasil", w), "YggHudTitle"), w)
  rows[h - 1] = hud.center(line(fit(m.area or "", w), "YggHudSection"), w)
  if m.signature and m.signature ~= "" and size(m.signature) <= w then
    rows[h] = hud.center(line(m.signature, "YggSignature"), w)
  else
    rows[h] = {}
  end
  return rows, picture
end

function M.render(m)
  local w = math.min(m.width - 4, 150)
  local h = math.min(m.height - 1, 43)
  local wide = w >= 96 and h >= 26
  local pw = wide and math.min(math.floor(w * 0.32), math.floor((h - 10) * 1.65), w - 61) or 0
  local right = w - (wide and pw + 4 or 0)
  local rows = header(m, w)
  table.insert(rows, {})
  local grids = {}
  local body = h - 7
  local face = m.face and body >= 20 and math.min(8, math.floor(body / 4)) or 0
  local main = pane(m, right, body - (face > 0 and face + 1 or 0), grids)
  local avatar
  if face > 0 then
    avatar = { width = face * 2, height = face }
    local space = right - avatar.width - 3
    local lines = hud.wrap_rows(m.reaction or m.message or "", space - 2, face - 4)
    table.insert(main, surface.fade_rule(right, "out"))
    local bond = ({ guarded = 1, thawing = 2, turned = 3, devoted = 4 })[m.bond]
    for i = 1, face do
      local row = { { (" "):rep(avatar.width + 3), spot = i == 1 and "face" or nil } }
      if i == 2 then
        table.insert(
          row,
          { fit((m.character or "") .. "   ✦   " .. (m.area or ""), space), "YggHudKey" }
        )
      elseif i == face - 1 and bond then
        table.insert(row, { ("◆ "):rep(bond), "YggHudTitle" })
        table.insert(row, { ("◇ "):rep(4 - bond), "YggHudDim" })
        table.insert(row, { "  " .. m.bond, "YggHudSection" })
      elseif i >= 3 and lines[i - 2] then
        table.insert(row, { fit(lines[i - 2], space), "YggHudDesc" })
      end
      table.insert(main, row)
    end
  end
  local portrait
  if wide then
    local left
    left, portrait = gallery(m, pw, body)
    main = hud.beside(left, pw, main, 4)
  end
  vim.list_extend(rows, main)
  table.insert(
    rows,
    parts.player(m.music, w) or hud.center(line(fit(m.stats or "", w), "YggHudDim"), w)
  )
  table.insert(rows, surface.fade_rule(w, "both"))
  local hints = hud.hint_chunks(parts.hints(m, parts.USE_HINTS), w, "YggHudKey", "YggHudDesc")
  table.insert(rows, hud.center(hints, w))
  local lines, marks, spots = hud.compose(hud.indent(rows, math.floor((m.width - w) / 2)))
  local cursor = spots.cursor or spots.fallback
  local anchors = {}
  if portrait then
    anchors.portrait = vim.tbl_extend("force", spots.portrait, portrait)
  end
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
