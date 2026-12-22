describe("editor avatar window lifecycle", function()
  local avatar, original, timers, visible, editor, buf, notice
  local modules = {
    "yggdrasil.voice.editor_avatar",
    "yggdrasil.themes",
    "yggdrasil.voice.avatar",
    "yggdrasil.terminal",
    "yggdrasil.hud.portrait",
  }

  before_each(function()
    original = {
      modules = {},
      defer = vim.defer_fn,
      uis = vim.api.nvim_list_uis,
      mode = vim.fn.mode,
      glances = vim.g.yggdrasil_glances,
      avatars = vim.g.yggdrasil_avatars,
      buf = vim.api.nvim_get_current_buf(),
    }
    for _, name in ipairs(modules) do
      original.modules[name] = package.loaded[name]
      package.loaded[name] = nil
    end
    timers, visible = {}, false
    rawset(vim, "defer_fn", function(fn, ms)
      timers[#timers + 1] = { fn = fn, ms = ms }
    end)
    rawset(vim.api, "nvim_list_uis", function()
      return { {} }
    end)
    rawset(vim.fn, "mode", function()
      return "n"
    end)
    vim.g.yggdrasil_glances, vim.g.yggdrasil_avatars = true, true
    package.loaded["yggdrasil.themes"] = {
      current = function()
        return { character = "Aelith" }
      end,
    }
    package.loaded["yggdrasil.voice.avatar"] = {
      file = function()
        return "init.lua"
      end,
    }
    package.loaded["yggdrasil.terminal"] = {
      awaiting_images = function()
        return false
      end,
      can_draw = function()
        return true
      end,
    }
    package.loaded["yggdrasil.hud.portrait"] = {
      show = function()
        visible = true
      end,
      close = function(_)
        visible = false
      end,
    }
    editor = vim.api.nvim_get_current_win()
    buf = vim.api.nvim_create_buf(false, false)
    vim.api.nvim_win_set_buf(editor, buf)
    local lines = {}
    for i = 1, 200 do
      lines[i] = "line " .. i
    end
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    avatar = require("yggdrasil.voice.editor_avatar")
    rawset(avatar, "room", function()
      return { row = 1, col = 30, width = 14, height = 7 }
    end)
    avatar.setup()
    avatar.react("happy")
    timers[1].fn()
    assert.is_true(visible)
  end)

  after_each(function()
    avatar.close()
    vim.api.nvim_del_augroup_by_name("YggdrasilGlance")
    if notice and vim.api.nvim_win_is_valid(notice) then
      vim.api.nvim_win_close(notice, true)
    end
    notice = nil
    vim.api.nvim_win_set_buf(editor, original.buf)
    vim.api.nvim_buf_delete(buf, { force = true })
    vim.defer_fn = original.defer
    vim.api.nvim_list_uis = original.uis
    vim.fn.mode = original.mode
    vim.g.yggdrasil_glances, vim.g.yggdrasil_avatars = original.glances, original.avatars
    for _, name in ipairs(modules) do
      package.loaded[name] = original.modules[name]
    end
  end)

  local function window_event(event, win)
    vim.api.nvim_exec_autocmds(event, {
      group = "YggdrasilGlance",
      pattern = tostring(win),
      modeline = false,
    })
  end

  it("survives notification floats opening, resizing and scrolling", function()
    local scratch = vim.api.nvim_create_buf(false, true)
    vim.bo[scratch].bufhidden = "wipe"
    notice = vim.api.nvim_open_win(scratch, false, {
      relative = "editor",
      row = 0,
      col = 0,
      width = 20,
      height = 2,
      style = "minimal",
    })
    window_event("WinResized", notice)
    vim.api.nvim_win_set_config(notice, { height = 3 })
    window_event("WinResized", notice)
    window_event("WinScrolled", notice)
    assert.is_true(visible)
    vim.api.nvim_win_close(notice, true)
    window_event("WinResized", editor)
    assert.is_true(visible)
  end)

  it("survives cursor motion but closes when the editor actually scrolls", function()
    vim.api.nvim_win_set_cursor(editor, { 2, 0 })
    window_event("CursorMoved", editor)
    window_event("WinScrolled", editor)
    assert.is_true(visible)
    vim.fn.winrestview({ topline = 20, lnum = 20 })
    window_event("WinScrolled", editor)
    assert.is_false(visible)
  end)

  it("survives diagnostics arriving and their float opening without focus", function()
    local ns = vim.api.nvim_create_namespace("editor_avatar_test")
    vim.diagnostic.set(ns, buf, {
      { lnum = 0, col = 0, message = "Undefined global", severity = vim.diagnostic.severity.WARN },
    })
    local _, win = vim.diagnostic.open_float(buf, { focus = false, scope = "buffer" })
    notice = win
    assert.is_truthy(notice)
    window_event("WinResized", notice)
    window_event("WinScrolled", notice)
    assert.is_true(visible)
    vim.diagnostic.reset(ns, buf)
  end)

  it("expires after five seconds even if notifications keep changing", function()
    window_event("WinResized", editor)
    assert.is_true(visible)
    for _, timer in ipairs(timers) do
      if timer.ms == 5000 then
        timer.fn()
      end
    end
    assert.is_false(visible)
  end)
end)
