local persona = require("yggdrasil.claude_ui.actions.persona")

describe("shared character persona", function()
  it("uses Claire's selected role even without the old Claude flag", function()
    local who = persona.for_region({
      name = "terrasave",
      character = "Claire",
      title = "TerraSave",
      coach_note = "Protect Inde.",
    }, { script = { terrasave = { brief = "Warm and resourceful." } } }, nil)
    local text = table.concat(persona.instructions(who), "\n")
    assert.truthy(text:find("You are Claire from TerraSave", 1, true))
    assert.truthy(text:find("Protect Inde.", 1, true))
    assert.truthy(text:find("Warm and resourceful.", 1, true))
  end)

  it("uses Malenia's earned affinity instead of the first stage", function()
    local who = persona.for_region(
      { name = "haligtree", character = "Malenia", title = "Haligtree" },
      {
        script = {
          haligtree = {
            stages = {
              guarded = { persona = "Keep your distance." },
              devoted = { persona = "Trust Cris with your love notes." },
            },
          },
        },
      },
      "devoted"
    )
    assert(who)
    assert.equal("Trust Cris with your love notes.", who.stance)
    assert.is_nil(persona.for_region({}, {}, nil))
  end)
end)

describe("interactive agent instructions", function()
  local agents = require("yggdrasil.agent_persona")
  local current, file
  before_each(function()
    current = agents.current
    rawset(agents, "current", function()
      return { character = "Malenia", world = "Haligtree", stance = 'Keep Cris\'s note: "stay".' }
    end)
  end)
  after_each(function()
    rawset(agents, "current", current)
    if file then
      vim.fn.delete(file)
      file = nil
    end
    pcall(vim.api.nvim_del_augroup_by_name, "yggdrasil_persona_test")
  end)

  it("sends identical instructions to Claude and Codex without starting a conversation", function()
    local claude = agents.claude_args()
    file = claude[2]
    assert.equal("--append-system-prompt-file", claude[1])
    local text = table.concat(vim.fn.readfile(file), "\n")
    local codex = agents.codex_command()
    assert.equal("--no-alt-screen", codex[2])
    assert.equal("-c", codex[3])
    assert.equal(text, vim.json.decode(codex[4]:sub(#"developer_instructions=" + 1)))
    assert.equal(4, #codex)
  end)

  it("writes the instructions again when they are gone", function()
    file = agents.claude_args()[2]
    os.remove(file)
    agents.ensure()
    assert.is_not_nil(vim.uv.fs_stat(file))
  end)

  it("keeps them in state and takes away a closed editor's", function()
    local folder = vim.fn.stdpath("state") .. "/yggdrasil_persona"
    vim.fn.mkdir(folder, "p")
    vim.fn.writefile({ "Wesker" }, folder .. "/1073741824.md")
    package.loaded["yggdrasil.agent_persona"] = nil
    file = require("yggdrasil.agent_persona").claude_args()[2]
    package.loaded["yggdrasil.agent_persona"] = agents
    assert.equal(folder, vim.fs.dirname(file))
    assert.is_nil(vim.uv.fs_stat(folder .. "/1073741824.md"))
  end)

  it("refreshes future sessions for Malenia's role and affinity changes", function()
    local refreshed = 0
    agents.watch("test", function()
      refreshed = refreshed + 1
    end)
    for _, event in ipairs({
      "YggdrasilRegionSettled",
      "YggdrasilFranchise",
      "YggdrasilApprovalStage",
    }) do
      vim.api.nvim_exec_autocmds("User", { pattern = event, modeline = false })
    end
    assert.equal(4, refreshed)
  end)
end)
