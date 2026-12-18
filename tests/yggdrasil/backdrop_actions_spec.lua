local actions = require("yggdrasil.backdrop.actions")

local palette = {}
for _, slot in ipairs({
  "base",
  "crust",
  "yellow",
  "red",
  "pink",
  "mauve",
  "rosewater",
  "subtext0",
  "text",
  "blue",
  "lavender",
  "peach",
  "surface1",
}) do
  palette[slot] = "#112233"
end

describe("svg", function()
  for _, franchise in ipairs({ "elden_ring", "resident_evil", "elizabeth" }) do
    it(("paints a whole scene for %s, as Malenia would frame it"):format(franchise), function()
      local svg = assert(actions.svg(franchise, palette))
      assert.truthy(svg:match("^<svg "))
      assert.truthy(svg:match("</svg>$"))
    end)
  end

  for scene in pairs(actions.SCENES) do
    it(
      ("paints %s whole and only with the region's colors, as Claire would frame it"):format(scene),
      function()
        local svg = assert(actions.svg(scene, palette))
        assert.truthy(svg:match("^<svg "))
        assert.truthy(svg:match("</svg>$"))
        for color in svg:gmatch("#%x%x%x%x%x%x") do
          assert.equal("#112233", color)
        end
      end
    )
  end

  it("paints the same scene twice for the same palette", function()
    assert.equal(actions.svg("elizabeth", palette), actions.svg("elizabeth", palette))
  end)

  it("paints with the region's colors, never ones of its own", function()
    local svg = assert(actions.svg("resident_evil", palette))
    for color in svg:gmatch("#%x%x%x%x%x%x") do
      assert.equal("#112233", color)
    end
  end)

  it("has no scene for a franchise Claire made up", function()
    assert.is_nil(actions.svg("raccoon_dating_sim", palette))
  end)
end)

describe("file_name", function()
  it("names the file after the franchise and Inde's region", function()
    assert.truthy(
      actions
        .file_name("elden_ring", "Leyndell, Royal Capital", "<svg/>")
        :match("^elden_ring_leyndell_royal_capital_%x+%.png$")
    )
  end)

  it("renders a new file when the palette changes", function()
    assert.are_not.equal(
      actions.file_name("elizabeth", "Stage", "<svg a/>"),
      actions.file_name("elizabeth", "Stage", "<svg b/>")
    )
  end)
end)

describe("characters", function()
  local root = require("yggdrasil.utils").root()
  for _, franchise in ipairs({ "elden_ring", "resident_evil", "elizabeth" }) do
    for _, region in ipairs(require("yggdrasil.franchise.lore." .. franchise .. ".regions")) do
      local terminal = (region.skin or {}).terminal or {}
      it(
        ("dresses %s/%s only with scenes and trails that exist, Inde checks"):format(
          franchise,
          region.name
        ),
        function()
          if terminal.backdrop then
            assert.is_function(actions.SCENES[terminal.backdrop], terminal.backdrop)
          end
          for _, shader in ipairs(terminal.shaders or {}) do
            local file = vim.fs.joinpath(root, "shaders", shader .. ".glsl")
            assert.truthy(vim.uv.fs_stat(file), file)
          end
        end
      )
    end
  end
end)

describe("signed", function()
  local scene = '<svg xmlns="http://www.w3.org/2000/svg"><rect/></svg>'

  it("signs Inde's print in the corner, in her handwriting and her color", function()
    local svg = actions.signed(scene, { name = "Inde" }, "#E0457B", "MonaspiceRn Nerd Font Mono")
    assert.truthy(svg:find(">Inde</text>", 1, true))
    assert.truthy(svg:find('fill="#E0457B"', 1, true))
    assert.truthy(svg:find("MonaspiceRn Nerd Font Mono, cursive", 1, true))
    assert.truthy(svg:find("</text>\n</svg>$"))
  end)

  it("leaves Malenia's scene unsigned when the skin carries no signature", function()
    assert.equal(scene, actions.signed(scene, nil, "#E0457B"))
  end)

  it("keeps Claire & Leon's names valid in the SVG", function()
    local svg = actions.signed(scene, { name = "Claire & Leon" }, "#E0457B")
    assert.truthy(svg:find("Claire &amp; Leon", 1, true))
  end)
end)
