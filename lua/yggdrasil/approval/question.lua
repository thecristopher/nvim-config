-- The question a character leaves open after one of her scenes: what she said, the answers under it
-- and how to pick one, in a panel that only opens once your hands are free.
local text = require("yggdrasil.approval.actions.question")

local M = {}

-- how often it looks again while you type, travel or have another float in front
local FREE_POLL_MS = 500

-- the question on screen or waiting for its turn, one at a time
local asking = false

-- a panel that opened over someone typing would take their keys as the answer
local function hands_free()
  return vim.api.nvim_get_mode().mode == "n"
    and vim.api.nvim_win_get_config(0).relative == ""
    and not require("yggdrasil.signpost").traveling()
end

local function open(question)
  local layout = text.layout(question.line, question.choices)
  local keys = {}
  local function pick(index, close)
    local choice = question.choices[index]
    if choice then
      close()
      question.on_answer(choice, index)
    end
  end
  for index = 1, #question.choices do
    keys[tostring(index)] = function(_, close)
      pick(index, close)
    end
  end
  keys["<CR>"] = function(row, close)
    pick(layout.answers[row], close)
  end
  local win, buf = require("yggdrasil.ui.panel").open({
    title = question.character .. " is waiting for your answer",
    lines = layout.lines,
    footer = ("1-%d or enter answer  ·  q later, in :Approval"):format(#question.choices),
    keys = keys,
  })
  vim.api.nvim_win_set_cursor(win, { layout.first, 0 })
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    once = true,
    callback = function()
      asking = false
    end,
  })
end

---Asks for an answer as soon as you are in normal mode with nothing in front.
---@param question { character: string, line: string|nil, choices: ApprovalChoice[], current: (fun(): boolean), on_answer: fun(choice: ApprovalChoice, index: integer) }
---current tells whether the question still belongs to the character on screen
function M.ask(question)
  if asking then
    return
  end
  asking = true
  local function try()
    if not question.current() then
      asking = false
      return
    end
    if hands_free() then
      return open(question)
    end
    vim.defer_fn(try, FREE_POLL_MS)
  end
  try()
end

return M
