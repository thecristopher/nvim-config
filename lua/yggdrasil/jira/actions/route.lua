-- Which clone a ticket belongs to, from the repositories its evidence names. Pure logic only.
local document = require("yggdrasil.jira.actions.document")

local M = {}

--- The clone every name leads to, nil when none or more than one fits.
---@param names string[] repository names
---@param clones string[] paths of the local repositories
---@return string|nil
function M.only_clone(names, clones)
  local wanted = {}
  for _, name in ipairs(names) do
    wanted[name:lower()] = true
  end
  local found
  for _, dir in ipairs(clones) do
    if wanted[vim.fs.basename(dir):lower()] then
      if found and found ~= dir then
        return nil
      end
      found = dir
    end
  end
  return found
end

--- The clone of an analysis that names a single repository. One of several is never picked, even
--- when only that one is cloned.
---@param analysis any
---@param clones string[]
---@return string|nil
function M.from_analysis(analysis, clones)
  local names = type(analysis) == "table" and analysis.repos
  if type(names) ~= "table" or #names ~= 1 or type(names[1]) ~= "string" then
    return nil
  end
  return M.only_clone(names, clones)
end

--- The repositories a Jira document links on GitHub, as links or as plain text.
---@param body any
---@return string[]
function M.linked_repos(body)
  local names, seen = {}, {}
  for _, token in ipairs(document.tokens(body)) do
    for _, text in ipairs({ token.url or "", token.text or "" }) do
      for name in text:gmatch("github%.com[/:][%w_.-]+/([%w_.-]+)") do
        name = name:gsub("%.+$", ""):gsub("%.git$", "")
        if name ~= "" and not seen[name:lower()] then
          seen[name:lower()] = true
          table.insert(names, name)
        end
      end
    end
  end
  return names
end

-- what a title says between brackets, or any of its words written like a repository's name
local function named_in(title)
  local tags, words = {}, {}
  for tag in title:gmatch("%[([%w_.-]+)%]") do
    table.insert(tags, tag)
  end
  for word in title:gmatch("[%w_.-]+") do
    if word:find("[-_]") then
      table.insert(words, word)
    end
  end
  return tags, words
end

--- The clone a ticket's own fields lead to: its title first, where an analysis leaves the main
--- repository, then its labels and last the links in its description.
---@param fields any
---@param clones string[]
---@return string|nil
function M.from_fields(fields, clones)
  if type(fields) ~= "table" then
    return nil
  end
  local tags, words = named_in(type(fields.summary) == "string" and fields.summary or "")
  local labels = type(fields.labels) == "table" and fields.labels or {}
  for _, names in ipairs({ tags, words, labels, M.linked_repos(fields.description) }) do
    local dir = M.only_clone(names, clones)
    if dir then
      return dir
    end
  end
end

--- The clones to offer, the suggested one first.
---@param clones string[]
---@param suggested? string
---@return string[]
function M.offer(clones, suggested)
  if not suggested then
    return clones
  end
  local others = vim.tbl_filter(function(dir)
    return dir ~= suggested
  end, clones)
  return vim.list_extend({ suggested }, others)
end

return M
