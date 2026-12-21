-- GitHub is the source of truth for both the viewer and published decisions.
local M = {}
local query = [[
query($owner:String!, $repo:String!, $number:Int!, $endCursor:String) {
  viewer { login }
  repository(owner:$owner, name:$repo) {
    pullRequest(number:$number) {
      url state title headRefName headRefOid author { login }
      reviews(first:100, after:$endCursor) {
        pageInfo { hasNextPage endCursor }
        nodes {
          id state submittedAt body url author { login } commit { oid }
          comments(first:5) { nodes { path body } }
        }
      }
    }
  }
}]]

local function login(author)
  return type(author) == "table" and author.login or nil
end

local function published(review, viewer)
  return login(review.author) == viewer
    and type(review.submittedAt) == "string"
    and (
      review.state == "APPROVED"
      or review.state == "CHANGES_REQUESTED"
      or review.state == "COMMENTED"
    )
end

--- Resolves the viewer's latest review and their latest decisive review on this head.
---@param pages table[]
---@param url string
---@return table
function M.snapshot(pages, url)
  local first = pages[1].data
  local viewer = assert(login(first.viewer))
  local pr = first.repository.pullRequest
  assert(pr.url == url and pr.headRefOid:match("^%x+$") and type(pr.state) == "string")
  local item = {
    url = url,
    viewer = viewer,
    author = login(pr.author),
    head = pr.headRefOid,
    open = pr.state == "OPEN",
    title = pr.title,
    branch = pr.headRefName,
  }
  for index, page in ipairs(pages) do
    local current = page.data.repository.pullRequest
    assert(
      not page.errors
        and login(page.data.viewer) == viewer
        and current.headRefOid == item.head
        and current.state == pr.state
        and current.url == url
    )
    assert(current.reviews.pageInfo.hasNextPage == (index < #pages))
    for _, review in ipairs(current.reviews.nodes) do
      if published(review, viewer) then
        item.previous = review
        if type(review.commit) == "table" and review.commit.oid == item.head then
          item.reviewed = true
          if review.state ~= "COMMENTED" then
            item.decision = review
          end
        end
      end
    end
  end
  return item
end

--- Loads all review pages without relying on the active repo or its checkout.
---@param url string
---@param done fun(item:table?,err:string?)
function M.read(url, done)
  local owner, repo, number =
    url:match("^https://github%.com/([%w%-]+)/([%w._%-]+)/pull/([1-9]%d*)$")
  if not number then
    return done(nil, "Expected a GitHub pull request URL")
  end
  if vim.fn.executable("gh") == 0 then
    return done(nil, "GitHub CLI is required")
  end
  vim.system(
    {
      "gh",
      "api",
      "graphql",
      "--hostname",
      "github.com",
      "--paginate",
      "--slurp",
      "-f",
      "query=" .. query,
      "-f",
      "owner=" .. owner,
      "-f",
      "repo=" .. repo,
      "-F",
      "number=" .. number,
    },
    { text = true, timeout = 25000 },
    vim.schedule_wrap(function(result)
      local ok, item = pcall(function()
        assert(result.code == 0)
        return M.snapshot(vim.json.decode(result.stdout), url)
      end)
      if not ok then
        return done(nil, "Could not verify GitHub review history for " .. url)
      end
      done(item)
    end)
  )
end

--- Builds a Claude slash command from validated GitHub identifiers only.
---@param item table
---@return string?
function M.prompt(item)
  if not item.open or item.reviewed or item.author == item.viewer then
    return
  end
  local prior = item.previous
  local extra = ""
  if prior and type(prior.commit) == "table" and prior.commit.oid:match("^%x+$") then
    extra = " --recheck previous " .. prior.commit.oid
  end
  return ("/pr-review %s%s Head %s. Verify this head. Review only, ask before publishing. Include a concise summary in the review body. Leave Jira writes to Neovim."):format(
    item.url,
    extra,
    item.head
  )
end
return M
