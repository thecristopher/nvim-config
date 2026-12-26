-- Full width banners for the moments that deserve one: commits, PRs, deaths and new regions.
-- The text sits on a blended float, so every cell gets its own transparency and the band melts into the code.
local actions = require("yggdrasil.banner.actions")
local motion = require("yggdrasil.motion")
local color = require("yggdrasil.motion.actions")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_banner")
local current
-- the banner that came while a travel had the screen, shown once it opens
local delayed

local function palette()
  return require("yggdrasil.themes").palette()
end

local function close(state)
  if not state then
    return
  end
  if state.tween then
    state.tween:stop()
  end
  pcall(vim.api.nvim_win_close, state.win, true)
  pcall(vim.api.nvim_buf_delete, state.buf, { force = true })
end

local function split_chars(text)
  return vim.fn.split(text, "\\zs")
end

-- the shadow every cell starts on, already quantized into the band's levels
local function ground(kind, geometry, width)
  local rows = {}
  for row = 0, geometry.height - 1 do
    local cells = {}
    for col = 0, width - 1 do
      local alpha = actions.ground_alpha(kind, row, col, width, geometry.height)
      cells[col + 1] = { " ", "YggBand" .. actions.quantize(alpha, actions.BAND_LEVELS) }
    end
    rows[row + 1] = cells
  end
  return rows
end

-- writes text into a row of cells from a display column, one cell per character
local function put_text(rows, row, col, text, group)
  for offset, char in ipairs(split_chars(text)) do
    if rows[row + 1] and rows[row + 1][col + offset] then
      rows[row + 1][col + offset] = { char, group }
    end
  end
end

local function put_letters(rows, geometry, text, width)
  local start = actions.center_col(width, vim.fn.strdisplaywidth(text))
  local letters = {}
  for offset, char in ipairs(split_chars(text)) do
    if char ~= " " and start + offset <= width then
      table.insert(letters, start + offset - 1)
      rows[geometry.text + 1][start + offset] = { char, "YggBannerL" .. #letters }
    end
  end
  return letters
end

local function put_drips(rows, geometry, letters)
  for _, drip in ipairs(actions.drips(letters)) do
    for depth = 1, drip.length do
      local glyph = depth == drip.length and "▾" or "│"
      rows[geometry.text + depth + 1][drip.col + 1] = { glyph, "YggBannerDrip" .. depth }
    end
  end
end

local function put_rule(rows, geometry, text, width)
  local length = math.min(width, vim.fn.strdisplaywidth(text) + 16)
  local rule_start = actions.center_col(width, length)
  for index = 1, length do
    local level = actions.quantize(actions.rule_alpha(index, length), actions.BAND_LEVELS)
    rows[geometry.rule + 1][rule_start + index] = { "─", "YggBannerRule" .. level }
  end
end

-- every cell in the float, as { char, group } rows
local function layout(kind, subtitle, width, geometry)
  local rows = ground(kind, geometry, width)
  local text = actions.title(kind, width)
  local letters = put_letters(rows, geometry, text, width)
  local ornaments = {}
  for _, piece in ipairs(actions.ornaments(kind, width, geometry)) do
    local count = vim.fn.strchars(piece.text)
    for index, char in ipairs(split_chars(piece.text)) do
      local group = "YggBannerOrnament" .. index
      put_text(rows, piece.row, piece.col + index - 1, char, group)
      ornaments[index] = count
    end
  end
  if kind.drip then
    put_drips(rows, geometry, letters)
  end
  if kind.rule then
    put_rule(rows, geometry, text, width)
  end
  if subtitle and subtitle ~= "" then
    local chars = vim.fn.strcharpart(subtitle, 0, width - 8)
    put_text(
      rows,
      geometry.sub,
      actions.center_col(width, vim.fn.strchars(chars)),
      chars,
      "YggBannerSub"
    )
  end
  return rows, letters, ornaments
end

-- writes the cells once, the animation only ever touches highlight definitions afterwards
local function paint(buf, rows)
  local lines = {}
  for index, cells in ipairs(rows) do
    lines[index] = table.concat(vim.tbl_map(function(cell)
      return cell[1]
    end, cells))
  end
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)

  for index, cells in ipairs(rows) do
    local byte, run_start, run_group = 0, 0, nil
    local function flush()
      if run_group and byte > run_start then
        vim.api.nvim_buf_set_extmark(
          buf,
          ns,
          index - 1,
          run_start,
          { end_col = byte, hl_group = run_group }
        )
      end
    end
    for _, cell in ipairs(cells) do
      if cell[2] ~= run_group then
        flush()
        run_start, run_group = byte, cell[2]
      end
      byte = byte + #cell[1]
    end
    flush()
  end
