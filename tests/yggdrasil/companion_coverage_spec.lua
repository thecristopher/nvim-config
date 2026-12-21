local coverage = require("yggdrasil.voice.motion.coverage")
local builder = require("yggdrasil.voice.motion.package")
local profiles = require("yggdrasil.voice.motion.profiles")

describe("companion coverage and packages", function()
  local root
  local spec = {
    id = "claire",
    name = "Claire",
    faces = { "neutral", "angry" },
    outfits = {
      jacket = {
        folder = "claire/jacket",
        unlocked = function()
          error("The inventory must not query affinity")
        end,
      },
    },
  }

  local function write(file, dimensions)
    local path = vim.fs.joinpath(root, "claire", file)
    vim.fn.mkdir(vim.fs.dirname(path), "p")
    local handle = assert(io.open(path, "wb"))
    handle:write("\137PNG\r\n\26\n\0\0\0\13IHDR" .. (dimensions or "12345678"))
    handle:close()
  end

  before_each(function()
    root = vim.fn.tempname()
    write("neutral.png")
    write("jacket/angry.png")
  end)

  after_each(function()
    vim.fn.delete(root, "rf")
  end)

  it("counts Claire's jacket separately even when locked", function()
    for i = 2, #profiles.poses do
      write("motion/neutral/" .. profiles.poses[i] .. ".png")
    end
    local rows = coverage.character(spec, root).outfits
    assert.equal(2, #rows)
    assert.equal(1, rows[1].portraits)
    assert.equal(1, rows[1].animated)
    assert.equal(6, rows[1].frames)
    assert.equal(12, rows[1].expected)
    assert.equal(1, rows[2].portraits)
    assert.equal(0, rows[2].animated)
    assert.equal(0, rows[2].faces.neutral.count)
  end)

  it("keeps partial frames but excludes mismatched sizes and invalid bases", function()
    write("motion/neutral/closed.png")
    write("motion/neutral/lowered.png", "abcdefgh")
    vim.fn.writefile({ "invalid" }, root .. "/claire/angry.png")
    local role = coverage.character(spec, root)
    local manifest = builder.manifest(spec, role)
    assert.equal(1, role.outfits[1].frames)
    assert.equal(0, role.outfits[1].animated)
    assert.same({
      "images/companions/claire/neutral.png",
      "images/companions/claire/motion/neutral/closed.png",
      "images/companions/claire/jacket/angry.png",
    }, manifest.artwork)
  end)

  it("exports the effective timing and declared alternate references", function()
    local custom = vim.tbl_extend("force", spec, { motion = { rest = 2 } })
    local region = { name = "home", portrait = "claire.jpg", looks = { { figure = "jacket.jpg" } } }
    local manifest = builder.manifest(custom, coverage.character(custom, root), region)
    assert.same(
      { "images/portraits/claire.jpg", "images/portraits/jacket.jpg" },
      manifest.references
    )
    assert.same({ pose = "neutral", ms = 1350 }, manifest.timing.neutral[1])
    assert.equal("home", manifest.region)
    assert.is_truthy(vim.json.encode(manifest))
  end)

  it("accounts for every registered outfit in the report", function()
    local report = coverage.scan()
    local total = report.totals
    assert.is_true(total.total > 0)
    assert.equal(total.total * (#profiles.poses - 1), total.expected)
    assert.is_true(total.animated <= total.portraits)
    assert.is_true(total.frames <= total.expected)
    local lines = coverage.lines(report)
    assert.is_truthy(lines[1]:find("Portraits"))
    assert.is_truthy(lines[2]:find("left"))
  end)
end)
