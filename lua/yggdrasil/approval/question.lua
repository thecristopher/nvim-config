-- The question a character leaves open after one of her scenes: a quiet notice says she waits, and the
-- panel with what she said and the answers under it only opens when you ask for it.
local text = require("yggdrasil.approval.actions.question")

local M = {}

-- the key and the click that open the question, bound in yggdrasil/leader and the statusline
local KEY = "<leader>jq"
-- one notice at a time, a second question takes the place of the first one's
local NOTICE = "ygg_approval_question"

local asking = false

---Opens the question's panel, once: a second call while it is open changes nothing.
---@param question { character: string, line: string|nil, choices: ApprovalChoice[], on_answer: fun(choice: ApprovalChoice, index: integer) }
function M.open(question)
  if asking then
    return
  end
  asking = true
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

---Says a character waits for your answer and how to give it, taking neither the focus nor a key.
---@param character string
function M.announce(character)
  vim.notify(text.notice(character, KEY), vim.log.levels.INFO, {
    title = "Approval",
    id = NOTICE,
    whole_words = true,
  })
end

return M
