-- How the statusline shares its cells: it measures every piece on screen, so the branch and the path
-- take what is really left and lualine never cuts the bar with a "<". Also the count of the matches
-- of the search still lit.
local actions = require("yggdrasil.chrome.actions")

local M = {}

-- the pieces that say something only sometimes, each with the tier it waits for
local PIECES = {
  { module = "yggdrasil.next" },
  { module = "yggdrasil.expedition" },
  { module = "yggdrasil.ci", tier = "ci" },
  { module = "yggdrasil.threads", tier = "threads" },
  { module = "yggdrasil.reviews", tier = "reviews" },
  { module = "yggdrasil.music", tier = "music" },
  { module = "yggdrasil.approval.heart", tier = "approval" },
}
-- a big file counts for as long as this and then says "999+", so moving never waits for it
local SEARCH_TIMEOUT_MS, SEARCH_MAX = 20, 999

-- a question open is worth its cells at any width, or nothing on a narrow screen would tell it
local function asks(piece)
  return piece == "approval" and require("yggdrasil.approval").waiting()
end

---Whether a piece shows in this window, by its tier and by what the buffer is. The heart stays at any
---width while the character waits for an answer.
---@param piece string a key of STATUSLINE_MIN
---@return boolean
function M.shows(piece)
  return (actions.shows(piece, vim.o.columns) or asks(piece))
    and actions.in_context(piece, vim.bo.buftype, vim.bo.filetype, vim.fn.mode())
end

local function taken()
  local cursor = vim.api.nvim_win_get_cursor(0)
  local texts = {
    require("yggdrasil.chrome").label(),
    actions.position(("%3d:%-2d"):format(cursor[1], cursor[2] + 1)),
    actions.diagnostics_text(vim.diagnostic.count(0)),
    M.search(),
  }
  for _, piece in ipairs(PIECES) do
    if not piece.tier or M.shows(piece.tier) then
      table.insert(texts, require(piece.module).statusline())
    end
  end
  return actions.bar_width(texts)
end

-- the branch drawn last, which the bar draws before the path that has to make room for it
local drawn_branch = ""

---The columns the branch and the path get in the statusline as it is now.
---@return { branch: integer, path: integer }
function M.room()
  local branch = M.shows("branch") and drawn_branch or ""
  return actions.bar_room(vim.o.columns, taken(), vim.fn.strdisplaywidth(branch))
end

---The branch's name, as much of it as the bar has room for.
---@param name string
---@return string
function M.branch(name)
  drawn_branch = name
  if name == "" then
    return name
  end
  return actions.short_branch(name, M.room().branch)
end

local counted = { key = nil, text = "" }

---Which match of the lit search the cursor is on, counted again only when the cursor,
---the text or the search changed.
---@return string like "󰍉 3/12", empty while no search is lit or outside a file
function M.search()
  if vim.v.hlsearch == 0 or not actions.names_itself(vim.bo.buftype) then
    return ""
  end
  local cursor = vim.api.nvim_win_get_cursor(0)
  local key = table.concat({
    vim.api.nvim_get_current_buf(),
    vim.b.changedtick,
    cursor[1],
    cursor[2],
    vim.fn.getreg("/"),
  }, ":")
  if counted.key ~= key then
    -- a half written pattern is an error for searchcount, and nothing to count yet
    local ok, count = pcall(vim.fn.searchcount, {
      maxcount = SEARCH_MAX,
      timeout = SEARCH_TIMEOUT_MS,
    })
    counted = { key = key, text = ok and actions.search_label(count) or "" }
  end
  return counted.text
end

return M
