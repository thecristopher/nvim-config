-- The trail Claude leaves in one turn: every edit reloads its buffer if it is open, the lines it
-- landed on glow in the region's accent and fade like a yank, keep the lore's trail glyph in the
-- sign column until the next prompt, and light the file in the tree. :Trail (<leader>acj) walks
-- them in a picker. An edit about to land on a buffer with unsaved changes warns first.
local actions = require("yggdrasil.summon.actions.trail")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_summon_trail")
local glow_ns = vim.api.nvim_create_namespace("yggdrasil_summon_glow")

-- how long a fresh edit glows
M.GLOW_MS = 1400

local trail = {}
-- the signs each Claude left, so its next prompt takes back only its own
local signs = {}

--- The marks of the turn so far, oldest first.
---@return { file: string, first: integer, last: integer }[]
function M.marks()
  return trail
end

local function buffer_of(file)
  local buf = vim.fn.bufnr(vim.fs.normalize(file))
  if buf > 0 and vim.api.nvim_buf_is_loaded(buf) then
    return buf
  end
  return nil
end

local function define_glow()
  local p = require("yggdrasil.themes").palette()
  local blend = require("yggdrasil.themes.actions").blend
  vim.api.nvim_set_hl(0, "YggTrail", { bg = blend(p.yellow, p.base, 0.32) })
  vim.api.nvim_set_hl(0, "YggTrailSign", { fg = p.yellow })
end

local function glow(buf, ranges, session)
  define_glow()
  vim.api.nvim_buf_clear_namespace(buf, glow_ns, 0, -1)
  local glyph = require("yggdrasil.franchise").current().claude.glyphs.trail
  for _, range in ipairs(ranges) do
    pcall(vim.api.nvim_buf_set_extmark, buf, glow_ns, range.first - 1, 0, {
      end_row = range.last,
      hl_group = "YggTrail",
      hl_eol = true,
      priority = 150,
    })
    local signed, id = pcall(vim.api.nvim_buf_set_extmark, buf, ns, range.first - 1, 0, {
      sign_text = glyph,
      sign_hl_group = "YggTrailSign",
    })
    if signed then
      signs[session] = signs[session] or {}
      table.insert(signs[session], { buf = buf, id = id })
    end
  end
  local base = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
  require("yggdrasil.motion").fade_hl("YggTrail", { bg = base.bg }, { duration = M.GLOW_MS })
  vim.defer_fn(function()
    if vim.api.nvim_buf_is_valid(buf) then
      vim.api.nvim_buf_clear_namespace(buf, glow_ns, 0, -1)
    end
  end, M.GLOW_MS + 100)
end

local function clear_signs(session)
  for _, sign in ipairs(signs[session] or {}) do
    if vim.api.nvim_buf_is_valid(sign.buf) then
      vim.api.nvim_buf_del_extmark(sign.buf, ns, sign.id)
    end
  end
  signs[session] = nil
end

local function warn_collision(event)
  local buf = buffer_of(event.file)
  if not actions.collides(event, buf ~= nil and vim.bo[buf].modified) then
    return
  end
  local file = vim.fn.fnamemodify(event.file, ":~:.")
  vim.notify(
    require("yggdrasil.franchise").line("summon.collision", { file = file }),
    vim.log.levels.WARN,
    {
      title = require("yggdrasil.skin").title(require("yggdrasil.franchise").line("summon.menu")),
    }
  )
end

local function landed(event, session)
  local buf = buffer_of(event.file)
  local lines = {}
  if buf then
    -- the file changed on disk, the buffer catches up before the lines are found
    pcall(vim.cmd.checktime, buf)
    lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  end
  local ranges = actions.ranges_for(lines, event)
  if #ranges == 0 and not buf then
    ranges = { { first = 1, last = 1 } }
  end
  trail = actions.add(trail, event.file, ranges, session)
  if buf and #ranges > 0 then
    glow(buf, ranges, session)
  end
  if package.loaded["yggdrasil.tree"] and package.loaded["neo-tree"] then
    pcall(require("yggdrasil.tree").glow, vim.fs.normalize(event.file))
  end
end

--- Follows Claude's events: a new prompt starts that Claude's trail over, an edit adds to it.
---@param event table
---@param _state table
function M.on_event(event, _state)
  local session = require("yggdrasil.summon.actions.sessions").key(event)
  if event.hook == "UserPromptSubmit" then
    trail = actions.without(trail, session)
    return clear_signs(session)
  end
  if not event.file then
    return
  end
  if event.hook == "PreToolUse" then
    return warn_collision(event)
  end
  if event.hook == "PostToolUse" then
    landed(event, session)
  end
end

--- Opens the turn's trail in a picker, <C-q> sends it to the quickfix list.
function M.pick()
  local franchise = require("yggdrasil.franchise")
  if #trail == 0 then
    return vim.notify(
      franchise.line("summon.trail_empty"),
      vim.log.levels.INFO,
      { title = "Summon" }
    )
  end
  local items = {}
  for index = #trail, 1, -1 do
    local mark = trail[index]
    table.insert(items, {
      file = mark.file,
      pos = { mark.first, 0 },
      end_pos = { mark.last, 0 },
      text = ("%s:%d"):format(vim.fn.fnamemodify(mark.file, ":~:."), mark.first),
    })
  end
  Snacks.picker.pick({
    source = "claude_trail",
    title = require("yggdrasil.skin").title(franchise.line("summon.trail")),
    items = items,
    format = "file",
  })
end

return M
