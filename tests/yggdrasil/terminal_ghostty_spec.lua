-- several nvims dress one Ghostty, played here by loading the module twice over the same files
describe("the Ghostty config every nvim shares", function()
  local kept, home, calls, backdrop, terminals

  local function config()
    return table.concat(vim.fn.readfile(home .. "/.config/ghostty/yggdrasil"), "\n")
  end

  local function open_nvim()
    package.loaded["yggdrasil.terminal"] = nil
    local terminal = require("yggdrasil.terminal")
    terminal.setup()
    -- each nvim hears its own focus, so its events are kept apart from the other's
    local heard = {}
    for _, event in ipairs(vim.api.nvim_get_autocmds({ group = "yggdrasil_terminal" })) do
      heard[event.event] = heard[event.event] or {}
      table.insert(heard[event.event], event.callback)
    end
    vim.api.nvim_del_augroup_by_name("yggdrasil_terminal")
    terminals[#terminals + 1] = terminal
    return terminal,
      function(event)
        for _, callback in ipairs(heard[event]) do
          callback({})
        end
      end
  end

  before_each(function()
    kept = {
      system = vim.system,
      spawn = vim.uv.spawn,
      has = vim.fn.has,
      home = vim.env.HOME,
      ghostty = vim.env.GHOSTTY_RESOURCES_DIR,
      kitty = vim.env.KITTY_WINDOW_ID,
      term = vim.env.TERM,
      backdrop = package.loaded["yggdrasil.backdrop"],
    }
    home, calls, terminals = vim.fn.tempname(), {}, {}
    vim.env.HOME, vim.env.GHOSTTY_RESOURCES_DIR = home, "/ghostty"
    vim.env.KITTY_WINDOW_ID, vim.env.TERM = nil, "xterm-ghostty"
    vim.g.yggdrasil_ghostty_config = true
    vim.fn.delete(vim.fn.stdpath("state") .. "/yggdrasil_opacity")
    rawset(vim.fn, "has", function(feature)
      return feature == "mac" and 1 or kept.has(feature)
    end)
    rawset(vim, "system", function(command)
      calls[#calls + 1] = { command = command }
      return {
        wait = function()
          calls.waited = true
        end,
      }
    end)
    rawset(vim.uv, "spawn", function(_, opts)
      calls.leaving = opts
      return {
        unref = function()
          calls.let_go = true
        end,
      }
    end)
    backdrop = { image = "/limgrave.png", rendering = false }
    package.loaded["yggdrasil.backdrop"] = {
      path = function(on_ready)
        backdrop.on_ready = on_ready
        return not backdrop.rendering and backdrop.image or nil, backdrop.rendering
      end,
      prune = function() end,
    }
  end)

  after_each(function()
    vim.system, vim.uv.spawn, vim.fn.has = kept.system, kept.spawn, kept.has
    vim.env.HOME, vim.env.GHOSTTY_RESOURCES_DIR = kept.home, kept.ghostty
    vim.env.KITTY_WINDOW_ID, vim.env.TERM = kept.kitty, kept.term
    vim.g.yggdrasil_ghostty_config = nil
    package.loaded["yggdrasil.backdrop"] = kept.backdrop
    package.loaded["yggdrasil.terminal"] = nil
  end)

  it("keeps the opacity Claire chose in another tab", function()
    local claire = open_nvim()
    local malenia = open_nvim()
    claire.set_opacity(0.73)
    malenia.apply()
    assert.is_truthy(config():find("background-opacity = 0.73", 1, true))
  end)

  it("takes back an opacity another nvim replaced", function()
    local claire, inde = open_nvim(), open_nvim()
    claire.set_opacity(0.73)
    inde.set_opacity(0.9)
    claire.set_opacity(0.73)
    assert.is_truthy(config():find("background-opacity = 0.73", 1, true))
  end)

  it("is written only by the one in front, and by the others once they come back", function()
    local malenia, hears = open_nvim()
    hears("FocusLost")
    malenia.apply()
    assert.equal(0, #calls)
    hears("FocusGained")
    assert.equal(1, #calls)
    hears("FocusLost")
    hears("FocusGained")
    assert.equal(1, #calls)
  end)

  it("waits for a new palette's image and reloads once", function()
    local claire = open_nvim()
    backdrop.rendering = true
    claire.apply()
    assert.equal(0, #calls)
    backdrop.rendering = false
    backdrop.on_ready()
    vim.wait(200, function()
      return #calls > 0
    end)
    assert.equal(1, #calls)
    assert.is_truthy(config():find("background-image = /limgrave.png", 1, true))
  end)

  it("lets Inde quit at once while the reload goes on without her", function()
    local inde, hears = open_nvim()
    inde.apply()
    hears("VimLeavePre")
    assert.is_nil(calls.waited)
    assert.is_true(calls.leaving.detached)
    assert.is_true(calls.let_go)
    assert.is_nil(config():find("background-image", 1, true))
  end)
end)
