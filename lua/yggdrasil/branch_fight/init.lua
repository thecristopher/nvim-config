-- A new branch of work brings the region's boss: creating a feature/, bugfix/, hotfix/, dev/ or
-- develop/ branch calls it, and its first commit, its first push and its PR each land a hit, the
-- PR fells it. The bar only shows at those moments. Fights live in yggdrasil_branch_fights.json in
-- state, keyed by repo and branch, so they carry over between sessions.
local actions = require("yggdrasil.branch_fight.actions")

local M = {}

local state_file = vim.fn.stdpath("state") .. "/yggdrasil_branch_fights.json"
-- fights by actions.key, read once
local fights
-- the branch last seen per repo, so entering a buffer only asks git when the branch moved
local seen = {}

local function read()
  if fights then
    return fights
  end
  local ok, lines = pcall(vim.fn.readfile, state_file)
  local decoded_ok, decoded = pcall(vim.json.decode, ok and table.concat(lines, "\n") or "")
  fights = (decoded_ok and type(decoded) == "table") and decoded or {}
  return fights
end

local function save()
  fights = actions.prune(read(), tostring(os.date("%Y-%m-%d")))
  -- an empty table encodes as a list, which still decodes back to an empty table
  require("yggdrasil.utils").write_state(state_file, { vim.json.encode(fights) })
end

-- two quick questions to git: does the branch track a remote, and how many commits only live here
local function ask_git(root, callback)
  vim.system(
    { "git", "-C", root, "rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{u}" },
    { text = true },
    function(upstream)
      vim.system(
        { "git", "-C", root, "rev-list", "--count", "HEAD", "--not", "--remotes" },
        { text = true },
        vim.schedule_wrap(function(count)
          if count.code == 0 then
            callback({
              upstream = upstream.code == 0,
              unpushed = tonumber(vim.trim(count.stdout)) or 0,
            })
          end
        end)
      )
    end
  )
end

local function show(branch, from, to, banner)
  local peak = #actions.STEPS
  require("yggdrasil.boss").moment(vim.api.nvim_get_current_buf(), {
    name = actions.name(require("yggdrasil.boss").region_boss(), branch),
    from = from,
    to = to,
    peak = peak,
    banner = banner,
  })
end

local function begin(root, branch)
  read()[actions.key(root, branch)] = { done = {}, day = tostring(os.date("%Y-%m-%d")) }
  save()
  local left = #actions.STEPS
  show(branch, left, left)
  if vim.g.yggdrasil_boss ~= false then
    require("yggdrasil.voice").say("boss_appeared")
  end
end

-- lands the hits for every step reached since the last look, nothing when none was
---@return boolean felled
local function land(root, branch, reached, banner)
  local key = actions.key(root, branch)
  local fight = read()[key]
  if not fight then
    return false
  end
  local before = actions.left(fight.done)
  fight.done = actions.advance(fight.done, reached)
  fight.day = tostring(os.date("%Y-%m-%d"))
  local after = actions.left(fight.done)
  if after == before then
    return false
  end
  if after == 0 then
    fights[key] = nil
  end
  save()
  show(branch, before, after, banner)
  return after == 0
end

--- Looks at the repo's branch: a fresh branch of work calls its boss, and a branch already in a
--- fight takes a hit for every commit or push made since the last look.
---@param root string|nil repo root, the current one when nil
function M.check(root)
  root = root or require("yggdrasil.repos").root()
  local branch = root and require("yggdrasil.repos").branch(root)
  if not root or not branch or not actions.kind(branch) then
    return
  end
  seen[root] = branch
  ask_git(root, function(facts)
    if read()[actions.key(root, branch)] then
      return land(root, branch, actions.reached(facts))
    end
    if actions.is_fresh(facts) then
      begin(root, branch)
    end
  end)
end

--- Lands the last hit when the branch's PR opens. The PR's own banner celebrates it.
---@param root string
---@param branch string
---@return string|nil boss the boss just felled, nil when the branch had no fight left
function M.pr_opened(root, branch)
  local felled = land(root, branch, { committed = true, pushed = true, pr_opened = true }, false)
  if felled then
    return actions.name(require("yggdrasil.boss").region_boss(), branch)
  end
  return nil
end

local function entered(buf)
  if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "" then
    return
  end
  local root = require("yggdrasil.repos").root(vim.fs.dirname(vim.api.nvim_buf_get_name(buf)))
  -- reading HEAD is a single small file, git only runs when the branch changed under us
  if root and seen[root] ~= require("yggdrasil.repos").branch(root) then
    M.check(root)
  end
end

function M.setup()
  local group = vim.api.nvim_create_augroup("yggdrasil_branch_fight", { clear = true })
  vim.api.nvim_create_autocmd("BufEnter", {
    group = group,
    callback = function(ev)
      -- the first frame never waits on git
      if vim.v.vim_did_enter == 1 then
        vim.schedule(function()
          entered(ev.buf)
        end)
      end
    end,
  })
  vim.api.nvim_create_autocmd("VimEnter", {
    group = group,
    once = true,
    callback = function()
      vim.defer_fn(M.check, 2000)
    end,
  })
  -- a commit, push or checkout made in another terminal shows up when the editor gets focus back
  vim.api.nvim_create_autocmd("FocusGained", {
    group = group,
    callback = function()
      M.check()
    end,
  })
end

return M
