local platform = require("yggdrasil.platform")

local function with(...)
  local bins = { ... }
  return function(bin)
    return vim.tbl_contains(bins, bin)
  end
end

describe("watches_files", function()
  it("keeps watching on Claire's Mac and on native Windows", function()
    assert.is_true(platform.watches_files("mac", with()))
    assert.is_true(platform.watches_files("windows", with()))
  end)

  it("stays off on Leon's Linux without inotifywait", function()
    assert.is_false(platform.watches_files("linux", with()))
    assert.is_false(platform.watches_files("wsl", with()))
  end)

  it("turns on once Malenia installs inotifywait", function()
    assert.is_true(platform.watches_files("wsl", with("inotifywait")))
  end)
end)
