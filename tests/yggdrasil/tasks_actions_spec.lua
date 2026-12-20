local tasks = require("yggdrasil.tasks.actions")

describe("project task commands", function()
  it("detects only the scripts Claire's package declares", function()
    local commands = tasks.commands(function(file)
      return file == "package.json"
    end, { scripts = { build = "tsc", dev = "vite" } })
    assert.same({ "npm", "run", "build" }, commands.build)
    assert.same({ "npm", "run", "dev" }, commands.dev)
    assert.is_nil(commands.lint)
  end)

  it("lets Malenia override a detected build with trusted argv", function()
    local commands = tasks.commands(function(file)
      return file == "Cargo.toml"
    end, nil, { build = { "cargo", "build", "--release" } })
    assert.same({ "cargo", "build", "--release" }, commands.build)
  end)

  it("does not accept a shell string or a sparse argument list", function()
    assert.is_false(tasks.valid("npm run build"))
    assert.is_false(tasks.valid({ [1] = "npm", [3] = "build" }))
    assert.is_true(tasks.valid({ "npm", "run", "build" }))
  end)

  it("keeps only the latest portion of Inde's output", function()
    local output = tasks.append(string.rep("a", tasks.OUTPUT_LIMIT), "hello")
    assert.equal(tasks.OUTPUT_LIMIT, #output)
    assert.equal("hello", output:sub(-5))
  end)
end)
