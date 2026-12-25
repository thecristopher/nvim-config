-- Only authored lore can become a rewrite prompt. Never learn from arbitrary opts.line.
local M = {}

local function id(line)
  return "scene_" .. vim.fn.sha256(line):sub(1, 16)
end

function M.seeds(role)
  local seeds = {}
  if role.franchise ~= "elizabeth" or not role.region then
    return seeds
  end
  local function add(line)
    if type(line) == "string" and not vim.tbl_contains(role.banned, line) then
      seeds[id(line)] = line
    end
  end
  for _, source in ipairs({ "companion", "scenes" }) do
    for _, line in
      pairs(require("yggdrasil.franchise.lore.elizabeth." .. source)[role.character] or {})
    do
      add(line)
    end
  end
  local choices = require("yggdrasil.franchise.lore.elizabeth.choices")[role.region.name] or {}
  for _, stage in pairs(choices) do
    for _, options in pairs(stage) do
      for _, option in ipairs(options) do
        add(option.reply)
      end
    end
  end
  for _, line in pairs(role.region.pr_victories or {}) do
    add(line)
  end
  return seeds
end

function M.lookup(line, region)
  for _, template in pairs(region.pr_victories or {}) do
    local number = line:match("%d+")
    if
      number and require("yggdrasil.voice.actions").fill(template, { number = number }) == line
    then
      return id(template), { number = number }
    end
  end
  return id(line), {}
end

function M.valid(seed, candidate)
  if not seed then
    return false
  end
  local holes = function(text)
    local list = {}
    for hole in text:gmatch("{.-}") do
      table.insert(list, hole)
    end
    return table.concat(list)
  end
  return holes(seed) == holes(candidate)
end

return M
