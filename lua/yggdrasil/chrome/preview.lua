-- A live preview of the active character's surfaces, ornaments and condition states.
local M = {}

--- Opens a character card using the same panel and notification renderers as the editor.
function M.show()
  local skin = require("yggdrasil.skin")
  local profile = skin.presentation()
  local surface = profile.surface
  if not surface then
    vim.notify(
      "This skin has no character surface. Choose a role with :Region.",
      vim.log.levels.INFO
    )
    return
  end
  local actions = require("yggdrasil.chrome.actions.surface")
  local width = math.max(1, math.min(64, vim.o.columns - 8))
  local body = {
    "",
    "  Every window wears the character's colors.",
    "  Save, edit and clear errors to watch the instrument respond.",
    "",
  }
  local marks = {}
  for _, state in ipairs({ "fine", "changed", "saved", "warning", "error" }) do
    local text, group = actions.instrument(surface, state, 1)
    body[#body + 1] = "  " .. text
    marks[#marks + 1] = { row = #body + 1, group = group }
  end
  body[#body + 1] = ""
  body[#body + 1] = "  :Region changes the character. :Motion stills the entrance."
  local lines = actions.lines(body, profile.notify.caption, width, surface)
  local win, buf = require("yggdrasil.ui.panel").open({
    title = require("yggdrasil.themes").current().character or "Character UI",
    lines = lines,
    width = width,
    height = #lines,
    footer = "q close",
  })
  vim.wo[win].cursorline = false
  local ns = vim.api.nvim_create_namespace("YggSurfacePreview")
  for _, mark in ipairs(marks) do
    vim.api.nvim_buf_set_extmark(buf, ns, mark.row, 2, {
      end_col = #lines[mark.row + 1],
      hl_group = mark.group,
    })
  end
  require("yggdrasil.chrome.surface").decorate(buf, surface, width)
  vim.notify(
    "The room is clear. Your next move is ready.",
    vim.log.levels.INFO,
    { title = "All clear" }
  )
end

--- Registers the preview command alongside the chrome module.
function M.setup()
  vim.api.nvim_create_user_command(
    "YggUiPreview",
    M.show,
    { desc = "Preview the character's editor surfaces" }
  )
end

return M
