local api = vim.api

describe("portrait resize recovery", function()
  local portrait, terminal, snacks, file, parent, placements, images
  local anchor = { row = 1, col = 1, width = 8, height = 4 }

  local function fire(event, win)
    api.nvim_exec_autocmds(event, { pattern = tostring(win or parent), modeline = false })
  end

  local function settle()
    local done = false
    vim.schedule(function()
      done = true
    end)
    assert.is_true(vim.wait(500, function()
      return done
    end))
  end

  before_each(function()
    terminal, snacks = package.loaded["yggdrasil.terminal"], _G.Snacks
    package.loaded["yggdrasil.terminal"] = {
      awaiting_images = function()
        return false
      end,
      can_draw = function()
        return true
      end,
    }
    placements, images = {}, {}
    _G.Snacks = {
      image = {
        image = {
          new = function(path)
            images[path] = images[path] or { sent = true }
            return images[path]
          end,
        },
        placement = {
          new = function(buf, path)
            local placement = { buf = buf, path = path }
            function placement:close()
              self.closed = true
            end
            placements[#placements + 1] = placement
            return placement
          end,
        },
      },
    }
    file = vim.fn.tempname() .. ".png"
    vim.fn.writefile({ "Claire" }, file)
    parent = api.nvim_get_current_win()
    package.loaded["yggdrasil.hud.portrait"] = nil
    portrait = require("yggdrasil.hud.portrait")
  end)

  after_each(function()
    for _, slot in ipairs({ "hud_face", "hud", "editor_face" }) do
      portrait.close(slot)
    end
    settle()
    api.nvim_del_augroup_by_name("yggdrasil_portrait")
    package.loaded["yggdrasil.hud.portrait"] = nil
    package.loaded["yggdrasil.terminal"], _G.Snacks = terminal, snacks
    vim.fn.delete(file)
  end)

  it("resends Claire after editor resize even when her anchor stays the same", function()
    portrait.show(parent, file, anchor, "hud_face")
    local first = placements[1]
    fire("VimResized")
    settle()
    assert.equal(2, #placements)
    assert.is_true(first.closed)
    assert.is_false(images[file].sent)
    assert.equal(file, placements[2].path)
  end)

  it("uses Malenia's latest HUD placement after layout callbacks finish", function()
    portrait.show(parent, file, anchor, "hud_face")
    fire("WinResized")
    local moved = vim.tbl_extend("force", anchor, { col = 3 })
    portrait.show(parent, file, moved, "hud_face")
    local latest = placements[2]
    settle()
    assert.equal(3, #placements)
    assert.is_true(latest.closed)
    local win = vim.fn.win_findbuf(placements[3].buf)[1]
    assert.equal(3, api.nvim_win_get_config(win).col)
  end)

  it("does not bring Inde back if her slot closes before recovery", function()
    portrait.show(parent, file, anchor, "editor_face")
    fire("VimResized")
    portrait.close("editor_face")
    settle()
    assert.equal(1, #placements)
    assert.is_true(placements[1].closed)
  end)

  it("combines editor and HUD resize events into one recovery", function()
    portrait.show(parent, file, anchor, "hud_face")
    fire("VimResized")
    fire("WinResized")
    settle()
    assert.equal(2, #placements)
  end)

  it("ignores resize events from Claire's portrait float", function()
    portrait.show(parent, file, anchor, "hud_face")
    local float = vim.fn.win_findbuf(placements[1].buf)[1]
    fire("WinResized", float)
    settle()
    assert.equal(1, #placements)
  end)

  it("keeps Claire's HUD face and Malenia's portrait in their own slots", function()
    portrait.show(parent, file, anchor, "hud_face")
    portrait.show(parent, file, anchor, "hud")
    fire("VimResized")
    settle()
    assert.equal(4, #placements)
    assert.is_true(placements[1].closed)
    assert.is_true(placements[2].closed)
    assert.is_false(placements[3].closed or false)
    assert.is_false(placements[4].closed or false)
  end)
end)
