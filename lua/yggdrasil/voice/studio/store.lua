-- Where the voice studio keeps things: the cached audio and fresh takes in nvim's data folder (out
-- of the repo, exported with :Voice export), the money ledger in state and the Fish Audio key.
local actions = require("yggdrasil.voice.studio.actions")
local budget = require("yggdrasil.voice.studio.actions.budget")

local M = {}

local LEDGER_FILE = vim.fn.stdpath("state") .. "/yggdrasil_studio.json"
local DEFAULT_KEY_FILE = "~/.config/fish-audio/key"

---The folder that holds every voice's audio and the fresh takes, the one an export packs.
---@return string
function M.root()
  return vim.fn.stdpath("data") .. "/yggdrasil/voices"
end

local function lines_file()
  return M.root() .. "/lines.json"
end

local function banned_file()
  return M.root() .. "/banned.json"
end

local function read_json(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  if not ok then
    return nil
  end
  local decoded, data = pcall(vim.json.decode, table.concat(lines, "\n"))
  return decoded and type(data) == "table" and data or nil
end

local function write_json(path, data)
  vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")
  return require("yggdrasil.utils").write_state(path, { vim.json.encode(data) })
end

---The Fish Audio API key, from FISH_API_KEY or the key file, nil when there is none.
---@return string|nil
function M.key()
  if vim.env.FISH_API_KEY and vim.env.FISH_API_KEY ~= "" then
    return vim.env.FISH_API_KEY
  end
  local path = vim.fn.expand(vim.g.yggdrasil_fish_key_file or DEFAULT_KEY_FILE)
  local ok, lines = pcall(vim.fn.readfile, path, "", 1)
  local key = ok and lines[1] and vim.trim(lines[1]) or ""
  return key ~= "" and key or nil
end

---The money ledger, rolled over to today.
---@return table
function M.ledger()
  return budget.rollover(read_json(LEDGER_FILE), tostring(os.date("%Y-%m-%d")))
end

-- A second running editor may be paying for another take at the same time.
function M.update(change, done)
  require("yggdrasil.state").update(LEDGER_FILE, function(data)
    return change(budget.rollover(data, tostring(os.date("%Y-%m-%d"))))
  end, done)
end

---Every role's fresh takes, by role then moment.
---@return table<string, table<string, string[]>>
function M.library()
  return read_json(lines_file()) or {}
end

---Keeps the fresh takes of every role.
---@param library table<string, table<string, string[]>>
function M.save_library(library)
  write_json(lines_file(), library)
end

function M.update_library(change, done)
  require("yggdrasil.state").update(lines_file(), change, done)
end

---The takes banned with :Voice ban, by role, never said or written again.
---@return table<string, string[]>
function M.banned()
  return read_json(banned_file()) or {}
end

---Keeps the banned takes of every role.
---@param banned table<string, string[]>
function M.save_banned(banned)
  write_json(banned_file(), banned)
end

---Deletes every cached audio of a take, on both models.
---@param voice string
---@param text string
function M.forget(voice, text)
  for _, model in ipairs({ budget.PAID, budget.FREE }) do
    vim.uv.fs_unlink(M.path(voice, model, text))
  end
end

---Where a take's audio lives for a voice and a model, whether it exists yet or not.
---@param voice string
---@param model string
---@param text string the take exactly as written in the script
---@return string
function M.path(voice, model, text)
  return ("%s/%s/%s"):format(M.root(), voice, actions.cache_name(model, text))
end

local function exists(path)
  return vim.uv.fs_stat(path) ~= nil
end

---The cached audio of a take, the paid model's first, nil when nobody has voiced it.
---@param voice string
---@param text string
---@return string|nil
function M.cached(voice, text)
  for _, model in ipairs({ budget.PAID, budget.FREE }) do
    local path = M.path(voice, model, text)
    if exists(path) then
      return path
    end
  end
  return nil
end

---Whether a take already has the paid model's audio, the one the baker aims for.
---@param voice string
---@param text string
---@return boolean
function M.has_paid(voice, text)
  return exists(M.path(voice, budget.PAID, text))
end

return M
