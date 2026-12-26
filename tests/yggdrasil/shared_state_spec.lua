-- two editors open at once, each its own copy of the module over the same state file
describe("state two editors share", function()
  local STATE = vim.fn.stdpath("state")
  local PURSE = STATE .. "/yggdrasil_runes"
  local FIGHTS = STATE .. "/yggdrasil_branch_fights.json"

  local function editor(name)
    package.loaded[name] = nil
    local module = require(name)
    package.loaded[name] = nil
    return module
  end

  local function clean()
    vim.fn.delete(PURSE)
    vim.fn.delete(PURSE .. ".json")
    vim.fn.delete(FIGHTS)
  end

  before_each(clean)
  after_each(clean)

  it("keeps the runes both of them earned", function()
    local claire, inde = editor("yggdrasil.runes"), editor("yggdrasil.runes")
    claire.setup()
    inde.setup()
    claire.award(100, { merchant = false })
    inde.award(20, { merchant = false })
    local purse = vim.json.decode(vim.fn.readfile(PURSE .. ".json")[1])
    assert.equal(120, purse.held)
  end)

  it("starts from the purse Claire already had", function()
    vim.fn.writefile({ "300 40" }, PURSE)
    local claire = editor("yggdrasil.runes")
    claire.setup()
    claire.award(1, { merchant = false })
    local purse = vim.json.decode(vim.fn.readfile(PURSE .. ".json")[1])
    assert.same({ held = 301, bloodstain = 40 }, purse)
  end)

  it("keeps the blows both of them landed", function()
    local claire, inde = editor("yggdrasil.branch_fight"), editor("yggdrasil.branch_fight")
    local today = os.date("%Y-%m-%d")
    local fights = {}
    for _, branch in ipairs({ "feature/vows", "feature/ring" }) do
      fights["/haligtree\t" .. branch] = { done = {}, day = today, boss = "Margit" }
    end
    vim.fn.writefile({ vim.json.encode(fights) }, FIGHTS)
    -- both looked before either struck
    claire.foe("/haligtree", "feature/vows")
    inde.foe("/haligtree", "feature/vows")
    claire.strike("/haligtree", "feature/vows", "jab")
    inde.strike("/haligtree", "feature/ring", "heavy")
    inde.strike("/haligtree", "feature/vows", "hook")
    local stored = vim.json.decode(table.concat(vim.fn.readfile(FIGHTS), "\n"))
    assert.same({ "jab", "hook" }, stored["/haligtree\tfeature/vows"].blows)
    assert.same({ "heavy" }, stored["/haligtree\tfeature/ring"].blows)
  end)
end)
