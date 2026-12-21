local player = require("yggdrasil.voice.motion.player")
local profiles = require("yggdrasil.voice.motion.profiles")
local portrait = require("yggdrasil.hud.portrait")
local api = vim.api

describe("neutral motion preview", function()
  it("closes and reopens both lids before the first breath", function()
    local poses = {}
    for ms = 600, 900, 75 do
      poses[#poses + 1] = profiles.pose(ms)
    end
    assert.same({ "neutral", "lowered", "closed", "lowered", "neutral" }, poses)
  end)

  it("returns to the original pose after two breaths", function()
    local breaths, blinks, last = 0, 0, nil
    for ms = 0, 7125, 75 do
      local pose, playing = profiles.pose(ms)
      assert.is_true(playing)
      if pose ~= last and pose == "breath4" then
        breaths = breaths + 1
      end
      if pose ~= last and pose == "closed" then
        blinks = blinks + 1
      end
      last = pose
    end
    assert.equal(2, breaths)
    assert.equal(3, blinks)
    assert.same({ "neutral", false }, { profiles.pose(7200) })
  end)

  it("varies the gaze and eyelid holds while sharing one set of frames", function()
    local closed = {}
    for _, profile in ipairs({ "neutral", "thinking", "sleepy" }) do
      closed[profile] = 0
      for ms = 0, 7125, profiles.beat do
        local pose, playing = profiles.pose(ms, profile)
        assert.is_true(playing)
        assert.is_true(vim.tbl_contains(profiles.poses, pose))
        if pose == "closed" then
          closed[profile] = closed[profile] + 1
        end
      end
      assert.same({ "neutral", false }, { profiles.pose(7200, profile) })
    end
    assert.same({ neutral = 3, thinking = 2, sleepy = 17 }, closed)
  end)

  it("moves a queued frame before the terminal reports image support", function()
    local old = package.loaded["yggdrasil.terminal"]
    package.loaded["yggdrasil.terminal"] = {
      awaiting_images = function()
        return true
      end,
    }
    local anchor = { row = 0, col = 0, width = 8, height = 4, zindex = 119 }
    portrait.show(api.nvim_get_current_win(), "init.lua", anchor, "gesture_study_lowered")
    portrait.layer("gesture_study_lowered", 121)
    player.close("study")
    portrait.close("gesture_study_lowered")
    package.loaded["yggdrasil.terminal"] = old
    assert.equal(121, anchor.zindex)
  end)
end)
