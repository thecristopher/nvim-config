local api = vim.api
local portrait = require("yggdrasil.hud.portrait")

describe("avatar backgrounds", function()
  local terminal, snacks, parent, image, file
  local anchor = { row = 0, col = 0, width = 8, height = 4 }

  before_each(function()
    parent = api.nvim_get_current_win()
    terminal, snacks = package.loaded["yggdrasil.terminal"], Snacks
    package.loaded["yggdrasil.terminal"] = {
      awaiting_images = function()
        return false
      end,
      can_draw = function()
        return true
      end,
    }
    Snacks = {
      image = {
        placement = {
          new = function(buf)
            image = vim.fn.win_findbuf(buf)[1]
            return {}
          end,
        },
      },
    }
    file = vim.fn.tempname() .. ".png"
    vim.fn.writefile({ "Claire" }, file)
  end)

  after_each(function()
    for _, slot in ipairs({
      "hud_face",
      "editor_face",
      "expression_study",
      "music_companion",
      "music",
    }) do
      portrait.close(slot)
    end
    package.loaded["yggdrasil.terminal"], Snacks = terminal, snacks
    vim.fn.delete(file)
  end)

  it("decodes the next gesture without opening a second window", function()
    local count = #api.nvim_list_wins()
    local source
    rawset(Snacks.image, "image", {
      new = function(path)
        source = path
      end,
    })
    portrait.prime(file)
    assert.equal(file, vim.uv.fs_readlink(source) or source)
    assert.equal(count, #api.nvim_list_wins())
    if source ~= file then
      vim.fn.delete(source)
    end
  end)

  it("matches the editor behind Claire without blending pixel identifiers", function()
    for _, slot in ipairs({ "hud_face", "editor_face" }) do
      portrait.show(parent, file, anchor, slot)
      assert.equal("Normal:Normal,NormalNC:Normal,NormalFloat:Normal", vim.wo[image].winhighlight)
      assert.equal(0, vim.wo[image].winblend)
    end
  end)

  it("uses Malenia's panel highlight for transparent areas", function()
    local buf = api.nvim_create_buf(false, true)
    vim.bo[buf].bufhidden = "wipe"
    local panel =
      api.nvim_open_win(buf, false, vim.tbl_extend("force", anchor, { relative = "editor" }))
    vim.wo[panel].winhighlight = "Normal:Special"
    portrait.show(panel, file, anchor, "expression_study")
    local mapping = vim.wo[image].winhighlight
    api.nvim_win_close(panel, true)
    assert.equal("Normal:Special,NormalNC:Special,NormalFloat:Special", mapping)
  end)

  it("matches transparent music artwork only to the active glow", function()
    local buf = api.nvim_create_buf(false, true)
    vim.bo[buf].bufhidden = "wipe"
    local panel =
      api.nvim_open_win(buf, false, vim.tbl_extend("force", anchor, { relative = "editor" }))
    vim.wo[panel].winhighlight = "Normal:YggMusicGlow"
    portrait.show(panel, file, anchor, "music")
    local mapping = vim.wo[image].winhighlight
    api.nvim_win_close(panel, true)
    assert.is_truthy(mapping:find("NormalFloat:YggMusicGlow", 1, true))
  end)
  it("leaves album art alone", function()
    portrait.show(parent, file, anchor, "music")
    assert.is_nil(vim.wo[image].winhighlight:match("Normal"))
  end)
end)
