--# selene: allow(shadowing)
local actions = require("yggdrasil.chrome.actions")

local chrome = {
  modes = { normal = "SURVIVE", insert = "TYPE", visual = "AIM", command = "RADIO" },
  notify = { info = "Radio", error = "Danger" },
  cmdline = "Typewriter",
  search = "Search",
}

describe("reveal", function()
  it("types Malenia's mode onto the badge letter by letter", function()
    assert.equal("     ", actions.reveal("SWORD", 0))
    assert.equal("SWO  ", actions.reveal("SWORD", 0.5))
    assert.equal("SWORD", actions.reveal("SWORD", 1))
  end)

  it("keeps the badge's width while a wide glyph turns over", function()
    assert.equal(
      vim.api.nvim_strwidth("󰓥 ROAM"),
      vim.api.nvim_strwidth(actions.reveal("󰓥 ROAM", 0.3))
    )
  end)
end)

describe("mode_label", function()
  it("calls Claire's normal mode SURVIVE", function()
    assert.equal("SURVIVE", actions.mode_label("n", chrome))
  end)

  it("folds visual line and block into AIM", function()
    assert.equal("AIM", actions.mode_label("V", chrome))
    assert.equal("AIM", actions.mode_label("\22", chrome))
  end)

  it("falls back to the plain name when the franchise has none", function()
    assert.equal("TERMINAL", actions.mode_label("t", chrome))
  end)
end)

describe("notify_title", function()
  it("keeps the title Malenia gave her message", function()
    assert.equal("Scarlet Rot", actions.notify_title("Scarlet Rot", "error", chrome))
  end)

  it("names an untitled error the franchise's way", function()
    assert.equal("Danger", actions.notify_title("", "error", chrome))
  end)

  it("reads numeric levels too", function()
    assert.equal("Radio", actions.notify_title(nil, vim.log.levels.INFO, chrome))
  end)
end)

describe("number_group", function()
  it("leaves the cursor line to CursorLineNr", function()
    assert.is_nil(actions.number_group(0))
  end)

  it("fades with the distance and stops at the last step", function()
    assert.equal("YggNr1", actions.number_group(1))
    assert.equal("YggNr5", actions.number_group(42))
  end)
end)

