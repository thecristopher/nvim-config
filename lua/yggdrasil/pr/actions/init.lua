-- The PR draft's pure logic: the prompt Claude drafts from, its answer split into title and body,
-- the push a branch needs first and the gh command that publishes it.
local M = {}

--- The prompt Claude drafts the PR from.
---@param opts { branch: string, base: string, style: string[], vibe: string, log: string, diff: string }
---@return string
function M.prompt(opts)
  local lines = {
    ("Draft a GitHub pull request for merging branch `%s` into `%s`."):format(
      opts.branch,
      opts.base
    ),
    "Use the commit log and diff below for context.",
    "",
  }
  vim.list_extend(lines, opts.style)
  vim.list_extend(lines, {
    "",
    require("yggdrasil.commit.actions").vibe_line(opts.vibe, "opener"),
    "",
    "Commits (oldest first):",
    opts.log,
    "",
    "Diff:",
    opts.diff,
    "",
    "Respond with EXACTLY this format and nothing else (no code fences, no preamble):",
    ("TITLE: [%s] <short description of the work, no trailing period, under 72 chars>"):format(
      opts.branch
    ),
    "KIND: <fix, feature, release or polish: what this work mostly is, polish for refactors, tests, docs and chores>",
    "DEED: <what this work solves or delivers, as a short lowercase noun phrase a friend would say out loud, under 8 words, no branch, no ticket, no trailing period, like the race in the login form>",
    "===",
    "<1 to 2 casual sentences about what this PR does and why>",
    "",
    "## What changed",
    "- <specific thing that was done>",
    "- <specific thing that was done>",
  })
  return table.concat(lines, "\n")
end

-- the KIND and DEED lines of the head, nil when the draft left them out
local function deed_of(head)
  local kind = head:match("\nKIND:%s*([^\n]*)")
  local deed = head:match("\nDEED:%s*([^\n]*)")
  deed = deed and vim.trim(deed):gsub("%.$", "")
  return {
    kind = kind and vim.trim(kind) ~= "" and vim.trim(kind) or nil,
    deed = deed ~= "" and deed or nil,
  }
end

--- Splits Claude's answer into title and body: the TITLE: and === format, or the first line.
--- The KIND and DEED lines between them tell what the work solved, for its celebration.
---@param text string
---@return string title
---@return string body
---@return Deed deed what the work solved, its stat filled in later by the caller
function M.parse_draft(text)
  local head, body = text:match("(TITLE:.-)\n===\n?(.*)")
  if not head then
    local title, rest = text:match("^(.-)\n(.*)")
    return vim.trim(title or text), vim.trim(rest or ""), {}
  end
  local title = head:match("^TITLE:%s*([^\n]*)")
  return vim.trim(title), vim.trim(body or ""), deed_of(head)
end

--- The git arguments of the diff the preview shows, names with accents written as they are.
---@param range string like origin/main...feature/vows
---@return string[]
function M.preview_args(range)
  return {
    "-c",
    "core.quotepath=false",
    "--no-pager",
    "diff",
    "--no-color",
    "--no-ext-diff",
    "--diff-filter=u",
    range,
  }
end

--- The title and body in the edited draft: the first line, then everything after the blank one.
---@param lines string[]
---@return string title, string body
function M.read_draft(lines)
  return vim.trim(lines[1] or ""), vim.trim(table.concat(vim.list_slice(lines, 3), "\n"))
end

--- The push a branch needs before GitHub can see it, and the question asked first.
---@param branch string
---@param has_upstream boolean
---@param ahead integer commits not pushed yet
---@return string[]|nil command nil when everything is already there
---@return string|nil question
function M.push_plan(branch, has_upstream, ahead)
  local ref = "refs/heads/" .. branch
  if not has_upstream then
    local asked = ("Branch '%s' has no upstream. Push to origin now?"):format(branch)
    return { "git", "push", "-u", "origin", ref .. ":" .. ref }, asked
  end
  if ahead == 0 then
    return nil, nil
  end
  return { "git", "push", "origin", ref .. ":" .. ref },
    ("Push %d unpushed commit(s) on '%s' to origin now?"):format(ahead, branch)
end

--- The gh command that edits the open PR or creates a new one.
---@param ctx { base: string, branch: string, pr: { number: integer }|nil }
---@param title string
---@param body_file string
---@return string[]
function M.gh_command(ctx, title, body_file)
  if ctx.pr then
    return {
      "gh",
      "pr",
      "edit",
      tostring(ctx.pr.number),
      "--title",
      title,
      "--body-file",
      body_file,
    }
  end
  return {
    "gh",
    "pr",
    "create",
    "--title",
    title,
    "--body-file",
    body_file,
    "--base",
    ctx.base,
    "--head",
    ctx.branch,
  }
end

--- The address of the PR `gh pr create` printed, nil when it printed none: gh may print a warning
--- before it, so the first pull request address wins.
---@param output string|nil
---@return string|nil
function M.pr_url(output)
  return (output or ""):match("https://%S+/pull/%d+")
end

return M
