local choice = require("yggdrasil.chrome.choice")

describe("a number in a menu", function()
  it("chooses Inde's second option", function()
    assert.is_true(choice.takes(2, 4, ""))
  end)

  it("is typed once Claire began to search", function()
    assert.is_false(choice.takes(2, 4, "HAL-1"))
  end)

  it("is typed when no option has it, or when it may start a longer one", function()
    assert.is_false(choice.takes(3, 2, ""))
    assert.is_false(choice.takes(1, 12, ""))
  end)
end)