end

local function update_groups(state, elapsed)
  local p = palette()
  local kind = state.kind
  -- a blackout sinks the whole screen to true black, the band rests on the region's darkest tone
  local band = kind.look == "blackout" and "#000000" or p.crust
  local target = color.to_int(p[kind.color] or p.yellow)
  local band_int = color.to_int(band)
  local opacity = actions.envelope(elapsed, kind)
  local geometry = state.geometry
  local text_alpha = actions.ground_alpha(
    kind,
    geometry.text,
    math.floor(state.width / 2),
    state.width,
    geometry.height
  )
  local text_blend = actions.blend_for(text_alpha * kind.band * opacity)

  for level = 0, actions.BAND_LEVELS do
    local alpha = level / actions.BAND_LEVELS * kind.band * opacity
    vim.api.nvim_set_hl(0, "YggBand" .. level, { bg = band, blend = actions.blend_for(alpha) })
    vim.api.nvim_set_hl(0, "YggBannerRule" .. level, {
      fg = color.mix(band_int, target, level / actions.BAND_LEVELS * opacity),
      bg = band,
      blend = text_blend,
    })
  end

  for index = 1, #state.letters do
    vim.api.nvim_set_hl(0, "YggBannerL" .. index, {
      fg = color.mix(band_int, target, actions.letter_alpha(index, elapsed, kind, #state.letters)),
      bg = band,
      blend = text_blend,
      bold = true,
    })
  end

  for index, count in ipairs(state.ornaments) do
    vim.api.nvim_set_hl(0, "YggBannerOrnament" .. index, {
      fg = color.mix(band_int, target, actions.ornament_alpha(index, count, elapsed, kind)),
      bg = band,
      blend = text_blend,
      bold = kind.look == "comic" or kind.look == "arena",
    })
  end

  for depth = 1, kind.drip and actions.DRIP_DEPTH or 0 do
    vim.api.nvim_set_hl(0, "YggBannerDrip" .. depth, {
      fg = color.mix(band_int, target, actions.drip_alpha(depth, elapsed, kind)),
      bg = band,
      blend = text_blend,
    })
  end

  vim.api.nvim_set_hl(0, "YggBannerSub", {
    fg = color.mix(band_int, color.to_int(p.subtext0), opacity),
    bg = band,
    blend = text_blend,
    italic = true,
  })
end

-- the code crumbles behind YOU DIED and comes back as the banner fades
local function crumble(duration)
  local ok = pcall(require("cellular-automaton").start_animation, "make_it_rain")
  -- the rain window takes focus, so this is the one to close later
  local rain = vim.api.nvim_get_current_win()
  if not ok then
    return
  end
  vim.defer_fn(function()
    if vim.api.nvim_win_is_valid(rain) then
      require("cellular-automaton.manager").clean()
    end
  end, duration)
end

-- everything that depends on the size of the screen: the cells, their groups and where the band sits
local function measure(state)
  local kind, width = state.kind, vim.o.columns
  local geometry = actions.geometry(kind, vim.o.lines - vim.o.cmdheight - 1)
  state.width, state.geometry = width, geometry
  state.rows, state.letters, state.ornaments = layout(kind, state.subtitle, width, geometry)
  return {
    relative = "editor",
    row = kind.look == "blackout" and 0
      or math.max(0, math.floor((vim.o.lines - geometry.height) * 0.4)),
    col = 0,
    width = width,
    height = geometry.height,
  }
end

-- the screen changed its size under the banner, so it is laid out again where its fade was
local function refit()
  local state = current
  if not state then
    return
  end
  local fits = pcall(function()
    local config = measure(state)
    update_groups(state, state.elapsed)
    vim.api.nvim_buf_clear_namespace(state.buf, ns, 0, -1)
    paint(state.buf, state.rows)
    vim.api.nvim_win_set_config(state.win, config)
  end)
  if not fits then
    close(state)
    current = nil
  end
end

local function present(name, kind, opts)
  if opts.sound ~= false then
    require("yggdrasil.sound").play(name)
  end
  require("yggdrasil.pixel").pop(name)
  require("yggdrasil.cinema").banner(name, kind.duration, kind)
  if actions.rains(name, vim.bo.buftype, vim.g.yggdrasil_rain, kind) then
    crumble(kind.duration)
  end

  close(current)
  local state = { kind = kind, subtitle = opts.subtitle, elapsed = 0 }
  local config = measure(state)
  update_groups(state, 0)

  state.buf = vim.api.nvim_create_buf(false, true)
  vim.bo[state.buf].bufhidden = "wipe"
  paint(state.buf, state.rows)

  state.win = vim.api.nvim_open_win(
    state.buf,
    false,
    vim.tbl_extend("force", config, {
      style = "minimal",
      border = "none",
      focusable = false,
      zindex = 250,
      noautocmd = true,
    })
  )
  -- any winblend switches on per cell blending, the groups then choose their own amount
  vim.wo[state.win].winblend = 1
  vim.wo[state.win].winhighlight = "Normal:YggBand0"

  current = state
  state.tween = motion.tween({
    duration = kind.duration,
    easing = "linear",
    frame_ms = 33,
    on_frame = function(_, raw)
      state.elapsed = raw * kind.duration
      update_groups(state, state.elapsed)
    end,
    on_done = function()
      close(state)
      if current == state then
        current = nil
      end
    end,
  })
end

-- shows a banner by kind name ("felled", "great", "died", "grace", "cleansed", "region"),
-- opts.sound = false when another sound already speaks for it, opts.merchant = false pays the
-- runes without the merchant's visit
function M.show(name, opts)
  opts = opts or {}
  local kind = actions.kind(name, opts.kind)
  if not kind or kind.text == "" then
    return
  end
  -- runes change hands even when the banner itself stays hidden
  if opts.reward ~= false then
    require("yggdrasil.runes").after_banner(name, { merchant = opts.merchant })
  end
  if not motion.enabled() or vim.g.yggdrasil_banners == false then
    return
  end
  if require("yggdrasil.signpost").traveling() then
    delayed = { name, kind, opts }
    return
  end
  present(name, kind, opts)
end

--- Tells whether a banner is on screen, so quieter ones can wait their turn.
---@return boolean
function M.busy()
  return current ~= nil
end

function M.region(region)
  M.show("region", { kind = { text = region.title }, subtitle = region.tagline, reward = false })
end

-- remembers how long each buffer has been stuck with errors, and celebrates when they finally clear
local function watch_diagnostics()
  local fights, last_shown = {}, nil
  vim.api.nvim_create_autocmd("DiagnosticChanged", {
    group = vim.api.nvim_create_augroup("yggdrasil_banner_diagnostics", { clear = true }),
    callback = function(ev)
      if not vim.api.nvim_buf_is_valid(ev.buf) or vim.bo[ev.buf].buftype ~= "" then
        return
      end
      local errors = #vim.diagnostic.get(ev.buf, { severity = vim.diagnostic.severity.ERROR })
      local now = vim.uv.now()
      if errors > 0 then
        fights[ev.buf] = fights[ev.buf] or now
        return
      end
      -- a boss fight in this buffer ends with its own banner
      if require("yggdrasil.boss").engaged(ev.buf) then
        fights[ev.buf] = nil
        return
      end
      if
        actions.should_cleanse({
          errors = errors,
          errors_since = fights[ev.buf],
          now = now,
          last_shown = last_shown,
        })
      then
        last_shown = now
        M.show(
          "cleansed",
          { subtitle = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(ev.buf), ":t") }
        )
      end
      fights[ev.buf] = nil
    end,
  })
end

-- the arrival's own banner goes first, and one is enough
local function show_delayed()
  local waiting = delayed
  delayed = nil
  if waiting and not M.busy() then
    present(unpack(waiting))
  end
end

function M.setup()
  watch_diagnostics()
  vim.api.nvim_create_autocmd("User", {
    group = vim.api.nvim_create_augroup("yggdrasil_banner_travel", { clear = true }),
    pattern = "YggdrasilTravelOver",
    callback = show_delayed,
  })
  vim.api.nvim_create_autocmd("VimResized", {
    group = vim.api.nvim_create_augroup("yggdrasil_banner_resize", { clear = true }),
    callback = refit,
  })
  vim.api.nvim_create_user_command("Banner", function(cmd)
    -- a rehearsal, so no runes are won or lost
    local name = cmd.fargs[1] or "felled"
    local world = cmd.fargs[2]
    local kind
    if world then
      if not require("yggdrasil.banner.actions.profiles")[world] then
        return vim.notify(
          "Unknown banner world: " .. world,
          vim.log.levels.WARN,
          { title = "Banner" }
        )
      end
      kind = actions.resolve(name, require("yggdrasil.franchise").current(), { universe = world })
    end
    local salute = require("yggdrasil.franchise").current().words.salute
    M.show(name, { kind = kind, subtitle = actions.preview_subtitle(name, salute), reward = false })
  end, {
    nargs = "*",
    complete = function(_, line)
      local words = vim.split(line, "%s+")
      return #words <= 2 and vim.tbl_keys(actions.KINDS)
        or vim.tbl_keys(require("yggdrasil.banner.actions.profiles"))
    end,
    desc = "Preview a banner: :Banner [kind] [world]",
  })
end

return M
