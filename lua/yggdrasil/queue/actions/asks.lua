-- Tells a comment that asks you for something from one that only names you. A comment is cut where it
-- turns to somebody else, so a question for a teammate never becomes yours. Pure logic only.
local document = require("yggdrasil.jira.actions.document")

local M = {}

-- what a request sounds like without a question mark, as Lua patterns over lowercase words
local REQUESTS = {
  "%f[%a]please%f[%A]",
  "%f[%a]pleas%f[%A]",
  "%f[%a]pl[sz]%f[%A]",
  "%f[%a]can you%f[%A]",
  "%f[%a]could you%f[%A]",
  "%f[%a]would you%f[%A]",
  "%f[%a]can we%f[%A]",
  "%f[%a]could we%f[%A]",
  "%f[%a]needs? you%f[%A]",
  "%f[%a]needs? your%f[%A]",
  "waiting [fo][on]r? you",
  "ready for y?o?u?r? ?review",
  "let me know",
  "por favor",
  "%f[%a]puedes%f[%A]",
  "%f[%a]podemos%f[%A]",
  "podrías",
}

---@class QueuePart
---@field to table<string, boolean> who it speaks to, empty for everybody
---@field text string
---@field urls string[]
---@field copied boolean
---@field named? string the last teammate named inside it

local function part(to)
  return { to = to and { [to] = true } or {}, text = "", urls = {}, copied = false }
end

local function has_words(text)
  return text:gsub("%f[%a]and%f[%A]", ""):find("[%w\128-\255]") ~= nil
end

local function mid_sentence(text)
  local last = text:gsub("[ \t]+$", ""):sub(-1)
  return has_words(text) and not last:find("[%.!%?:\n]")
end

-- two names side by side share what follows, and a teammate named inside a sentence is part of it
local function name(parts, token, account)
  local now = parts[#parts]
  if token.id ~= account and mid_sentence(now.text) then
    now.text = now.text .. (token.text or "")
    now.named = token.text
    return
  end
  if next(now.to) and not has_words(now.text) then
    now.to[token.id or ""] = true
    return
  end
  local new = part(token.id or "")
  new.copied = now.text:lower():find("%f[%a]cc[%s%p]*$") ~= nil
  table.insert(parts, new)
end

---@return QueuePart[]
local function split(tokens, account)
  local parts = { part() }
  for _, token in ipairs(tokens) do
    if token.kind == "mention" then
      name(parts, token, account)
    elseif not token.quoted then
      local now = parts[#parts]
      now.text = now.text .. (token.kind == "break" and "\n" or token.text or "")
      if token.url then
        table.insert(now.urls, token.url)
      end
    end
  end
  return parts
end

local function sentences(text)
  -- a mark written after a space still ends the sentence before it
  text = text:gsub("%s+([%?!])", "%1"):gsub("([%.%?!])%s+", "%1\n")
  return vim.tbl_filter(function(line)
    return line ~= ""
  end, vim.tbl_map(vim.trim, vim.split(text, "\n", { plain = true })))
end

--- Whether a sentence asks for something.
---@param sentence string
---@return boolean
function M.requests(sentence)
  local said = sentence:lower():gsub("https?://%S+", "")
  -- a polite goodbye asks for nothing
  said = said:gsub("p?l?e?a?s?e? ?let me know if.*", "")
  if said:find("?", 1, true) then
    return true
  end
  for _, pattern in ipairs(REQUESTS) do
    if said:find(pattern) then
      return true
    end
  end
  return false
end

local function first_request(text)
  return vim.iter(sentences(text)):find(M.requests)
end

local function pull_in(scope)
  if not scope.text:lower():find("review", 1, true) then
    return nil
  end
  local places = vim.list_extend(vim.list_extend({}, scope.urls), { scope.text })
  for _, place in ipairs(places) do
    local url = place:match("https://github%.com/[%w._-]+/[%w._-]+/pull/%d+")
    if url then
      return url
    end
  end
end

-- a name alone at the end calls you to what was said to everybody before it
local function scope_of(parts, index)
  local mine, before = parts[index], parts[index - 1]
  if has_words(mine.text) or not before or next(before.to) then
    return mine
  end
  -- "is that ok, Leon?" was already asked to Leon
  if before.named and before.text:gsub("%s+%?", "?"):find(before.named .. "?", 1, true) then
    return mine
  end
  return { text = before.text .. mine.text, urls = before.urls }
end

--- What a comment asks of an account, nil when it asks nothing of it.
---@param body any Jira's document
---@param account string
---@return { ask: string, review?: string }|nil
function M.of(body, account)
  local parts = split(document.tokens(body), account)
  for index, mine in ipairs(parts) do
    if mine.to[account] and not mine.copied then
      local scope = scope_of(parts, index)
      local ask = first_request(scope.text)
      if ask then
        return { ask = ask, review = pull_in(scope) }
      end
    end
  end
end

return M
