-- Gives interactive Claude and Codex sessions the selected character's existing voice.
local persona = require("yggdrasil.claude_ui.actions.persona")
local M = {}
local prompt_file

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

--- Adds character instructions to Claude without replacing its coding instructions.
---@return string[]
function M.claude_args()
  prompt_file = prompt_file or vim.fn.tempname() .. "-yggdrasil-persona.md"
  vim.fn.writefile(vim.split(M.prompt(), "\n", { plain = true }), prompt_file)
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
end

return M
