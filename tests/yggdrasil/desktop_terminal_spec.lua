local terminal = require("yggdrasil.desktop.terminal")
describe("desktop terminal notifications", function()
  local saved, posted, probes, buf
  local names =
    { "yggdrasil.desktop", "yggdrasil.voice.studio", "yggdrasil.themes", "yggdrasil.expedition" }
  before_each(function()
    saved, posted, probes = {}, {}, {}
    for _, name in ipairs(names) do
      saved[name] = package.loaded[name]
    end
    package.loaded[names[1]] = {
      check_away = function(done)
        probes[#probes + 1] = done
      end,
      post_moment = function(found, info)
        posted[#posted + 1] = { found = found, info = info }
      end,
    }
    package.loaded[names[2]] = {
      cached_line = function()
        return nil
      end,
    }
    package.loaded[names[3]] = {
      current = function()
        return {}
      end,
    }
    package.loaded[names[4]] = { STATE_FILE = "/tmp/ygg-no-expedition-claire" }
    buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_name(buf, "term:///haligtree/playlist//" .. buf .. ":/bin/zsh")
    terminal.setup(vim.api.nvim_create_augroup("YggDesktopTerminalTest", { clear = true }))
  end)
  after_each(function()
    vim.api.nvim_buf_delete(buf, { force = true })
    for _, name in ipairs(names) do
      package.loaded[name] = saved[name]
    end
  end)
  local function note()
    vim.api.nvim_exec_autocmds("TermRequest", {
      group = "YggDesktopTerminalTest",
      buffer = buf,
      data = { sequence = "\27]777;notify;Claude Code;Done" },
    })
  end
  it("probes asynchronously and uses the terminal's original project", function()
    note()
    note()
    assert.equal(1, #probes)
    assert.equal(0, #posted)
    probes[1](true)
    assert.equal(1, #posted)
    assert.equal("/haligtree/playlist", posted[1].info.cwd)
    note()
    assert.equal(1, #probes)
  end)
  it("stays quiet when focus returns before the probe finishes", function()
    note()
    probes[1](false)
    assert.equal(0, #posted)
  end)
  it("does not confuse another project or a progress hook with completion", function()
    vim.api.nvim_exec_autocmds("User", {
      group = "YggDesktopTerminalTest",
      pattern = "YggdrasilClaude",
      data = { event = { hook = "PostToolUse", cwd = "/haligtree/playlist" } },
    })
    vim.api.nvim_exec_autocmds("User", {
      group = "YggDesktopTerminalTest",
      pattern = "YggdrasilClaude",
      data = { event = { hook = "Stop", cwd = "/terrasave/letters" } },
    })
    note()
    probes[1](true)
    assert.equal(1, #posted)
  end)
  it("cancels a fallback when the matching hook arrives during the probe", function()
    note()
    vim.api.nvim_exec_autocmds("User", {
      group = "YggDesktopTerminalTest",
      pattern = "YggdrasilClaude",
      data = { event = { hook = "Stop", cwd = "/haligtree/playlist" } },
    })
    probes[1](true)
    assert.equal(0, #posted)
  end)
end)
