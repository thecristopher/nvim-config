local actions = require("yggdrasil.chrome.actions.surface")
local skins = require("yggdrasil.skin.actions")
local regions = require("yggdrasil.franchise.lore.elizabeth.regions")
local colors = require("yggdrasil.themes.actions")

describe("character surfaces", function()
  it("keeps every ornament within the available terminal cells", function()
    for _, region in ipairs(regions) do
      local surface = region.skin.presentation.surface
      assert.is_truthy(actions.MOTIFS[surface.motif])
      for _, width in ipairs({ 1, 2, 8, 28, 60 }) do
        for _, progress in ipairs({ 0, 0.25, 0.5, 1 }) do
          local text, first, last = actions.stroke(surface, width, progress)
          local cells = vim.fn.strdisplaywidth(text)
          assert.is_true(cells <= width)
          assert.is_true(first >= 0 and last >= first and last <= cells)
          if progress == 1 then
            assert.equal(cells, last - first)
          end
        end
      end
    end
  end)

  it("opens Malenia's ornament from the center and scans Jill's from the left", function()
    local _, first = actions.stroke(regions[8].skin.presentation.surface, 40, 0.5)
    assert.is_true(first > 0)
    local _, scan = actions.stroke(regions[7].skin.presentation.surface, 40, 0.5)
    assert.equal(0, scan)
  end)

  it("preserves Claire's multiline note and link below the ornament", function()
    local message =
      { "Claire's anniversary note", "https://terrasave.org/playlist", "", "Love, Inde" }
    local before = vim.deepcopy(message)
    local lines = actions.lines(message, "S.T.A.R.S.", 32, regions[7].skin.presentation.surface)
    assert.same(message, vim.list_slice(lines, 3))
    assert.same(before, message)
    assert.is_truthy(lines[1]:find("S.T.A.R.S.", 1, true))
  end)

  it("bounds header widths even on a tiny terminal", function()
    assert.equal(1, actions.width({ "Claire" }, "S.T.A.R.S.", 5, 0.4))
    assert.is_true(actions.width({ ("x"):rep(300) }, "S.T.A.R.S.", 80, 0.4) <= 28)
  end)

  it("keeps every entering panel on screen and restores its resting bounds", function()
    local target = { row = 4, col = 8, width = 60, height = 12 }
    for _, region in ipairs(regions) do
      local surface = region.skin.presentation.surface
      for _, t in ipairs({ 0, 0.5, 1 }) do
        local place = actions.entrance(target, surface, t, 80, 24)
        assert.is_true(place.col >= 0 and place.row >= 0)
        assert.is_true(place.col + place.width + 2 <= 80)
        assert.is_true(place.row + place.height + 2 <= 24)
      end
      assert.same(target, actions.entrance(target, surface, 1, 80, 24))
    end
  end)

  it("gives each role readable floating surfaces and semantic severity colors", function()
    for _, region in ipairs(regions) do
      local groups = actions.groups(region.palette, region.skin.presentation.surface)
      for _, name in ipairs({
        "NormalFloat",
        "FloatTitle",
        "YggSurfaceCaption",
        "YggSurfaceError",
        "YggSurfaceWarn",
      }) do
        assert.is_true(
          colors.contrast(groups[name].fg, groups[name].bg) >= 4.49,
          region.name .. " " .. name
        )
      end
      assert.is_true(groups.YggSurfaceError.fg ~= groups.YggSurfaceInfo.fg)
    end
  end)

  it("changes command position and spacing without overflowing narrow screens", function()
    local jill = actions.cmdline(regions[7].skin.presentation.surface, 140, 40)
    local malenia = actions.cmdline(regions[8].skin.presentation.surface, 140, 40)
    assert.equal("24%", jill.position.row)
    assert.equal("46%", malenia.position.row)
    assert.equal(0, jill.border.padding[1])
    assert.equal(1, malenia.border.padding[1])
    local narrow = actions.cmdline(regions[8].skin.presentation.surface, 24, 12)
    assert.is_true(narrow.size.min_width <= 16)
    assert.equal(0, narrow.border.padding[1])
  end)

  it("changes statusline geometry while retaining component separators", function()
    local base = { statusline = { component = { left = "|", right = "|" } } }
    local jill = skins.shaped(skins.for_region(base, regions[7].skin), true)
    local malenia = skins.shaped(skins.for_region(base, regions[8].skin), true)
    assert.same(base.statusline.component, jill.statusline.component)
    assert.is_true(jill.statusline.section.left ~= malenia.statusline.section.left)
    assert.is_nil(skins.shaped(vim.deepcopy(base), false).statusline.section)
  end)
end)

