-- Prepare editable requests in either terminal. Only the user submits the prompt.
local M = {}
local api = vim.api
local function folder()
  return require("yggdrasil.utils").root() .. "/skills"
end

function M.skills()
  local names = {}
  for _, path in ipairs(vim.fn.glob(folder() .. "/*/SKILL.md", false, true)) do
    table.insert(names, vim.fn.fnamemodify(path, ":h:t"))
  end
  table.sort(names)
  return names
end

function M.send(provider, prompt)
  if provider == "Codex" then
    local text = vim.tbl_map(function(line)
      return { { line } }
    end, vim.split(prompt, "\n", { plain = true }))
    require("sidekick.cli").send({ name = "codex", text = text, submit = false, focus = true })
  elseif provider == "Claude" then
    local ok =
      require("claudecode.terminal").send_to_terminal(prompt, { submit = false, focus = true })
    if not ok then
      return vim.notify(
        "Open Claude with <leader>acc first",
        vim.log.levels.WARN,
        { title = "Workspace" }
      )
    end
  else
    return
  end
  require("yggdrasil.engine").emit("PromptPrepared", { provider = provider })
end

function M.ask(prompt, skill, quest, dir)
  vim.ui.select({ "Codex", "Claude" }, { prompt = "Prepare a prompt in" }, function(choice)
    if choice then
      if
        quest
        and (
          dir ~= require("yggdrasil.git").repo()
          or not require("yggdrasil.campaign").matches(dir, quest)
        )
      then
        return vim.notify(
          "Quest changed. Reopen the request.",
          vim.log.levels.WARN,
          { title = "Workspace" }
        )
      end
      if skill and (choice == "Codex" or quest) then
        local results = require("yggdrasil.workbench.results")
        local run = results.request(skill, choice)
        if quest then
          require("yggdrasil.campaign").result(dir, quest, run)
          if choice == "Claude" then
            local win = require("yggdrasil.claude_panel").window()
            if win then
              results.watch(api.nvim_win_get_buf(win), nil, choice)
            end
          end
        end
        prompt = prompt .. '\nInclude "run":"' .. run .. '" in the final compact YGG_RESULT JSON.'
      end
      M.send(choice, prompt)
    end
  end)
end

function M.skill(name, args, quest, dir)
  local root = dir or require("yggdrasil.git").repo()
  local names = M.skills()
  local function prepare(skill, value)
    if not value then
      return
    end
    local path = folder()
    M.ask(
      ("Read and follow %s/%s/SKILL.md and %s/RESULT.md. Project: %s. Request: %s"):format(
        path,
        skill,
        path,
        root,
        value
      ) .. require("yggdrasil.campaign.actions").context(quest),
      skill,
      quest,
      root
    )
  end
  local function pick(skill)
    if not skill then
      return
    end
    if not vim.tbl_contains(names, skill) then
      return vim.notify("Unknown skill " .. skill, vim.log.levels.WARN, { title = "Workspace" })
    end
    if args and args ~= "" then
      return prepare(skill, args)
    end
    vim.ui.input({ prompt = skill .. " · ticket, PR or scope: " }, function(input)
      prepare(skill, input)
    end)
  end
  if name then
    return pick(name)
  end
  vim.ui.select(names, { prompt = "Yggdrasil skills" }, pick)
end

function M.selection()
  local lines = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() })
  local path = api.nvim_buf_get_name(0)
  M.ask(("Review this selection from %s\n%s"):format(path, table.concat(lines, "\n")))
end

function M.diagnostics()
  require("yggdrasil.workbench.rush").open(false)
end

--- Opens changed files with a diff preview and reversible staging on Tab.
function M.status()
  local root = require("yggdrasil.git").repo()
  Snacks.picker.git_status({
    cwd = root,
    title = "Changes · " .. vim.fs.basename(root),
    win = { input = { keys = { ["<C-r>"] = false } } },
  })
end

--- Opens searchable commit history with the selected patch alongside it.
function M.history()
  local root = require("yggdrasil.git").repo()
  Snacks.picker.git_log({ cwd = root, title = "History · " .. vim.fs.basename(root) })
end

--- Opens the single user guide in a new tab, preserving the current workspace.
function M.guide()
  vim.cmd.tabnew(vim.fn.fnameescape(require("yggdrasil.utils").root() .. "/docs/guide.md"))
end

function M.setup()
  api.nvim_create_user_command("YggGuide", M.guide, { desc = "Open the unified English guide" })
  require("yggdrasil.workbench.composer").install()
  require("yggdrasil.workbench.preview").install()
  require("yggdrasil.workbench.layout").install()
  api.nvim_create_user_command("QuestFiles", function()
    require("yggdrasil.workbench.context").open()
  end, { desc = "Files for active quest" })
  require("yggdrasil.git.provider").setup()

  api.nvim_create_user_command("BossRush", function()
    require("yggdrasil.workbench.rush").open(true)
  end, { desc = "Project errors and warnings" })
  api.nvim_create_user_command("TimeTravel", function(cmd)
    local timeline = require("yggdrasil.workbench.timeline")
    if cmd.range > 0 then
      timeline.open(cmd.line1, cmd.line2)
    else
      timeline.open()
    end
  end, { range = true, desc = "Explore history of this function or range" })
  api.nvim_create_user_command("SkillTree", function()
    require("yggdrasil.workbench.practice").open()
  end, { desc = "Practice Vim motions" })

  api.nvim_create_user_command("YggSkill", function(cmd)
    M.skill(cmd.fargs[1], table.concat(cmd.fargs, " ", 2))
  end, {
    nargs = "*",
    complete = function()
      return M.skills()
    end,
    desc = "Prepare a skill in Claude or Codex",
  })
  require("yggdrasil.workbench.workspace").setup()
  require("yggdrasil.workbench.spirits").setup()
end
return M
