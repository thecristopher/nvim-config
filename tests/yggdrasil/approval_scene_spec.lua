-- an arc's scene from the line it crosses to the reply, with the voice, the studio and the state file
-- in the test's hands
describe("a scene that asks something", function()
  local STUBBED = {
    "yggdrasil.approval",
    "yggdrasil.approval.question",
    "yggdrasil.voice",
    "yggdrasil.voice.studio",
    "yggdrasil.state",
    "yggdrasil.themes",
  }
  local utils = require("yggdrasil.utils")
  local saved, read, bonds, said, prepared, asked, announced, approval
  local real_date = os.date

  before_each(function()
    -- a Wednesday, since Friday afternoons bring her last call before anything else
    rawset(os, "date", function(format, time)
      return format == "%w" and not time and "3" or real_date(format, time)
    end)
    saved, bonds, said, prepared, asked, announced = {}, nil, {}, {}, {}, {}
    for _, name in ipairs(STUBBED) do
      saved[name] = package.loaded[name]
      package.loaded[name] = nil
    end
    read = utils.read_json_state
    rawset(utils, "read_json_state", function()
      return bonds
    end)
    package.loaded["yggdrasil.state"] = {
      update = function(_, change, done)
        local data, result = change(bonds or {})
        bonds = data or bonds
        if done then
          done(data ~= nil, result)
        end
      end,
    }
    package.loaded["yggdrasil.themes"] = {
      current = function()
        return { name = "limgrave", character = "Aelith" }
      end,
    }
    package.loaded["yggdrasil.voice"] = {
      say = function(moment, _, opts)
        said[#said + 1] = { moment = moment, opts = opts or {} }
      end,
      line = function()
        return "Will you stay, Claire?"
      end,
    }
    package.loaded["yggdrasil.voice.studio"] = {
      prepare = function(_, lines)
        vim.list_extend(prepared, lines)
      end,
    }
    package.loaded["yggdrasil.approval.question"] = {
      open = function(question)
        asked[#asked + 1] = question
      end,
      announce = function(character)
        announced[#announced + 1] = character
      end,
    }
    approval = require("yggdrasil.approval")
  end)

  after_each(function()
    rawset(os, "date", real_date)
    rawset(utils, "read_json_state", read)
    for _, name in ipairs(STUBBED) do
      package.loaded[name] = saved[name]
    end
  end)

  local function cross_the_line()
    for _ = 1, 100 do
      approval.witness("shipped_feature")
      if approval.stage() == "thawing" then
        break
      end
    end
    vim.wait(1000, function()
      return #said > 0
    end)
  end

  it("records approval now but waits for the victory before speaking", function()
    local waiting = {}
    for _ = 1, 100 do
      approval.witness("boss_felled", function(announce)
        waiting[#waiting + 1] = announce
      end)
      if approval.stage() == "thawing" then
        break
      end
    end
    assert.equal("thawing", approval.stage())
    assert.equal(1, #waiting)
    assert.equal(0, #said)
    waiting[1]()
    vim.wait(500, function()
      return #said > 0
    end)
    assert.equal("doubting", said[1].moment)
  end)

  it("tells you once her line is over, with every reply voiced ahead and no panel", function()
    cross_the_line()
    assert.equal("doubting", said[1].moment)
    assert.is_true(#prepared >= 2)
    assert.equal(0, #announced)
    said[1].opts.on_over("The brand went quiet.")
    said[1].opts.on_over("The brand went quiet.")
    assert.same({ "Aelith" }, announced)
    assert.equal(0, #asked)
  end)

  it("opens the question with the words she said when Claire asks for it", function()
    cross_the_line()
    said[1].opts.on_over("The brand went quiet.")
    approval.answer()
    assert.equal("The brand went quiet.", asked[1].line)
  end)

  it("keeps waiting while Claire ignores her, and the heart opens it whenever she wants", function()
    cross_the_line()
    said[1].opts.on_over(nil)
    assert.is_true(approval.waiting())
    approval.click()
    assert.equal("Will you stay, Claire?", asked[1].line)
    assert.is_true(approval.waiting())
  end)

  it("says her reply out loud and stops asking", function()
    cross_the_line()
    said[1].opts.on_over("The brand went quiet.")
    assert.is_truthy(approval.hub_item().desc:find("waiting for your answer", 1, true))
    approval.answer()
    local choice = asked[1].choices[1]
    asked[1].on_answer(choice, 1)
    assert.equal("answered", said[2].moment)
    assert.equal(choice.reply, said[2].opts.line)
    assert.is_false(approval.waiting())
    assert.is_nil(approval.hub_item().desc:find("waiting for your answer", 1, true))
  end)
end)
