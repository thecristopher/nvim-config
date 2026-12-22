-- Reads Jira's rich text, a tree of nodes, as a flat run of tokens or as plain lines. Pure logic only.
local M = {}

---@class JiraToken
---@field kind "text"|"mention"|"link"|"break"
---@field text? string
---@field id? string the account a mention names
---@field url? string where a link goes
---@field quoted? boolean said by someone else, or code

local QUOTES = { blockquote = true, codeBlock = true }
local BLOCKS = { paragraph = true, heading = true, codeBlock = true, rule = true }

local function href(node)
  for _, mark in ipairs(type(node.marks) == "table" and node.marks or {}) do
    if mark.type == "link" and type(mark.attrs) == "table" then
      return mark.attrs.href
    end
  end
end

local LEAVES = {
  text = function(node)
    local url = href(node)
    return { kind = url and "link" or "text", text = node.text, url = url }
  end,
  mention = function(_, attrs)
    return { kind = "mention", text = attrs.text or "", id = attrs.id }
  end,
  inlineCard = function(_, attrs)
    return { kind = "link", text = attrs.url, url = attrs.url }
  end,
  emoji = function(_, attrs)
    return { kind = "text", text = attrs.text or "" }
  end,
  media = function()
    return { kind = "text", text = "[attachment]" }
  end,
  hardBreak = function()
    return { kind = "break" }
  end,
}
LEAVES.blockCard = LEAVES.inlineCard

local function walk(node, found, quoted)
  if type(node) ~= "table" then
    return found
  end
  local leaf = LEAVES[node.type]
  if leaf then
    local token = leaf(node, type(node.attrs) == "table" and node.attrs or {})
    token.quoted = quoted or nil
    token.text = type(token.text) == "string" and token.text or nil
    table.insert(found, token)
    return found
  end
  if node.type == "listItem" then
    table.insert(found, { kind = "text", text = "• ", quoted = quoted or nil })
  end
  for _, child in ipairs(type(node.content) == "table" and node.content or {}) do
    walk(child, found, quoted or QUOTES[node.type])
  end
  if BLOCKS[node.type] then
    table.insert(found, { kind = "break" })
  end
  return found
end

--- Every piece of a document in reading order.
---@param body any
---@return JiraToken[]
function M.tokens(body)
  return walk(body, {}, nil)
end

--- A document as plain lines, without blank ones.
---@param body any
---@return string[]
function M.lines(body)
  local lines, line = {}, ""
  local function flush()
    line = vim.trim((line:gsub("[%s%c]+", " ")))
    if line ~= "" and line ~= "•" then
      table.insert(lines, line)
    end
    line = ""
  end
  for _, token in ipairs(M.tokens(body)) do
    if token.kind == "break" then
      flush()
    else
      -- code keeps its own line breaks inside one token
      local parts = vim.split(token.text or "", "\n", { plain = true })
      for index, part in ipairs(parts) do
        line = line .. part
        if index < #parts then
          flush()
        end
      end
    end
  end
  flush()
  return lines
end

return M
