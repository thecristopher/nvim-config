-- Glyphs lost on the way into a file leave an empty string behind, and the plugin then draws
-- nothing where an icon belonged. This walks every Lua file under lua/ (the lore skins included) and
-- fails on any icon, glyph, sign or symbol key set to "" or " " that is not blank on purpose.

-- keys whose blank value means an icon went missing
local GLYPH_KEYS = {
  "icon",
  "glyph",
  "symbol",
  "sign",
  "marker",
  "fold_closed",
  "fold_open",
  "separator",
}
-- the levels and git states that hold glyphs in icon tables
local GLYPH_NAMES = {
  error = true,
  warn = true,
  info = true,
  hint = true,
  debug = true,
  trace = true,
  added = true,
  modified = true,
  removed = true,
  deleted = true,
  staged = true,
  unstaged = true,
  unmerged = true,
  renamed = true,
  ignored = true,
  conflict = true,
  untracked = true,
}

-- blank on purpose: "file:line" with a reason each
local ALLOWED = {
  -- snacks' own notifier icons stay blank so the franchise's level glyph wins, see yggdrasil/chrome
  ["lua/plugins/snacks.lua:31"] = true,
  ["lua/plugins/snacks.lua:32"] = true,
  ["lua/plugins/snacks.lua:33"] = true,
  ["lua/plugins/snacks.lua:34"] = true,
  ["lua/plugins/snacks.lua:35"] = true,
  -- the explorer says what changed in a file, and only a staged change says where it is
  ["lua/plugins/neo-tree.lua:168"] = true,
}

local function holds_glyph(key)
  if GLYPH_NAMES[key] then
    return true
  end
  for _, part in ipairs(GLYPH_KEYS) do
    if key:find(part, 1, true) then
      return true
    end
  end
  return false
end

-- every blank glyph on one line, as "file:line key"
local function blanks_in(file, number, line, found)
  for key, value in line:gmatch('([%w_]+)%s*=%s*"([^"]*)"') do
    local blank = value == "" or value == " "
    local place = file .. ":" .. number
    if blank and holds_glyph(key) and not ALLOWED[place] then
      table.insert(found, place .. " " .. key)
    end
  end
end

local function lua_files()
  return vim.fs.find(function(name)
    return name:match("%.lua$") ~= nil
  end, { path = "lua", type = "file", limit = math.huge })
end

describe("glyphs", function()
  it("leaves no icon blank where Claire, Malenia and Inde expect one", function()
    local found = {}
    for _, path in ipairs(lua_files()) do
      local file = vim.fs.normalize(path):gsub("^%./", "")
      for number, line in ipairs(vim.fn.readfile(path)) do
        blanks_in(file, number, line, found)
      end
    end
    table.sort(found)
    assert.same({}, found)
  end)
end)

describe("the gutter's git marks", function()
  local signs = require("yggdrasil.chrome.actions").GIT_SIGNS

  it("gives every state its own shape, so Claire never tells them by color alone", function()
    local seen = {}
    for side, marks in pairs(signs) do
      for state, glyph in pairs(marks) do
        assert.equal(1, vim.fn.strdisplaywidth(glyph))
        assert.is_nil(seen[glyph], ("%s %s repeats %s"):format(side, state, seen[glyph] or ""))
        seen[glyph] = side .. " " .. state
      end
    end
  end)

  it("keeps errors and TODOs apart in every region's tree", function()
    local skins = require("yggdrasil.skin.actions")
    local lore = require("yggdrasil.franchise").current()
    for _, region in ipairs(lore.regions) do
      local tree = skins.for_region(lore.skin, region.skin).tree
      assert.are_not.equal(tree.left, tree.todo, region.name)
    end
  end)
end)
