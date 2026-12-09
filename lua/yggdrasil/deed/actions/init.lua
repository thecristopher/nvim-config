-- What a piece of work solved and how big it was, so a new PR is celebrated for what it does
-- instead of for its branch's name. Pure logic only.
local M = {}

-- the kinds of work a PR can ship, each with its own celebration
M.KINDS = { "fix", "feature", "release", "polish" }

-- the kind a branch prefix promises when the draft names none
M.BRANCH_KINDS = {
  bugfix = "fix",
  hotfix = "fix",
  feature = "feature",
  release = "release",
  refactor = "polish",
  chore = "polish",
  docs = "polish",
  test = "polish",
}

-- lines changed from which a PR reads as medium, large and epic
M.SIZES =
  { { name = "epic", from = 1000 }, { name = "large", from = 300 }, { name = "medium", from = 50 } }

---The kind of work a PR ships: the one its draft named when it is known, else the one its branch
---prefix promises, else a feature.
---@param claimed string|nil the KIND the draft answered
---@param branch string|nil like bugfix/SPLT-2621-aimatch-image-ads
---@return string kind one of M.KINDS
function M.kind(claimed, branch)
  claimed = claimed and claimed:lower()
  if claimed and vim.tbl_contains(M.KINDS, claimed) then
    return claimed
  end
  local prefix = branch and branch:match("^(%w+)/")
  return M.BRANCH_KINDS[prefix] or "feature"
end

---Reads git diff --shortstat.
---@param text string|nil like " 3 files changed, 120 insertions(+), 8 deletions(-)"
---@return { files: integer, added: integer, removed: integer }
function M.shortstat(text)
  text = text or ""
  return {
    files = tonumber(text:match("(%d+) files? changed")) or 0,
    added = tonumber(text:match("(%d+) insertions?%(%+%)")) or 0,
    removed = tonumber(text:match("(%d+) deletions?%(%-%)")) or 0,
  }
end

---How big a change is by the lines it touches.
---@param stat { added: integer, removed: integer }
---@return string size small, medium, large or epic
function M.size(stat)
  local changed = stat.added + stat.removed
  for _, size in ipairs(M.SIZES) do
    if changed >= size.from then
      return size.name
    end
  end
  return "small"
end

---The voice moment that celebrates a kind of work.
---@param kind string one of M.KINDS
---@return string moment like shipped_fix
function M.moment(kind)
  return "shipped_" .. kind
end

---Every celebration moment, for the voice and the studio.
---@return string[]
function M.moments()
  return vim.tbl_map(M.moment, M.KINDS)
end

---The banner a PR earns: the great one for a release or a big change, felled for the rest.
---@param kind string
---@param size string
---@return string banner kind
function M.banner(kind, size)
  if kind == "release" or size == "large" or size == "epic" then
    return "great"
  end
  return "felled"
end

return M
