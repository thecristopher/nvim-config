-- A live preview of the active character's surfaces, ornaments and condition states.
local M = {}
local api = vim.api
local actions = require("yggdrasil.chrome.actions.surface")
local surface = require("yggdrasil.chrome.surface")
local panel = require("yggdrasil.ui.panel")
local fit = require("yggdrasil.ui.text").fit
local ns = api.nvim_create_namespace("YggSurfacePreview")

local function card(profile)
  local style = profile.surface
  local width = math.max(1, math.min(64, vim.o.columns - 8))
  local small = style.compact and width < 62
  local body = small and { "", "  Edit or save.", "" }
    or {
      "",
      "  Every window wears the character's colors.",
      "  Save, edit and clear errors to watch the instrument respond.",
      "",
    }
  local marks = {}
  for _, state in ipairs({ "fine", "changed", "saved", "warning", "error" }) do
    local text, group = actions.instrument(style, state, 1)
    body[#body + 1] = "  " .. text
    marks[#marks + 1] = { row = #body, group = group }
  end
  body[#body + 1] = ""
  if small then
    body[#body + 1] = "  :Region switch"
    body[#body + 1] = "  :Motion toggle"
    for i, line in ipairs(body) do
      body[i] = fit(line, width)
    end
  else
    body[#body + 1] = "  :Region changes the character. :Motion stills the entrance."
  end
  return {
    title = require("yggdrasil.themes").current().character or "Character UI",
    lines = vim.list_extend({ (actions.stroke(style, width, 1)) }, body),
    width = width,
    marks = marks,
    style = style,
  }
end

local function paint(buf, view)
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, mark in ipairs(view.marks) do
    local last = #view.lines[mark.row + 1]
    api.nvim_buf_set_extmark(buf, ns, mark.row, math.min(2, last), {
      end_col = last,
      hl_group = mark.group,
    })
  end
  surface.decorate(buf, view.style, view.width)
end

local function redraw(win, buf, view)
  local skin = require("yggdrasil.skin")
  surface.stop(win)
  local place = panel.geometry(vim.o.columns, vim.o.lines, view.width, #view.lines)
  place.border = skin.border()
  api.nvim_win_set_config(win, panel.captions(place, skin.title(view.title), "q close"))
  vim.bo[buf].modifiable = true
  api.nvim_buf_set_lines(buf, 0, -1, false, view.lines)
  vim.bo[buf].modifiable = false
  paint(buf, view)
end

local function watch(win, buf, view, sample)
  local group = api.nvim_create_augroup("YggPreview" .. buf, { clear = true })
  local function refresh(ev)
    if not api.nvim_win_is_valid(win) or api.nvim_win_get_buf(win) ~= buf then
      return
    end
    local profile = require("yggdrasil.skin").presentation()
    local style = profile.surface
    if not view.style.compact and not (style and style.compact) then
      return
    end
    if ev.event == "User" and sample and package.loaded["snacks.notifier"] then
      require("snacks.notifier").hide(sample)
      sample = nil
    end
    if not style then
      return api.nvim_win_close(win, true)
    end
    view = card(profile)
    redraw(win, buf, view)
  end
  api.nvim_create_autocmd("User", {
    group = group,
    pattern = { "YggdrasilRegionSettled", "YggdrasilFranchise" },
    callback = refresh,
  })
  api.nvim_create_autocmd("VimResized", { group = group, callback = refresh })
  api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    once = true,
    callback = function()
      api.nvim_del_augroup_by_id(group)
    end,
  })
end

--- Opens a character card using the same panel and notification renderers as the editor.
function M.show()
  local profile = require("yggdrasil.skin").presentation()
  if not profile.surface then
    vim.notify(
      "This skin has no character surface. Choose a role with :Region.",
      vim.log.levels.INFO,
      { title = "Interface" }
    )
    return
  end
  local view = card(profile)
  local win, buf = panel.open(view)
  vim.wo[win].cursorline = false
  paint(buf, view)
  local sample = vim.notify(
    "The room is clear. Your next move is ready.",
    vim.log.levels.INFO,
    { title = "All clear" }
  )
  watch(win, buf, view, sample)
end

--- Registers the preview command alongside the chrome module.
function M.setup()
  api.nvim_create_user_command(
    "YggUiPreview",
    M.show,
    { desc = "Preview the character's editor surfaces" }
  )
end

return M
