-- The PRs waiting on your review: what gh search says, which ones are new and how the statusline
-- shows them. Pure logic only.
local M = {}

-- asked while nvim has the focus, a review request is never urgent to the second
M.POLL_MS = 5 * 60 * 1000
M.GLYPH = "󰈈"
M.FIELDS = "number,title,repository,url,author,updatedAt,isDraft"

--- The open PRs from `gh search prs --json` with M.FIELDS, oldest request last.
---@param stdout string|nil
---@return { number: integer, title: string, repo: string, url: string, author: string, draft: boolean }[]|nil
function M.parse(stdout)
  local ok, prs = pcall(vim.json.decode, stdout or "")
  if not ok or type(prs) ~= "table" then
    return nil
  end
  return vim.tbl_map(function(pr)
    local repo = pr.repository or {}
    return {
      number = pr.number or 0,
      title = pr.title or "",
      repo = repo.nameWithOwner or repo.name or "",
      url = pr.url or "",
      author = (pr.author or {}).login or "",
      draft = pr.isDraft == true,
    }
  end, prs)
end

--- The requests in `after` that were not in `before`. The first answer has nothing to compare
--- with, so it brings nothing new: those requests were waiting before nvim started.
---@param before { url: string }[]|nil
---@param after { url: string }[]|nil
---@return { url: string }[]
function M.fresh(before, after)
  if not before or not after then
    return {}
  end
  local known = {}
  for _, pr in ipairs(before) do
    known[pr.url] = true
  end
  return vim.tbl_filter(function(pr)
    return not known[pr.url]
  end, after)
end

--- The statusline text, empty when nothing waits.
---@param prs table[]|nil
---@return string
function M.label(prs)
  if not prs or #prs == 0 then
    return ""
  end
  return ("%s %d"):format(M.GLYPH, #prs)
end

--- One picker row: the repo's short name, the number, the title and who asks.
---@param pr { number: integer, title: string, repo: string, author: string, draft: boolean }
---@return string
function M.row(pr)
  local repo = pr.repo:match("([^/]+)$") or pr.repo
  local draft = pr.draft and " (draft)" or ""
  return ("%s#%d %s%s  ·  %s"):format(repo, pr.number, pr.title, draft, pr.author)
end

return M
