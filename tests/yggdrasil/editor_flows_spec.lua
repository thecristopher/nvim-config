local history = require("yggdrasil.workbench.history")
local campaign = require("yggdrasil.campaign.actions")
local palette = require("yggdrasil.palette.actions")
local settings = require("yggdrasil.settings.actions")

describe("small editor windows", function()
  it("reserves room for Claire's shortcut before showing a description", function()
    local widths = palette.column_widths(palette.ENTRIES)
    for _, cells in ipairs({ 46, 50, 70, 92 }) do
      local name, desc = palette.columns(widths, cells)
      assert.is_true(name + desc + widths.key + 8 <= cells)
      assert.is_true(desc == 0 or desc >= 8)
    end
  end)

  it("keeps pinned switches on one row after shrinking to 80 columns", function()
    local pinned = {}
    for _, switch in ipairs(settings.SWITCHES) do
      pinned[switch.name] = true
    end
    local lines = settings.rows({}, pinned, 76)
    for _, line in ipairs(lines) do
      assert.is_true(vim.fn.strdisplaywidth(line) <= 76)
    end
  end)

  it("keeps focus on the same panel and restores its parent on Escape", function()
    local parent = vim.api.nvim_get_current_win()
    local win, buf = require("yggdrasil.ui.panel").open({ title = "Malenia", lines = { "Inde" } })
    vim.api.nvim_exec_autocmds("VimResized", {})
    assert.equal(win, vim.api.nvim_get_current_win())
    assert.is_false(vim.wo[win].wrap)
    vim.fn.maparg("<Esc>", "n", false, true).callback()
    assert.equal(parent, vim.api.nvim_get_current_win())
    assert.is_false(vim.api.nvim_buf_is_valid(buf))
  end)
end)

describe("history limits", function()
  it("stops before retaining an enormous single line", function()
    local output = history.collector()
    assert.is_true(output.append("Claire\n"))
    assert.is_false(output.append(string.rep("x", 200000)))
    assert.equals("Claire\n", output.text())
  end)
  it("counts newlines across chunks and leaves the next request independent", function()
    local output = history.collector()
    assert.is_true(output.append(string.rep("a\n", 1000)))
    assert.is_false(output.append(string.rep("b\n", 600)))
    assert.equals("", history.collector().text())
  end)
end)

describe("campaign progress", function()
  it("follows the recorded stage when Malenia needs another verification", function()
    local quest = { role = "implementation", stage = "publish" }
    assert.equals("6/6 publish", campaign.position(quest))
    quest.stage = "verify"
    assert.equals("4/6 verify", campaign.position(quest))
    quest.stage = "blocked"
    assert.equals("blocked", campaign.position(quest))
    assert.equals("plan", campaign.position({ role = "triage", stage = "plan" }))
  end)
end)

describe("preview navigation", function()
  it("ignores an old patch after moving and the final patch after closing", function()
    local original, calls, writes = vim.system, {}, {}
    local function run()
      rawset(vim, "system", function(_, opts, done)
        local job = {
          is_closing = function()
            return false
          end,
        }
        function job:kill()
          self.stopped = true
        end
        table.insert(calls, {
          job = job,
          finish = function()
            opts.stdout(nil, "Inde\n")
            done({ code = 0 })
          end,
        })
        return job
      end)
      local picker = history.options("/limgrave")
      local function move(commit)
        local item = { commit = commit }
        picker.preview({
          item = item,
          picker = {},
          preview = {
            item = item,
            win = {
              valid = function()
                return true
              end,
            },
            reset = function() end,
            highlight = function() end,
            set_lines = function(_, lines)
              table.insert(writes, lines[1])
            end,
          },
        })
      end
      move("abc123")
      move("def456")
      assert.is_true(calls[1].job.stopped)
      calls[1].finish()
      picker.on_close()
      assert.is_true(calls[2].job.stopped)
      calls[2].finish()
      local flushed = false
      vim.schedule(function()
        flushed = true
      end)
      assert.is_true(vim.wait(500, function()
        return flushed
      end))
      assert.same({}, writes)
    end
    local ok, err = pcall(run)
    rawset(vim, "system", original)
    assert(ok, err)
  end)
end)
