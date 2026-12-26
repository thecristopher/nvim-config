-- Hands curl what no other process should read. Arguments show up in `ps` for everyone on the
-- machine, so a key travels in a config read from stdin instead.
local M = {}

---@class CurlCommand
---@field [integer] string
---@field stdin? string what the caller has to pass on stdin, nil when nothing is secret

-- a value inside a config's double quotes, where a line break would start another option
local function quoted(value)
  local escapes = { ["\\"] = "\\\\", ['"'] = '\\"', ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }
  return '"' .. value:gsub('[\\"\n\r\t]', escapes) .. '"'
end

--- The arguments that make curl read its config from stdin.
M.FROM_STDIN = { "--config", "-" }

--- Writes a curl config with headers and an optional body.
---@param headers string[] like "Authorization: Bearer key"
---@param body? string sent as it is
---@return string
function M.config(headers, body)
  local lines = {}
  for _, header in ipairs(headers) do
    -- a break inside a header would smuggle in another one
    table.insert(lines, "header = " .. quoted((header:gsub("[\r\n]", ""))))
  end
  if body then
    table.insert(lines, "data-binary = " .. quoted(body))
  end
  return table.concat(lines, "\n") .. "\n"
end

return M
