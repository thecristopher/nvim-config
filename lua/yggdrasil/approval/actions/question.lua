-- How a character's question reads: her words, then every answer with the key that picks it. Pure
-- logic only.
local M = {}

-- the columns her words and the answers wrap at
M.WIDTH = 72

-- breaks a text into lines of at most `width` cells, at its spaces
local function wrap(words, width)
  local lines, line = {}, ""
  for word in words:gmatch("%S+") do
    local longer = line == "" and word or (line .. " " .. word)
    if line ~= "" and vim.fn.strdisplaywidth(longer) > width then
      table.insert(lines, line)
      longer = word
    end
    line = longer
  end
  table.insert(lines, line)
  return lines
end

---Lays the question out.
---@param said string|nil what she said, left out when she had no words
---@param choices ApprovalChoice[]
---@return { lines: string[], answers: table<integer, integer>, first: integer } layout the lines, the
---answer each row belongs to and the row of the first one
function M.layout(said, choices)
  local lines, answers = {}, {}
  if said and said ~= "" then
    for _, line in ipairs(wrap(said, M.WIDTH)) do
      table.insert(lines, " " .. line)
    end
    table.insert(lines, "")
  end
  local first = #lines + 1
  for index, choice in ipairs(choices) do
    for i, line in ipairs(wrap(choice.answer, M.WIDTH - 3)) do
      table.insert(lines, (i == 1 and (" %d  "):format(index) or "    ") .. line)
      answers[#lines] = index
    end
  end
  return { lines = lines, answers = answers, first = first }
end

---The quiet notice that a question waits.
---@param character string
---@param key string the key that opens it
---@return string
function M.notice(character, key)
  return ("%s is waiting for your answer\n%s opens it"):format(character, key)
end

return M
