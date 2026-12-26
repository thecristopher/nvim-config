describe("the statusline", function()
  local MODULES = { "ci", "threads", "next", "expedition", "reviews", "music", "approval.heart" }
  local saved, columns, sections, clicked

  before_each(function()
    saved, clicked, columns = {}, {}, vim.o.columns
    for _, name in ipairs(MODULES) do
      saved[name] = package.loaded["yggdrasil." .. name]
      local function click()
        table.insert(clicked, name)
      end
      package.loaded["yggdrasil." .. name] = {
        statusline = function()
          return name
        end,
        color = function()
          return "red"
        end,
        open = click,
        pick = click,
      }
    end
    package.loaded["yggdrasil.chrome.bar"] = nil
    sections = require("plugins.ui")[1].opts().sections
  end)

  after_each(function()
    for name, module in pairs(saved) do
      package.loaded["yggdrasil." .. name] = module
    end
    vim.o.columns = columns
  end)

  local function drawn()
    local names = {}
    for _, letter in ipairs({ "a", "b", "c", "x", "y", "z" }) do
      for _, piece in ipairs(sections["lualine_" .. letter]) do
        table.insert(names, type(piece[1]) == "function" and piece[1]() or piece[1])
      end
    end
    return names
  end

  it("holds only where Claire stands and what needs her", function()
    package.loaded["yggdrasil.chrome.bar"] = {
      search = function()
        return "󰍉 2/3"
      end,
    }
    assert.same({
      "mode",
      "branch",
      "ci",
      "threads",
      "filename",
      "diagnostics",
      "next",
      "󰍉 2/3",
      "expedition",
      "reviews",
      "music",
      "approval.heart",
      "location",
    }, drawn())
  end)

  it("opens Inde's song and the steps with a click", function()
    sections.lualine_x[3].on_click()
    sections.lualine_c[3].on_click()
    assert.same({ "music", "next" }, clicked)
  end)

  it("keeps the song's glyph on a narrow bar", function()
    vim.o.columns = 60
    assert.is_true(sections.lualine_x[3].cond())
    vim.o.columns = 59
    assert.is_false(sections.lualine_x[3].cond())
  end)
end)