describe("character condition", function()
  it("keeps errors and warnings ahead of save feedback", function()
    assert.equal("error", actions.condition(1, 2, true, true))
    assert.equal("warning", actions.condition(0, 2, true, true))
    assert.equal("changed", actions.condition(0, 0, true, true))
    assert.equal("saved", actions.condition(0, 0, false, true))
    assert.equal("fine", actions.condition(0, 0, false, false))
  end)

  it("draws distinct condition instruments for Jill and Malenia", function()
    local jill, fine = actions.instrument(regions[7].skin.presentation.surface, "fine", 1)
    local malenia = actions.instrument(regions[8].skin.presentation.surface, "fine", 1)
    assert.is_truthy(jill:find("▰", 1, true))
    assert.is_truthy(malenia:find("╰", 1, true))
    assert.equal("YggConditionFine", fine)
    local _, danger = actions.instrument(regions[8].skin.presentation.surface, "error", 1)
    assert.equal("YggConditionError", danger)
    local warning = actions.instrument(regions[8].skin.presentation.surface, "warning", 1)
    assert.is_truthy(warning:find("ROT", 1, true))
  end)

  it("fills Jill's saved instrument progressively", function()
    local surface = regions[7].skin.presentation.surface
    assert.is_true(
      actions.instrument(surface, "saved", 0) ~= actions.instrument(surface, "saved", 1)
    )
  end)
end)

