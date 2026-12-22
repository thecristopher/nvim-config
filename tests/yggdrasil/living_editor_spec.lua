local art = require("yggdrasil.chrome.art")
local pulse = require("yggdrasil.chrome.pulse")
local signals = require("yggdrasil.workbench.signals")
local avatar = require("yggdrasil.voice.editor_avatar")
local colors = require("yggdrasil.themes.actions")
local regions = require("yggdrasil.franchise.lore.elizabeth.regions")

describe("editor colors", function()
  it("keeps the text legible across all stages", function()
    for _, region in ipairs(regions) do
      local groups = art.groups(region)
      for _, name in ipairs({ "Visual", "Search", "CursorLine" }) do
        assert.is_true(
          colors.contrast(region.palette.text, groups[name].bg) >= 4.5,
          region.name .. " " .. name
        )
      end
    end
  end)
  it("gives each custom selection its own tint", function()
    local selections = {}
    for _, region in ipairs(regions) do
      if region.editor then
        local groups = art.groups(region)
        assert.equals(region.palette[region.editor.cursor], groups.Cursor.bg)
        selections[groups.Visual.bg] = true
      end
    end
    assert.is_true(vim.tbl_count(selections) >= 3)
  end)
  it("brightens the path gradually without changing diagnostic severity", function()
    local region = regions[1]
    local groups = art.groups(region)
    assert.equals(groups.Cursor.bg:lower(), groups.YggTreePath4.fg:lower())
    assert.is_true(groups.YggTreePath1.fg ~= groups.YggTreePath4.fg)
    assert.equals(region.palette.red, groups.DiagnosticUnderlineError.sp)
  end)
end)

describe("editor feedback", function()
  it("stays quiet on nearby lines and repeated jumps", function()
    assert.is_false(pulse.jump(1, 8, 1000))
    assert.is_false(pulse.jump(35, 1, 179))
    assert.is_true(pulse.jump(9, 1, 180))
  end)
  it("keeps a short diagnostic intact", function()
    assert.equals("Missing track", pulse.compact({ message = "Missing track" }))
  end)
  it("leaves details for a pause on the line", function()
    assert.equals(
      "Missing track…",
      pulse.compact({ message = "Missing track\nChoose a new song" })
    )
  end)
  it("keeps a complete character at the cut", function()
    assert.equals(("ñ"):rep(71) .. "…", pulse.compact({ message = ("ñ"):rep(80) }))
  end)
  it("spaces repeated expressions farther apart", function()
    assert.is_true(avatar.cooldown(false, true) > avatar.cooldown(false, false))
    assert.equals(0, avatar.cooldown(true, true))
    assert.equals(0, avatar.cooldown(false, false))
  end)
end)

describe("agent feedback", function()
  it("shows new output separately from the skill state", function()
    assert.equals(
      "Codex · Confirm · ↓ new",
      signals.label("Codex", "waiting_confirmation", true)
    )
  end)
  it("ignores unrecognized status text", function()
    assert.equals("Claude", signals.label("Claude", "%{1+2}", false))
  end)
  it("keeps skill reports in their own buffer", function()
    local buf = vim.api.nvim_create_buf(false, true)
    signals.report(buf, "running")
    assert.equals("running", vim.b[buf].ygg_skill_state)
    assert.is_nil(vim.b.ygg_skill_state)
    vim.api.nvim_buf_delete(buf, { force = true })
  end)
end)
