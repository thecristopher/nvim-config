-- Gives interactive Claude and Codex sessions the selected character's existing voice.
local persona = require("yggdrasil.claude_ui.actions.persona")
local M = {}

-- the instructions file of each open editor, by its pid. In state, since macOS empties the
-- temporary folder of anything untouched for three days
local FOLDER = vim.fn.stdpath("state") .. "/yggdrasil_persona"
local prompt_file = ("%s/%d.md"):format(FOLDER, vim.fn.getpid())
local cleaned = false

-- takes away what closed editors left
local function clean()
  if cleaned then
    return
  end
  cleaned = true
  local utils = require("yggdrasil.utils")
  for _, name in ipairs(utils.list_dir(FOLDER)) do
    local pid = tonumber(name:match("^(%d+)%.md"))
    if pid and not utils.alive(pid) then
      os.remove(FOLDER .. "/" .. name)
    end
  end
end

--- Reads the selected character and affinity without changing saved progress.
---@return table|nil
function M.current()
  local region = require("yggdrasil.themes").current()
  return persona.for_region(
    region,
    require("yggdrasil.franchise").current(),
    require("yggdrasil.approval").stage(region)
  )
end

--- Returns the shared instructions for a new interactive session.
---@return string
function M.prompt()
  return table.concat(persona.instructions(M.current()), "\n")
end

local function write_prompt()
  vim.fn.mkdir(FOLDER, "p")
  local lines = vim.split(M.prompt(), "\n", { plain = true })
  require("yggdrasil.utils").write_state(prompt_file, lines)
end

--- Writes the instructions again when their file is gone, since Claude refuses to start without it.
function M.ensure()
  if not vim.uv.fs_stat(prompt_file) then
    write_prompt()
  end
end

--- Adds character instructions to Claude without replacing its coding instructions.
---@return string[]
function M.claude_args()
  clean()
  write_prompt()
  return { "--append-system-prompt-file", prompt_file }
end

--- Builds Codex's interactive command with the same character instructions.
---@return string[]
function M.codex_command()
  return {
    "codex",
    "--no-alt-screen",
    "-c",
    "developer_instructions=" .. vim.json.encode(M.prompt()),
  }
end

--- Refreshes future sessions now and when the selected role or affinity changes.
---@param provider string
---@param refresh fun()
function M.watch(provider, refresh)
  refresh()
  local group = vim.api.nvim_create_augroup("yggdrasil_persona_" .. provider, { clear = true })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = { "YggdrasilRegionSettled", "YggdrasilFranchise", "YggdrasilApprovalStage" },
    callback = refresh,
  })
  vim.api.nvim_create_autocmd("FocusGained", { group = group, callback = M.ensure })
end

return M
