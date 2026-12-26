describe("the backdrop's renders", function()
  local actions = require("yggdrasil.backdrop.actions")
  local backdrop, system, executable, svg, runs, folder

  before_each(function()
    package.loaded["yggdrasil.backdrop"] = nil
    backdrop = require("yggdrasil.backdrop")
    system, executable, svg, runs = vim.system, vim.fn.executable, actions.svg, {}
    rawset(actions, "svg", function()
      return "<svg>roses for Inde</svg>"
    end)
    folder = vim.fn.stdpath("state") .. "/yggdrasil_backdrop"
    vim.fn.delete(folder, "rf")
    rawset(vim.fn, "executable", function()
      return 1
    end)
    rawset(vim, "system", function(command, _, done)
      runs[#runs + 1] = { command = command, done = done }
    end)
  end)

  after_each(function()
    vim.system, vim.fn.executable, actions.svg = system, executable, svg
    vim.fn.delete(folder, "rf")
    package.loaded["yggdrasil.backdrop"] = nil
  end)

  --- Answers the render on its way, drawing its image only when it went well.
  local function finish(code)
    local command = runs[#runs].command
    local image = command[vim.fn.index(command, "--output") + 2]
    if code == 0 then
      vim.fn.writefile({ "png" }, image)
    end
    runs[#runs].done({ code = code })
    vim.wait(20)
    return image
  end

  it("take their name only once they are whole", function()
    local ready = 0
    local path, rendering = backdrop.path(function()
      ready = ready + 1
    end)
    assert.is_nil(path)
    assert.is_true(rendering)
    local image = finish(0)
    assert.is_nil(image:match("%.png$"))
    assert.equal(1, ready)
    path, rendering = backdrop.path(function() end)
    assert.is_string(path)
    assert.equal(1, vim.fn.filereadable(path))
    assert.is_false(rendering)
    assert.equal(1, #vim.fn.readdir(folder))
  end)

  it("never keep Ghostty waiting for one that cannot be drawn", function()
    local ready = 0
    backdrop.path(function()
      ready = ready + 1
    end)
    finish(1)
    assert.equal(1, ready)
    local path, rendering = backdrop.path(function() end)
    assert.is_nil(path)
    assert.is_false(rendering)
    assert.equal(1, #runs)
  end)

  it("go when they are old, never the one in use nor a file of Claire's", function()
    vim.fn.mkdir(folder, "p")
    for index = 1, actions.KEPT + 2 do
      local file = ("%s/%02d.png"):format(folder, index)
      vim.fn.writefile({}, file)
      vim.uv.fs_utime(file, 1000 + index, 1000 + index)
    end
    vim.fn.writefile({}, folder .. "/love-letter.txt")
    backdrop.prune({ folder .. "/01.png" })
    assert.equal(1, vim.fn.filereadable(folder .. "/01.png"))
    assert.equal(0, vim.fn.filereadable(folder .. "/02.png"))
    assert.equal(1, vim.fn.filereadable(folder .. "/03.png"))
    assert.equal(1, vim.fn.filereadable(folder .. "/love-letter.txt"))
  end)

  it("leave nothing half done behind", function()
    local files = {
      { name = "a.png.12.tmp", at = 0 },
      { name = "a.png.12.svg", at = 0 },
      { name = "b.png.13.tmp", at = 9990 },
    }
    assert.same({ "a.png.12.tmp", "a.png.12.svg" }, actions.stale(files, {}, 10000))
  end)
end)
