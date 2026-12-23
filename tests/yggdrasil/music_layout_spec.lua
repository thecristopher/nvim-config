local layout = require("yggdrasil.music.actions.companion_layout")
local api = vim.api
local song = { title = "Anniversary", artist = "Claire Redfield", playing = true }
local function build(width, height, n, file)
  local rows = {}
  for i = 1, n do
    rows[i] = { song = song }
  end
  local view = {
    track = song,
    list = { songs = {} },
    role = { unlocked = true },
    rows = rows,
    index = math.max(1, n),
  }
  return layout.build(view, width, height, file, "One more dance, Inde. " .. ("星の夜 "):rep(16))
end

describe("Music panel geometry", function()
  it("keeps the entire portrait clear at every playlist size", function()
    for _, n in ipairs({ 0, 1, 3, 14 }) do
      for _, width in ipairs({ 19, 24, 42, 57, 58, 64, 76 }) do
        for _, height in ipairs({ 5, 7, 10, 12, 13, 14, 18 }) do
          local page = build(width, height, n, "happy.png")
          assert.is_true(#page.lines <= height)
          assert.is_true(page.cursor >= 1 and page.cursor <= #page.lines)
          for i, line in ipairs(page.lines) do
            assert.is_true(vim.fn.strdisplaywidth(line) <= width)
            if page.box and i <= page.box.height then
              assert.equal("", vim.trim(line:sub(1, page.box.col + page.box.width)))
            end
          end
          for _, mark in ipairs(page.marks) do
            assert.is_true(mark.stop <= #page.lines[mark.row + 1])
          end
        end
      end
    end
  end)
  it("uses the full text width when the terminal cannot show art", function()
    local page = build(76, 18, 0, nil)
    assert.is_nil(page.box)
    assert.equal("  Anniversary", page.lines[2])
    assert.is_nil(table.concat(page.lines):find("0 / 0"))
  end)
  it("keeps the image aligned with the panel border through resize", function()
    local panel = require("yggdrasil.ui.panel")
    local win =
      panel.open({ lines = { "" }, width = 60, height = 14, title = "Music", stationary = true })
    local ok, err = pcall(function()
      for _, size in ipairs({ { 60, 14 }, { 48, 12 }, { 64, 16 } }) do
        local config = panel.geometry(vim.o.columns, vim.o.lines, size[1], size[2])
        api.nvim_win_set_config(win, config)
        local anchor =
          require("yggdrasil.music.frame").anchor(win, { row = 0, col = 2, width = 18, height = 9 })
        assert.equal("editor", anchor.relative)
        assert.equal(config.col + 3, anchor.col)
        assert.equal(config.row + 1, anchor.row)
        assert.is_true(anchor.zindex > api.nvim_win_get_config(win).zindex)
      end
    end)
    api.nvim_win_close(win, true)
    assert(ok, err)
  end)
end)
