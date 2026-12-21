local api = vim.api
local portrait = require("yggdrasil.hud.portrait")

describe("HUD portrait recovery", function()
  local terminal, snacks, parent, file, sent, transfers, placements, pending, tab
  local anchor = { row = 1, col = 1, width = 8, height = 4 }

  local function event(pattern)
    api.nvim_exec_autocmds("User", { group = "yggdrasil_portrait", pattern = pattern })
  end

  before_each(function()
    terminal, snacks = package.loaded["yggdrasil.terminal"], Snacks
    parent, tab = api.nvim_get_current_win(), api.nvim_get_current_tabpage()
    file = vim.fn.tempname() .. ".png"
    vim.fn.writefile({ "Claire" }, file)
    sent, transfers, placements, pending = {}, 0, {}, false
    package.loaded["yggdrasil.terminal"] = {
      awaiting_images = function()
        return pending
      end,
      can_draw = function()
        return true
      end,
    }
    Snacks = {
      image = {
        image = {
          new = function()
            return sent
          end,
        },
        placement = {
          new = function()
            if not sent.sent then
              transfers = transfers + 1
              sent.sent = true
            end
            local placement = { hidden = false, shows = 0, img = sent, _state = {} }
            function placement:update()
              if not self._state and not self.img.sent then
                transfers = transfers + 1
                self.img.sent = true
                self._state = {}
              end
            end
            function placement:show()
              self.hidden = false
              self.shows = self.shows + 1
            end
            placements[#placements + 1] = placement
            return placement
          end,
        },
      },
    }
  end)

  after_each(function()
    portrait.close("hud_face")
    portrait.close("hud")
    if api.nvim_get_current_tabpage() ~= tab then
      vim.cmd("tabclose!")
    end
    package.loaded["yggdrasil.terminal"], Snacks = terminal, snacks
    vim.fn.delete(file)
  end)

  it("replays Claire in place once after Ghostty settles at the final width", function()
    package.loaded["yggdrasil.terminal"].name = function()
      return "ghostty"
    end
    portrait.show(parent, file, anchor, "hud_face")
    for _ = 1, 3 do
      api.nvim_exec_autocmds("VimResized", { group = "yggdrasil_portrait" })
      vim.wait(30)
    end
    assert.equal(1, transfers)
    assert.is_true(vim.wait(1200, function()
      return transfers == 2
    end))
    portrait.show(parent, file, anchor, "hud_face")
    vim.wait(600)
    assert.equal(2, transfers)
    assert.equal(1, #placements)
  end)

  it("skips Malenia if the HUD closes while Ghostty settles", function()
    package.loaded["yggdrasil.terminal"].name = function()
      return "ghostty"
    end
    portrait.show(parent, file, anchor, "hud")
    portrait.close("hud")
    vim.wait(600)
    assert.equal(1, transfers)
  end)

  it("resends Claire once after a reload while the HUD was closed", function()
    portrait.show(parent, file, anchor, "hud_face")
    portrait.close("hud_face")
    event("YggdrasilTerminalSettled")
    assert.equal(1, transfers)
    portrait.show(parent, file, anchor, "hud_face")
    assert.equal(2, transfers)
    portrait.close("hud_face")
    portrait.show(parent, file, anchor, "hud_face")
    assert.equal(2, transfers)
  end)

  it("restores a photograph that finished loading on another tab", function()
    portrait.show(parent, file, anchor, "hud")
    vim.cmd("tabnew")
    placements[1].hidden = true
    api.nvim_exec_autocmds("TabEnter", { group = "yggdrasil_portrait" })
    assert.equal(0, placements[1].shows)
    vim.cmd("tabclose!")
    assert.equal(1, placements[1].shows)
    assert.equal(1, transfers)
    assert.equal(1, #placements)
  end)

  it("does not revive a portrait dismissed during terminal detection", function()
    pending = true
    portrait.show(parent, file, anchor, "hud_face")
    portrait.close("hud_face")
    pending = false
    event("YggdrasilImagesKnown")
    assert.equal(0, #placements)
  end)
end)
