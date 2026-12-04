local ambient = require("yggdrasil.hud.actions.ambient")
local surface = require("yggdrasil.hud.actions.surface")

local p = require("yggdrasil.themes").palette()
local blend = require("yggdrasil.themes.actions").blend

describe("grace", function()
  it("rests every rule of Malenia's hall between two pulses", function()
    local resting = ambient.grace_boost(ambient.GRACE.travel + 10)
    for _, boost in ipairs(resting) do
      assert.equal(0, boost)
    end
  end)

  it("lights the shades by the title first and the far ones last", function()
    local early = ambient.grace_boost(math.floor(ambient.GRACE.travel * 0.15))
    local late = ambient.grace_boost(math.floor(ambient.GRACE.travel * 0.85))
    assert.is_true(early[1] > early[surface.FADE_STEPS])
    assert.is_true(late[surface.FADE_STEPS] > late[1])
  end)

  it("gives every shade a look on each frame", function()
    local looks = ambient.grace_looks(p, blend, 400)
    for step = 1, surface.FADE_STEPS do
      assert.is_truthy(looks[surface.fade_group(step)].fg)
    end
  end)

  it("burns brighter while the pulse crosses a shade than at rest", function()
    local crossing = ambient.grace_looks(p, blend, math.floor(ambient.GRACE.travel * 0.4))
    local resting = ambient.grace_looks(p, blend, ambient.GRACE.travel + 10)
    local step = 3
    assert.are_not.equal(
      resting[surface.fade_group(step)].fg,
      crossing[surface.fade_group(step)].fg
    )
  end)
end)

describe("crt", function()
  it("rolls Claire's refresh bar from the top of the screen down", function()
    assert.equal(0, ambient.roll_row(0, 40))
    assert.is_true(ambient.roll_row(math.floor(ambient.ROLL.travel / 2), 40) >= 19)
  end)

  it("hides the bar while it waits for the next roll", function()
    assert.is_nil(ambient.roll_row(ambient.ROLL.travel + 100, 40))
  end)

  it("draws a scanline on every other row", function()
    assert.is_false(ambient.scanline(0))
    assert.is_true(ambient.scanline(1))
    assert.is_false(ambient.scanline(2))
  end)

  it("lets Leon's lamp fail only for brief moments of its cycle", function()
    assert.is_false(ambient.lamp_dark(0))
    assert.is_true(ambient.lamp_dark(ambient.LAMP.dark[1][1] + 10))
    assert.is_false(ambient.lamp_dark(ambient.LAMP.dark[1][2] + 20))
    assert.is_true(ambient.lamp_dark(ambient.LAMP.period + ambient.LAMP.dark[1][1] + 10))
  end)

  it("dims the lamp while it fails", function()
    assert.are_not.equal(
      ambient.lamp_look(p, blend, false).fg,
      ambient.lamp_look(p, blend, true).fg
    )
  end)
end)

describe("marquee", function()
  it("lets neighbor bulbs around Inde's sign take turns", function()
    assert.are_not.equal(ambient.bulb_group(1), ambient.bulb_group(2))
    assert.equal(ambient.bulb_group(1), ambient.bulb_group(1 + ambient.BULB_PHASES))
  end)

  it("moves the light to the next phase at every step", function()
    local first = ambient.bulb_phase(0)
    local next = ambient.bulb_phase(ambient.BULB_STEP_MS)
    assert.are_not.equal(first, next)
  end)

  it("lights exactly one phase of bulbs at a time", function()
    local looks = ambient.bulb_looks(p, blend, 0)
    local lit = 0
    for phase = 1, ambient.BULB_PHASES do
      if looks["YggHudBulb" .. phase].bold then
        lit = lit + 1
      end
    end
    assert.equal(1, lit)
  end)
end)

describe("ambient groups", function()
  it("defines the scanline, the refresh bar, the lamp and every bulb", function()
    local groups = ambient.groups(p, blend)
    assert.is_truthy(groups.YggHudScan.bg)
    assert.is_truthy(groups.YggHudRoll.bg)
    assert.is_truthy(groups.YggHudLamp.fg)
    for phase = 1, ambient.BULB_PHASES do
      assert.is_truthy(groups["YggHudBulb" .. phase])
    end
  end)
end)