describe("number_color", function()
  local themes = require("yggdrasil.themes.actions")
  local malenia = themes.find("haligtree").palette

  it("keeps the farthest number Malenia jumps to readable", function()
    local far = actions.number_color(malenia, #actions.GUTTER_STEPS)
    assert.is_true(themes.contrast(far, malenia.base) >= actions.GUTTER_FLOOR)
  end)

  it("still fades the numbers away from Malenia's cursor", function()
    local near = themes.contrast(actions.number_color(malenia, 2), malenia.base)
    local far = themes.contrast(actions.number_color(malenia, #actions.GUTTER_STEPS), malenia.base)
    assert.is_true(near > far)
  end)
end)

describe("paint_number", function()
  it("colors the number snacks put in the column", function()
    local column = "%@click@  %=12 %#GitSign#▎%T"
    assert.equal("%@click@  %=%#YggNr2#12 %*%#GitSign#▎%T", actions.paint_number(column, 2))
  end)

  it("leaves the cursor line alone", function()
    assert.equal("%=7 ", actions.paint_number("%=7 ", 0))
  end)
end)

describe("frame_layout", function()
  local layout = {
    layout = {
      box = "horizontal",
      { box = "vertical", title = "{title} {live} {flags}" },
      { win = "preview", title = "{preview}" },
    },
  }

  it("frames Inde's picker title in the ornaments", function()
    local framed = actions.frame_layout(layout, { "▐ ", " ▌" }, "Examine")
    assert.equal("▐ {title} ▌ {live} {flags}", framed.layout[1].title)
    assert.equal("center", framed.layout[1].title_pos)
  end)

  it("names an empty preview the franchise's way", function()
    local framed = actions.frame_layout(layout, { "◈ ", " ◈" }, "Inspect")
    assert.equal("◈ {preview:Inspect} ◈", framed.layout[2].title)
  end)

  it("leaves the layout it was given untouched", function()
    actions.frame_layout(layout, { "▐ ", " ▌" }, "Examine")
    assert.equal("{preview}", layout.layout[2].title)
  end)
end)

describe("cmdline_formats", function()
  it("titles the command line and marks it with the skin's glyph", function()
    local formats = actions.cmdline_formats(
      chrome,
      { icon = "󰌌", search = "󰍉" },
      { "▐ ", " ▌" }
    )
    assert.equal(" ▐ Typewriter ▌ ", formats.cmdline.title)
    assert.equal("󰌌", formats.cmdline.icon)
    assert.equal(" ▐ Search ▌ ", formats.search_up.title)
  end)
end)

describe("ruler_limit", function()
  it("follows the buffer's textwidth when Claire set one for her letters", function()
    assert.equal(72, actions.ruler_limit(72))
  end)

  it("falls back to the default when there is none", function()
    assert.equal(actions.RULER_DEFAULT, actions.ruler_limit(0))
  end)
end)

describe("overflow_pattern", function()
  it("matches what runs past the limit", function()
    assert.equal([[\%>100v.\+]], actions.overflow_pattern(100))
  end)

  it("catches the overflow of Inde's long love note and nothing before it", function()
    local line = ("x"):rep(100) .. " and one more promise"
    local start = vim.fn.match(line, actions.overflow_pattern(100))
    assert.equal(100, start)
  end)

  it("leaves a line that fits alone", function()
    assert.equal(-1, vim.fn.match(("x"):rep(100), actions.overflow_pattern(100)))
  end)
end)

describe("number_group out of focus", function()
  it("dims every number of a window Claire is not looking at", function()
    assert.equal("YggNr" .. #actions.GUTTER_STEPS, actions.number_group(1, false))
  end)

  it("dims the cursor line number too", function()
    assert.equal("YggNr" .. #actions.GUTTER_STEPS, actions.number_group(0, false))
  end)

  it("keeps the fade in the window in focus", function()
    assert.equal("YggNr1", actions.number_group(1, true))
  end)
end)

describe("paint_number out of focus", function()
  it("paints Inde's cursor line in the faint step when she looks away", function()
    assert.equal("%=%#YggNr5#7 %*", actions.paint_number("%=7 ", 0, false))
  end)
end)

describe("terminal_title", function()
  it("names Claire's toggleterm by its shell and number", function()
    assert.equal("zsh #1", actions.terminal_title("term://~/raccoon//4242:/bin/zsh;#toggleterm#1"))
  end)

  it("keeps the command of a plain terminal", function()
    assert.equal("lazygit", actions.terminal_title("term://~/haligtree//77:lazygit"))
  end)

  it("drops the arguments after the command", function()
    assert.equal("claude", actions.terminal_title("term://~/repo//9:claude --continue"))
  end)

  it("says terminal when the name is not a terminal address", function()
    assert.equal("terminal", actions.terminal_title("inde.txt"))
  end)
end)

describe("shows", function()
  it("keeps every piece from 110 columns", function()
    for piece in pairs(actions.STATUSLINE_MIN) do
      assert.is_true(actions.shows(piece, 110), piece)
    end
  end)

  it("keeps Claire's branch longer than what surrounds it", function()
    assert.is_true(actions.shows("branch", 80))
    assert.is_false(actions.shows("ci", 80))
    assert.is_false(actions.shows("reviews", 80))
  end)

  it("keeps Malenia's heart in place while Inde types, and off the HUD", function()
    assert.is_true(actions.in_context("approval", "", "lua", "i"))
    assert.is_false(actions.in_context("approval", "nofile", "yggdrasil_hud", "n"))
  end)

  it("always shows a piece without a minimum", function()
    assert.is_true(actions.shows("mode", 20))
  end)
end)

describe("path_budget", function()
  it("gives Claire's path more room the wider the editor, across every tier", function()
    local last = 0
    for columns = 60, 240 do
      assert.is_true(actions.path_budget(columns) >= last)
      last = actions.path_budget(columns)
    end
  end)

  it("never squeezes the path under its minimum", function()
    assert.equal(actions.PATH_MIN, actions.path_budget(30))
  end)
end)

describe("fit_path", function()
  it("leaves a short path to Inde's letter untouched", function()
    assert.equal("notes/inde.md", actions.fit_path("notes/inde.md", 40))
  end)

  it("drops folders from the front so Malenia's file name always shows", function()
    assert.equal("…/haligtree/rot.lua", actions.fit_path("lua/yggdrasil/haligtree/rot.lua", 20))
  end)

  it("cuts a file name that is too long on its own", function()
    assert.equal("anniversary_…", actions.fit_path("letters/anniversary_with_claire.md", 13))
  end)
end)

describe("short_branch", function()
  it("keeps Claire's short branch whole", function()
    assert.equal("feature/date-night", actions.short_branch("feature/date-night"))
  end)

  it("shortens a long branch with an ellipsis", function()
    local short = actions.short_branch("bugfix/malenia-anniversary-playlist-order")
    assert.equal(actions.BRANCH_MAX, vim.fn.strchars(short))
    assert.equal("…", vim.fn.strcharpart(short, actions.BRANCH_MAX - 1))
  end)
end)

describe("names_itself", function()
  it("names Inde's files and help pages", function()
    assert.is_true(actions.names_itself(""))
    assert.is_true(actions.names_itself("help"))
  end)

  it("stays quiet for the HUD and other scratch screens", function()
    assert.is_false(actions.names_itself("nofile"))
    assert.is_false(actions.names_itself("prompt"))
  end)
end)

describe("ruler_applies", function()
  it("keeps the column in code that does not wrap", function()
    assert.is_true(actions.ruler_applies(0, false))
  end)

  it("leaves Inde's wrapped love letter alone", function()
    assert.is_false(actions.ruler_applies(0, true))
  end)

  it("keeps a commit message's 72 even while it wraps", function()
    assert.is_true(actions.ruler_applies(72, true))
  end)
end)

describe("history_lines", function()
  local chrome = { notify = { info = "Message", warn = "Omen" } }
  local added = os.time({ year = 2026, month = 11, day = 14, hour = 21, min = 5 })

  it("lists Claire's warning under the franchise's word", function()
    local lines =
      actions.history_lines({ { level = "warn", msg = "Inde left a note", added = added } }, chrome)
    assert.equal("21:05 Omen Inde left a note", lines[1])
  end)

  it("marks the level with its snacks highlight", function()
    local _, marks = actions.history_lines({ { level = "warn", msg = "x", added = added } }, chrome)
    assert.same({ row = 0, first = 6, last = 10, group = "SnacksNotifierTitleWarn" }, marks[2])
  end)

  it("gives a notification without a glyph the franchise's one", function()
    local notif = { level = "warn", icon = "", msg = "Malenia is near", added = added }
    local lines = actions.history_lines({ notif }, chrome, { warn = "󰀪" })
    assert.equal("21:05 󰀪 Omen Malenia is near", lines[1])
  end)

  it("indents the later lines of a long message under the first", function()
    local notif =
      { level = "info", title = "Malenia", msg = "first date\nsecond date", added = added }
    local lines = actions.history_lines({ notif }, chrome)
    assert.equal("21:05 Malenia first date", lines[1])
    assert.equal((" "):rep(14) .. "second date", lines[2])
  end)

  it("tells how many times Inde wrote the same", function()
    local notif = { level = "info", title = "Inde", msg = "Call me", times = 3, added = added }
    assert.equal("21:05 Inde ×3 Call me", actions.history_lines({ notif }, chrome)[1])
  end)
end)

describe("completion_columns", function()
  it("shows each label with its kind while Claire writes code", function()
    assert.equal(2, #actions.completion_columns("default"))
  end)

  it("drops the kind in the command line, where everything is a Property", function()
    local columns = actions.completion_columns("cmdline")
    assert.equal(1, #columns)
    assert.equal("label", columns[1][1])
  end)
end)

describe("url_marks", function()
  it("finds the PR url Claire opened, wherever it sits in the notification", function()
    local url = "https://github.com/thecristopher/love-notes/pull/14"
    local marks = actions.url_marks({ "Premiered:", "for Inde " .. url })
    assert.are.same({ { row = 1, first = 9, last = 9 + #url, url = url } }, marks)
  end)

  it("marks nothing in a note without links", function()
    assert.are.same({}, actions.url_marks({ "Malenia saved the file" }))
  end)
end)

describe("panel_name", function()
  it(
    "keeps the bar whole while Claire walks the tree, which names itself in the world's words",
    function()
      assert.equal("World Tree", actions.panel_name("neo-tree", { tree = "World Tree" }))
    end
  )

  it("leaves Inde's letters to their own path", function()
    assert.is_nil(actions.panel_name("markdown", { tree = "World Tree" }))
  end)
end)

describe("position", function()
  it("keeps the pin beside the number, with the blanks outside", function()
    assert.equal("  󰍎 5:1 ", actions.position("  5:1 "))
    assert.equal("󰍎 113:15", actions.position("113:15"))
  end)

  it("never changes the badge's width while Malenia moves through her lines", function()
    local width = vim.fn.strdisplaywidth
    assert.equal(width(actions.position("  5:1 ")), width(actions.position("113:15")))
  end)
end)

describe("GIT", function()
  it("gives every state its own glyph, none of them the one a hint wears", function()
    local seen = { [require("yggdrasil.franchise.lore.elizabeth.skin").icons.hint] = "hint" }
    for state, glyph in pairs(actions.GIT) do
      assert.is_nil(seen[glyph], state .. " looks like " .. tostring(seen[glyph]))
      seen[glyph] = state
    end
  end)
end)

describe("bar_room", function()
  -- the badge, the position, four levels of diagnostics and her heart
  local taken = actions.bar_width({ "STANCE", "󰍎   7:1 ", "x 1 x 3 x 12 x 2", "󰋑 +3" })

  it("never lets the bar outgrow Claire's window between 80 and 109 columns", function()
    for columns = 80, 109 do
      local room = actions.bar_room(columns, taken, 40)
      assert.is_true(taken + room.branch + 5 + room.path + 3 <= columns, columns .. " columns")
      assert.is_true(room.path >= actions.PATH_MIN)
    end
  end)

  it("gives the path what the diagnostics do not use", function()
    local quiet = actions.bar_width({ "STANCE", "󰍎   7:1 " })
    assert.is_true(actions.bar_room(90, quiet, 4).path >= actions.bar_room(90, taken, 4).path)
    assert.equal(4, actions.bar_room(90, quiet, 4).branch)
  end)

  it("measures what Inde sees, never the highlight codes", function()
    assert.equal(7, actions.bar_width({ "%#YggReviews#󰈈 2%*", "", nil }) + 1)
  end)
end)

describe("search_label", function()
  it("says which of Malenia's matches the cursor is on", function()
    assert.equal("󰍉 3/12", actions.search_label({ current = 3, total = 12, incomplete = 0 }))
  end)

  it("says there are more when it stopped counting", function()
    local count = { current = 3, total = 1000, incomplete = 2, maxcount = 999 }
    assert.equal("󰍉 3/999+", actions.search_label(count))
  end)

  it("stays quiet with no match", function()
    assert.equal("", actions.search_label({ current = 0, total = 0, incomplete = 0 }))
  end)
end)

describe("the statusline's search", function()
  local bar = require("yggdrasil.chrome.bar")

  it("counts the lit search and goes away with it", function()
    vim.cmd("enew!")
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { "Claire", "Inde", "Claire", "Claire" })
    vim.fn.setreg("/", "Claire")
    vim.v.hlsearch = 1
    vim.api.nvim_win_set_cursor(0, { 3, 0 })
    assert.equal("󰍉 2/3", bar.search())
    vim.api.nvim_win_set_cursor(0, { 4, 0 })
    assert.equal("󰍉 3/3", bar.search())
    vim.v.hlsearch = 0
    assert.equal("", bar.search())
    vim.cmd("bwipeout!")
  end)
end)

describe("the heart on a narrow screen", function()
  local bar = require("yggdrasil.chrome.bar")
  local columns, approval = vim.o.columns, package.loaded["yggdrasil.approval"]
  local waits

  before_each(function()
    vim.o.columns = 70
    package.loaded["yggdrasil.approval"] = {
      waiting = function()
        return waits
      end,
    }
  end)
  after_each(function()
    vim.o.columns = columns
    package.loaded["yggdrasil.approval"] = approval
  end)

  it("stays while Claire has a question to answer", function()
    waits = true
    assert.is_true(bar.shows("approval"))
    assert.is_false(bar.shows("ci"))
  end)

  it("leaves its cells to the path otherwise", function()
    waits = false
    assert.is_false(bar.shows("approval"))
  end)
end)
