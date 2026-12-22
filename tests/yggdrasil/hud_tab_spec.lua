describe("a tab opened over the HUD", function()
  local columns, lines
  before_each(function()
    columns, lines = vim.o.columns, vim.o.lines
    vim.o.columns, vim.o.lines = 160, 46
  end)
  after_each(function()
    vim.cmd("silent! tabonly!")
    vim.o.columns, vim.o.lines = columns, lines
  end)

  local function floats()
    return vim.tbl_filter(function(win)
      return vim.api.nvim_win_get_config(win).relative ~= ""
    end, vim.api.nvim_tabpage_list_wins(0))
  end

  it("never takes Claire's portrait along", function()
    local player = require("yggdrasil.voice.motion.player")
    local show, close = player.show, player.close
    local shown
    rawset(player, "show", function(win)
      shown = win
    end)
    rawset(player, "close", function(slot)
      shown = slot ~= "hud_face" and shown or nil
      close(slot)
    end)
    require("yggdrasil.hud.world").layout("atlas")
    require("yggdrasil.hud").open(true)
    local hud = vim.api.nvim_get_current_win()
    vim.cmd.tabnew()
    vim.api.nvim_exec_autocmds("VimResized", {})
    vim.wait(300)
    local stayed = shown == nil and #floats() == 0
    vim.api.nvim_set_current_win(hud)
    vim.wait(300)
    local again = shown
    rawset(player, "show", show)
    rawset(player, "close", close)
    assert.is_true(stayed)
    assert.is_true(again == nil or again == hud)
  end)

  it("leaves a terminal without the long line ruler", function()
    local group = vim.api.nvim_create_augroup("ruler_spec", { clear = true })
    require("yggdrasil.chrome.ruler").setup(group)
    vim.cmd.tabnew()
    vim.wo[0][0].wrap = false
    require("yggdrasil.chrome.ruler").draw(vim.api.nvim_get_current_win())
    assert.equal(1, #vim.fn.getmatches())
    vim.fn.jobstart({ "true" }, { term = true })
    assert.equal(0, #vim.fn.getmatches())
    vim.api.nvim_del_augroup_by_id(group)
  end)
end)
