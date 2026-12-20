local journal = require("yggdrasil.tasks.journal")

describe("Task journal", function()
  it("retains only bounded metadata for the chosen project", function()
    local data = {}
    for i = 1, 220 do
      data = journal.record(data, {
        project = i % 2 == 0 and "first" or "second",
        name = "test",
        at = i,
        ms = 10,
        status = "Passed",
      })
    end
    assert.equal(200, #data.entries)
    assert.equal(100, #journal.for_project(data, "first"))
    assert.equal(220, journal.for_project(data, "first")[1].at)
  end)

  it("ignores invalid records and strips unexpected fields", function()
    local data = journal.record({
      entries = {
        false,
        {
          project = "first",
          name = "test",
          at = 1,
          status = "Passed",
          ms = 10,
          output = "secret",
        },
      },
    }, { project = "second", name = "build", at = 2, status = "Failed", ms = 20 })
    local entries = journal.for_project(data, "first")
    assert.equal(1, #entries)
    assert.is_nil(entries[1].output)
  end)
end)