describe("surface animation lifecycle", function()
  local surface = require("yggdrasil.chrome.surface")
  local motion = require("yggdrasil.motion")
  local skin = require("yggdrasil.skin")
  local original, frames, buf, win, group
  before_each(function()
    original = { tween = motion.tween, current = skin.current, motion = vim.g.yggdrasil_motion }
    frames = {}
    rawset(motion, "tween", function(opts)
      local frame = { opts = opts, stopped = false }
      frames[#frames + 1] = frame
      opts.on_frame(0)
      return {
        stop = function()
          frame.stopped = true
        end,
      }
    end)
    rawset(skin, "current", function()
      return regions[8].skin
    end)
    buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "Malenia", "ornament", "Claire's note" })
    group = vim.api.nvim_create_augroup("YggSurfaceTest", { clear = true })
    surface.setup(group)
  end)
  after_each(function()
    surface.settle()
    if win and vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
    win = nil
    if vim.api.nvim_buf_is_valid(buf) then
      vim.api.nvim_buf_delete(buf, { force = true })
    end
    rawset(motion, "tween", original.tween)
    rawset(skin, "current", original.current)
    vim.g.yggdrasil_motion = original.motion
    vim.api.nvim_del_augroup_by_id(group)
  end)

  it("replaces a stale ornament without letting its frames touch the new message", function()
    local profile = regions[8].skin.presentation.surface
    surface.decorate(buf, profile, 30)
    surface.decorate(buf, profile, 30)
    assert.is_true(frames[1].stopped)
    frames[1].opts.on_frame(0.5)
    frames[2].opts.on_frame(1)
    assert.equal("Claire's note", vim.api.nvim_buf_get_lines(buf, 2, 3, false)[1])
    assert.equal(1, #vim.api.nvim_get_autocmds({ event = "BufWipeout", buffer = buf }))
  end)

  it("stops the ornament when its notification is wiped", function()
    surface.decorate(buf, regions[8].skin.presentation.surface, 30)
    vim.api.nvim_buf_delete(buf, { force = true })
    assert.is_true(frames[1].stopped)
    assert.has_no.errors(function()
      frames[1].opts.on_frame(1)
    end)
  end)

  it("settles a moving panel at its exact resting bounds", function()
    win = vim.api.nvim_open_win(buf, false, {
      relative = "editor",
      row = 2,
      col = 5,
      width = 40,
      height = 3,
      style = "minimal",
      border = "rounded",
    })
    surface.enter(win)
    assert.is_true(vim.api.nvim_win_get_width(win) < 40)
    surface.settle()
    assert.equal(40, vim.api.nvim_win_get_width(win))
    assert.equal(5, vim.api.nvim_win_get_config(win).col)
    assert.is_true(frames[1].stopped)
  end)

  it("stops a panel entrance when its window closes", function()
    win = vim.api.nvim_open_win(buf, false, {
      relative = "editor",
      row = 2,
      col = 5,
      width = 40,
      height = 3,
      style = "minimal",
    })
    surface.enter(win)
    vim.api.nvim_win_close(win, true)
    assert.is_true(frames[1].stopped)
    assert.has_no.errors(function()
      frames[1].opts.on_frame(0.5)
    end)
  end)

  it("draws final ornaments and bounds immediately with motion disabled", function()
    rawset(motion, "tween", original.tween)
    vim.g.yggdrasil_motion = false
    win = vim.api.nvim_open_win(buf, false, {
      relative = "editor",
      row = 2,
      col = 5,
      width = 40,
      height = 3,
      style = "minimal",
    })
    surface.enter(win)
    surface.decorate(buf, regions[8].skin.presentation.surface, 30)
    assert.equal(40, vim.api.nvim_win_get_width(win))
    assert.equal(5, vim.api.nvim_win_get_config(win).col)
    assert.equal(0, #frames)
    local live = motion.counts()
    assert.equal(0, live)
  end)
end)

describe("character editor wiring", function()
  local skin = require("yggdrasil.skin")
  local original
  before_each(function()
    original =
      { current = skin.current, flag = vim.g.yggdrasil_character_ui, columns = vim.o.columns }
    vim.g.yggdrasil_character_ui = true
    rawset(skin, "current", function()
      return skins.for_region(require("yggdrasil.franchise.lore.elizabeth").skin, regions[7].skin)
    end)
  end)
  after_each(function()
    rawset(skin, "current", original.current)
    vim.g.yggdrasil_character_ui = original.flag
    vim.o.columns = original.columns
  end)

  it("reserves four distinct compact motifs for the companion regions", function()
    local expected =
      { westview = "hex", moonrise_towers = "seal", limbo = "rift", limgrave = "strike" }
    local found = {}
    for _, region in ipairs(regions) do
      local surface = region.skin.presentation.surface
      if surface.compact then
        found[region.name] = surface.motif
      end
    end
    assert.same(expected, found)
  end)

  it("keeps a compact instrument and a scaled picker only where requested", function()
    local picker = require("yggdrasil.chrome.picker")
    local instrument = require("plugins.ui")[1].opts().sections.lualine_y[1]
    for _, region in ipairs(regions) do
      local surface = region.skin.presentation.surface
      rawset(skin, "current", function()
        return skins.for_region(require("yggdrasil.franchise.lore.elizabeth").skin, region.skin)
      end)
      vim.o.columns = 47
      assert.is_false(instrument.cond())
      vim.o.columns = 52
      assert.equal(surface.compact ~= nil, instrument.cond())
      assert.equal("vertical", picker.preset())
      if surface.compact then
        assert.is_truthy(instrument[1]():find("#" .. surface.mark .. "%*", 1, true))
        vim.o.columns = 72
        assert.is_truthy(instrument[1]():find(surface.mark, 1, true))
        local vertical = {
          layout = {
            box = "vertical",
            { win = "input" },
            { win = "list" },
            {
              win = "preview",
            },
          },
        }
        assert.equal(surface.compact.preview_height, picker.frame(vertical).layout[3].height)
      end
      vim.o.columns = 96
      assert.equal(surface.compact and surface.picker or "vertical", picker.preset())
    end
  end)

  it("uses Jill's dossier layout and a vertical picker on small screens", function()
    local picker = require("yggdrasil.chrome.picker")
    vim.o.columns = 140
    assert.equal("inventory", picker.preset())
    local framed = picker.frame(picker.INVENTORY)
    assert.equal(0.88, framed.layout.width)
    assert.equal(0.60, framed.layout[2].width)
    vim.o.columns = 80
    assert.equal("vertical", picker.preset())
  end)

  it("connects the instrument to the real statusline and hides it on small screens", function()
    local options = require("plugins.ui")[1].opts()
    local instrument = options.sections.lualine_y[1]
    assert.is_true(type(instrument[1]) == "function")
    vim.o.columns = 120
    assert.is_true(instrument.cond())
    vim.o.columns = 80
    assert.is_false(instrument.cond())
    local compact = actions.instrument(regions[7].skin.presentation.surface, "warning", 1, true)
    assert.is_true(vim.fn.strdisplaywidth(compact) <= 7)
  end)

  it("lets Inde disable the new surfaces while keeping the character's words", function()
    vim.g.yggdrasil_character_ui = false
    assert.is_nil(skin.presentation().surface)
    assert.equal("READY", skin.chrome().modes.normal)
    assert.is_false(require("plugins.ui")[1].opts().sections.lualine_y[1].cond())
  end)

  it("keeps links on the correct row after the notification masthead", function()
    local buf = vim.api.nvim_create_buf(false, true)
    local ctx = { opts = {}, hl = { title = "Title", footer = "Comment" } }
    require("yggdrasil.chrome.notify").style(buf, {
      msg = "https://terrasave.org",
      level = "error",
      added = 1700000000,
      id = 1,
    }, ctx)
    local ns = vim.api.nvim_get_namespaces().yggdrasil_notify_urls
    local links = vim.api.nvim_buf_get_extmarks(buf, ns, 0, -1, {})
    assert.equal(2, links[1][2])
    assert.equal("YggSurfaceError", ctx.opts.title[1][2])
    assert.equal(0, ctx.opts.wo.winblend)
    vim.o.columns = 30
    require("yggdrasil.chrome.notify").style(buf, {
      msg = "https://terrasave.org",
      level = "error",
      added = 1700000000,
      id = 1,
    }, ctx)
    assert.same({ "https://terrasave.org" }, vim.api.nvim_buf_get_lines(buf, 0, -1, false))
    assert.equal(
      0,
      #vim.api.nvim_buf_get_extmarks(buf, vim.api.nvim_get_namespaces().YggSurfaceStroke, 0, -1, {})
    )
    vim.api.nvim_buf_delete(buf, { force = true })
  end)
end)

describe("live character preview", function()
  local skin = require("yggdrasil.skin")
  local themes = require("yggdrasil.themes")
  local old, win, active

  before_each(function()
    old = {
      current = skin.current,
      region = themes.current,
      notify = vim.notify,
      columns = vim.o.columns,
    }
    active = regions[1]
    rawset(skin, "current", function()
      return skins.for_region(require("yggdrasil.franchise.lore.elizabeth").skin, active.skin)
    end)
    rawset(themes, "current", function()
      return active
    end)
    rawset(vim, "notify", function() end)
    require("yggdrasil.chrome.preview").show()
    win = vim.api.nvim_get_current_win()
  end)

  after_each(function()
    if win and vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
    rawset(skin, "current", old.current)
    rawset(themes, "current", old.region)
    rawset(vim, "notify", old.notify)
    vim.o.columns = old.columns
  end)

  it("replaces the active card in place and releases its listeners on close", function()
    local buf = vim.api.nvim_win_get_buf(win)
    for _, idx in ipairs({ 5, 3, 6, 1 }) do
      active = regions[idx]
      vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilRegionSettled" })
      local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
      local profile = active.skin.presentation
      assert.is_truthy(lines[1]:find(profile.notify.caption, 1, true))
      assert.is_truthy(table.concat(lines):find(profile.surface.states.error, 1, true))
      assert.equal(win, vim.api.nvim_get_current_win())
      assert.is_false(vim.bo[buf].modifiable)
    end
    vim.api.nvim_win_close(win, true)
    assert.is_false(pcall(vim.api.nvim_get_autocmds, { group = "YggPreview" .. buf }))
  end)

  it("fits the instructions after shrinking and expanding the same card", function()
    for _, columns in ipairs({ 52, 140 }) do
      vim.o.columns = columns
      vim.api.nvim_exec_autocmds("VimResized", {})
      local lines = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)
      assert.is_truthy(lines[#lines]:find(":Motion", 1, true))
      for _, line in ipairs(lines) do
        assert.is_true(vim.fn.strdisplaywidth(line) <= vim.api.nvim_win_get_width(win))
      end
    end
  end)
end)

describe("Limgrave daylight", function()
  local art = require("yggdrasil.chrome.art")
  local region = vim.tbl_filter(function(item)
    return item.name == "limgrave"
  end, regions)[1]

  it("keeps Grace gold on charcoal at noon and blue slate at night", function()
    local noon = colors.daylight(region, colors.phase(12))
    local groups = art.groups(noon)
    assert.equal("#141918", noon.palette.base)
    assert.equal("#1D2522", groups.NormalFloat.bg)
    assert.equal("#252F2A", groups.CursorLine.bg)
    assert.equal("#EBC778", groups.Cursor.bg)
    assert.equal("#0E141D", colors.daylight(region, colors.phase(23)).palette.base)
  end)

  it("keeps panels apart from the page and code legible in every phase", function()
    for _, phase in ipairs(colors.phase_names()) do
      local lit = colors.daylight(region, assert(colors.phase_named(phase)))
      local p = lit.palette
      local tints = colors.derive(p)
      local groups = art.groups(lit)
      local syntax = colors.syntax(p, region.skin.syntax)
      local contrast = colors.contrast(tints.panel, p.base)
      assert.is_true(contrast >= 1.12 and contrast < 1.15, phase)
      assert.equal(tints.panel, groups.NormalFloat.bg)
      assert.equal(tints.cursorline, groups.CursorLine.bg)
      assert.equal(p.teal, syntax.keyword.fg)
      for _, bg in ipairs({ groups.Visual.bg, tints.cursorline, tints.cursorline_insert }) do
        assert.is_true(colors.contrast(syntax.keyword.fg, bg) >= 4.5, phase)
        assert.is_true(colors.contrast(p.green, bg) >= 4.5, phase)
      end
    end
  end)
end)
