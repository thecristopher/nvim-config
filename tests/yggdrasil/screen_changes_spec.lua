-- what stays on screen when the screen, the tab or the text changes under it
describe("on a screen that changes", function()
  local motion = require("yggdrasil.motion")
  local kept, tweens, size

  before_each(function()
    kept = { enabled = motion.enabled, tween = motion.tween, loop = motion.loop }
    size = { vim.o.columns, vim.o.lines }
    tweens = {}
    rawset(motion, "enabled", function()
      return true
    end)
    rawset(motion, "tween", function(opts)
      tweens[#tweens + 1] = opts
      return { stop = function() end }
    end)
    rawset(motion, "loop", function()
      return {
        stop = function() end,
        running = function()
          return true
        end,
      }
    end)
  end)

  after_each(function()
    motion.enabled, motion.tween, motion.loop = kept.enabled, kept.tween, kept.loop
    vim.o.columns, vim.o.lines = size[1], size[2]
    vim.cmd("silent! tabonly")
    vim.cmd("silent! only")
    vim.cmd("enew!")
  end)

  local function floats()
    return vim.tbl_filter(function(win)
      return vim.api.nvim_win_get_config(win).relative ~= ""
    end, vim.api.nvim_tabpage_list_wins(0))
  end

  it("the weather follows Claire to another tab", function()
    local drift = require("yggdrasil.drift")
    drift.update()
    assert.equal(1, #floats())
    vim.cmd.tabnew()
    drift.update()
    assert.equal(1, #floats())
    vim.cmd.tabprevious()
    assert.equal(0, #floats())
    drift.hide()
  end)

  it("a banner spans the new width", function()
    local sound = package.loaded["yggdrasil.sound"]
    package.loaded["yggdrasil.sound"] = { play = function() end }
    local banner = require("yggdrasil.banner")
    banner.setup()
    vim.o.columns, vim.o.lines = 90, 40
    banner.show("grace", { reward = false, subtitle = "for Inde" })
    vim.o.columns = 120
    vim.api.nvim_exec_autocmds("VimResized", {})
    local widths = vim.tbl_map(vim.api.nvim_win_get_width, floats())
    tweens[#tweens].on_done()
    package.loaded["yggdrasil.sound"] = sound
    assert.is_true(vim.tbl_contains(widths, 120))
    assert.is_false(banner.busy())
  end)

  it("the lantern darkens the rows a taller window shows", function()
    vim.o.lines = 24
    vim.api.nvim_buf_set_lines(0, 0, -1, false, vim.fn["repeat"]({ "dear Inde" }, 200))
    vim.cmd.split()
    vim.cmd.redraw()
    local lantern = require("yggdrasil.cinema.lantern")
    local ns = vim.api.nvim_create_namespace("yggdrasil_lantern")
    lantern.toggle()
    vim.cmd("resize +8")
    vim.cmd.redraw()
    vim.api.nvim_exec_autocmds("WinResized", {})
    local last = vim.fn.line("w$")
    local marks = vim.api.nvim_buf_get_extmarks(0, ns, { last - 1, 0 }, { last - 1, -1 }, {})
    lantern.toggle()
    assert.equal(1, #marks)
  end)

  it("a second undo within the rewind leaves no line lit", function()
    local combat = require("yggdrasil.combat")
    local buf = vim.api.nvim_get_current_buf()
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.fn["repeat"]({ "a rose" }, 30))
    combat.rewind(buf, 12, 30)
    tweens[1].on_frame(1, 1)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "one letter" })
    assert.has_no.errors(tweens[1].on_done)
    local ns = vim.api.nvim_create_namespace("yggdrasil_combat")
    local clean = vim.wait(2000, function()
      return #vim.api.nvim_buf_get_extmarks(buf, ns, 0, -1, {}) == 0
    end)
    assert.is_true(clean)
  end)
end)
