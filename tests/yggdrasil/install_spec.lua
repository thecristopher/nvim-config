-- Runs scripts/install.sh in a made up home, with stubs for every program it calls
local root = require("yggdrasil.utils").root()

local function stub(folder, name, body)
  local path = folder .. "/" .. name
  vim.fn.writefile({ "#!/bin/sh", body }, path)
  vim.fn.setfperm(path, "rwxr-xr-x")
end

local function install(system, brew_code)
  local home = vim.fn.tempname()
  local bin = home .. "/bin"
  vim.fn.mkdir(bin, "p")
  stub(bin, "uname", "echo " .. system)
  stub(bin, "brew", "exit " .. brew_code)
  stub(bin, "git", "exit 1")
  stub(bin, "nvim", "exit 0")
  stub(bin, "fc-cache", 'echo "$@" > "$HOME/fc-cache.log"')
  local result = vim
    .system({ "bash", root .. "/scripts/install.sh" }, {
      text = true,
      clear_env = true,
      env = { HOME = home, PATH = bin .. ":/usr/bin:/bin" },
    })
    :wait()
  return result, home
end

describe("install.sh", function()
  it("still links Leon's config on Linux when a formula fails", function()
    local result, home = install("Linux", 1)
    assert.equal(0, result.code, result.stderr)
    assert.equal(vim.uv.fs_realpath(root), vim.uv.fs_realpath(home .. "/.config/nvim"))
  end)

  it("installs the sigils font for Malenia and refreshes the cache on Linux", function()
    local _, home = install("Linux", 0)
    local fonts = home .. "/.local/share/fonts"
    assert.is_truthy(vim.uv.fs_stat(fonts .. "/YggdrasilSigils.otf"))
    assert.same({ "-f " .. fonts }, vim.fn.readfile(home .. "/fc-cache.log"))
  end)

  it("keeps stopping on Claire's Mac when the Brewfile fails", function()
    local result, home = install("Darwin", 1)
    assert.equal(1, result.code)
    assert.is_nil(vim.uv.fs_stat(home .. "/.config/nvim"))
  end)
end)

describe("install.ps1", function()
  local script = table.concat(vim.fn.readfile(root .. "/scripts/install.ps1"), "\n")

  it("never deletes or overwrites what Inde already has", function()
    for _, word in ipairs({ "Remove-Item", "Move-Item", "Rename-Item", "-Recurse", "rmdir" }) do
      assert.is_nil(script:find(word, 1, true), word)
    end
  end)

  it("says it is untested", function()
    assert.is_truthy(script:find("UNTESTED", 1, true))
  end)
end)
