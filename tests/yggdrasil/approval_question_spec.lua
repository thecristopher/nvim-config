local text = require("yggdrasil.approval.actions.question")

local choices = {
  { answer = "Stay for one more song.", delta = 3, reply = "One song, Claire." },
  { answer = ("another anniversary "):rep(8), delta = 2, reply = "All of them." },
}

describe("a question's layout", function()
  it("puts Malenia's words over Claire's answers", function()
    local layout = text.layout("The rot is quiet when you laugh.", choices)
    assert.equal(" The rot is quiet when you laugh.", layout.lines[1])
    assert.equal("", layout.lines[2])
    assert.equal(3, layout.first)
    assert.equal(" 1  Stay for one more song.", layout.lines[3])
  end)

  it("knows which answer each row of a long one belongs to", function()
    local layout = text.layout(nil, choices)
    assert.equal(1, layout.first)
    assert.same({ 1, 2 }, { layout.answers[1], layout.answers[2] })
    assert.is_true(#layout.lines > 2)
    assert.equal(2, layout.answers[#layout.lines])
  end)
end)

describe("asking", function()
  local question = require("yggdrasil.approval.question")

  local function ask()
    local picked = {}
    question.open({
      character = "Malenia",
      line = "Will you stay?",
      choices = choices,
      on_answer = function(_, index)
        picked[#picked + 1] = index
      end,
    })
    return picked
  end

  local function press(keys)
    vim.api.nvim_feedkeys(vim.keycode(keys), "xt", false)
  end

  it("only tells Claire that Malenia waits, and leaves her window and keys alone", function()
    local win, wins = vim.api.nvim_get_current_win(), #vim.api.nvim_list_wins()
    local told, notify = "", vim.notify
    rawset(vim, "notify", function(message)
      told = message
    end)
    question.announce("Malenia")
    rawset(vim, "notify", notify)
    assert.is_truthy(told:find("Malenia is waiting for your answer", 1, true))
    assert.is_truthy(told:find("<leader>jq", 1, true))
    assert.equal(win, vim.api.nvim_get_current_win())
    assert.equal(wins, #vim.api.nvim_list_wins())
  end)

  it("takes the number Claire presses", function()
    local picked = ask()
    press("2")
    assert.same({ 2 }, picked)
    assert.equal("", vim.api.nvim_win_get_config(0).relative)
  end)

  it("takes the answer under Inde's cursor", function()
    local picked = ask()
    press("<CR>")
    assert.same({ 1 }, picked)
  end)

  it("answers nothing when Claire puts it off, and can ask again", function()
    local picked = ask()
    press("q")
    assert.same({}, picked)
    local again = ask()
    press("1")
    assert.same({ 1 }, again)
  end)
end)
