describe("the team's board", function()
  local names = { "yggdrasil.jira", "yggdrasil.jira.client", "yggdrasil.desk" }
  local before, feeds, pages, asked

  before_each(function()
    before, asked = {}, 0
    local fakes = {
      {
        connection = function()
          return {}
        end,
      },
      {
        session = function(_, done)
          done(function(_, _, body, answer)
            if body.jql:find("comment", 1, true) then
              return answer({ issues = {} })
            end
            asked = asked + 1
            local key = "HAL-" .. asked
            local more = asked < pages and "page" .. asked + 1 or nil
            answer({ issues = { { key = key, fields = {} } }, nextPageToken = more })
          end)
        end,
      },
      {
        config = function()
          return { team_jql = "team = vows", owner = { account_id = "inde" } }
        end,
        holders = function()
          return {}
        end,
      },
    }
    for i, name in ipairs(names) do
      before[name] = package.loaded[name] or false
      package.loaded[name] = fakes[i]
    end
    package.loaded["yggdrasil.queue.feeds"] = nil
    feeds = require("yggdrasil.queue.feeds")
    vim.env.PATH, before.PATH = "", vim.env.PATH
  end)
  after_each(function()
    vim.env.PATH, before.PATH = before.PATH, nil
    for name, module in pairs(before) do
      package.loaded[name] = module or nil
    end
    package.loaded["yggdrasil.queue.feeds"] = nil
  end)

  it("brings every page Claire's team fills", function()
    pages = 3
    feeds.refresh(true)
    assert.equal(3, #feeds.get("board"))
    assert.is_false(feeds.cut("board"))
  end)

  it("stops somewhere and says there is more", function()
    pages = 50
    feeds.refresh(true)
    assert.equal(4, asked)
    assert.is_true(feeds.cut("board"))
  end)
end)
