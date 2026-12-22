-- The PRs waiting on your review, asked to gh search in the background while nvim has the focus.
-- Their count sits in the statusline, :Reviews lists them and a new one makes the character speak.
local actions = require("yggdrasil.reviews.actions")

local M = {}

---@type table[]|nil
local prs = nil
local timer = nil
local asking = false
local focused = true
local asked_at = nil

-- a focus coming back asks again only when the last answer is this old
M.FOCUS_AFTER_MS = 60000

local function enabled()
  return vim.g.yggdrasil_reviews ~= false and vim.fn.executable("gh") == 1
end

local function define_highlights()
  local p = require("yggdrasil.themes").palette()
  vim.api.nvim_set_hl(0, "YggReviews", { fg = p.peach, bg = p.surface0 })
end

local function settle(next_prs)
  local fresh = actions.fresh(prs, next_prs)
  local changed = next_prs ~= nil and not vim.deep_equal(prs, next_prs)
  prs = next_prs or prs
  require("yggdrasil.utils").refresh_statusline()
  if changed then
    vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilTodayChanged", modeline = false })
  end
  if #fresh > 0 and focused then
    require("yggdrasil.voice").say("review_requested", { count = tostring(#fresh) })
  end
end

local schedule

--- Asks gh for the open PRs that request your review, in the background.
function M.check()
  if not enabled() or asking then
    return
  end
  asking = true
  asked_at = vim.uv.now()
  vim.system(
    {
      "gh",
      "search",
      "prs",
      -- only the requests made to you, --review-requested also counts every team you are on
      "user-review-requested:@me",
      "--state=open",
      "--limit",
      "50",
      "--json",
      actions.FIELDS,
    },
    { text = true, timeout = 20000 },
    vim.schedule_wrap(function(result)
      asking = false
      if not enabled() then
        return
      end
      settle(result.code == 0 and actions.parse(result.stdout) or nil)
      schedule()
    end)
  )
end

-- none goes out while nvim is unfocused, the next focus asks right away
schedule = function()
  if not timer then
    return
  end
  timer:stop()
  timer:start(
    actions.POLL_MS,
    0,
    vim.schedule_wrap(function()
      if focused then
        M.check()
      end
    end)
  )
end

--- The statusline piece: the glyph and how many PRs wait, empty when none.
---@return string
function M.statusline()
  local label = actions.label(prs)
  if label == "" then
    return ""
  end
  return ("%%#YggReviews#%s%%*"):format(label)
end

--- The PRs waiting on you from the last answer, nil before the first one.
---@return table[]|nil
function M.list()
  return prs
end

--- Opens GitHub and launches the Claude skill for an unreviewed revision.
function M.pick()
  if not prs or #prs == 0 then
    vim.notify("No PR waits on your review", vim.log.levels.INFO, { title = "Reviews" })
    return M.check()
  end
  Snacks.picker({
    title = "Review requests",
    items = vim.tbl_map(function(pr)
      return { text = actions.row(pr), pr = pr, preview = { text = pr.url } }
    end, prs),
    format = function(item)
      return { { actions.GLYPH .. " ", "YggReviews" }, { item.text, "SnacksPickerFile" } }
    end,
    preview = "preview",
    confirm = function(picker, item)
      picker:close()
      if item then
        require("yggdrasil.reviews.flow").open(item.pr.url, true)
      end
    end,
    actions = {
      clicked_review = function(picker)
        local mouse = vim.fn.getmousepos()
        local list = picker.list
        if mouse.winid ~= list.win.win or mouse.line < 1 then
          return
        end
        local item = list:get(list:row2idx(mouse.line))
        if item then
          picker:close()
          require("yggdrasil.reviews.flow").open(item.pr.url, true)
        end
      end,
      review = function(picker, item)
        picker:close()
        if item then
          require("yggdrasil.reviews.flow").open(item.pr.url, false)
        end
      end,
    },
    win = {
      input = { keys = { ["<C-r>"] = { "review", mode = { "n", "i" } } } },
      list = { keys = { ["<LeftRelease>"] = "clicked_review", ["<C-r>"] = "review" } },
    },
  })
end

--- The HUD's item for the reviews waiting, nil while none waits or before gh answered.
---@return table|nil
function M.hub_item()
  if not prs or #prs == 0 then
    return nil
  end
  local desc = ("%d PRs wait on your review."):format(#prs)
  return {
    icon = actions.GLYPH,
    name = "Reviews",
    slot = "Reviews",
    count = #prs,
    desc = desc,
    use = M.pick,
    check = function()
      return vim.list_extend({ "Reviews", "" }, vim.tbl_map(actions.row, prs))
    end,
  }
end

function M.apply_settings()
  if not enabled() then
    if timer then
      timer:stop()
    end
    prs = nil
  elseif focused then
    M.check()
  end
end

function M.setup()
  define_highlights()
  local group = vim.api.nvim_create_augroup("yggdrasil_reviews", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = define_highlights })
  vim.api.nvim_create_autocmd("FocusLost", {
    group = group,
    callback = function()
      focused = false
    end,
  })
  vim.api.nvim_create_autocmd("FocusGained", {
    group = group,
    callback = function()
      focused = true
      require("yggdrasil.reviews.flow").poll()
      if not asked_at or vim.uv.now() - asked_at >= M.FOCUS_AFTER_MS then
        M.check()
      end
    end,
  })
  vim.api.nvim_create_user_command("Reviews", M.pick, { desc = "PRs waiting on your review" })
  vim.api.nvim_create_user_command("ReviewSync", function(cmd)
    require("yggdrasil.reviews.flow").retry(cmd.args)
  end, { nargs = "?", desc = "Sync your published GitHub decision to Jira" })
  local review_timer = assert(vim.uv.new_timer())
  review_timer:start(
    60000,
    60000,
    vim.schedule_wrap(function()
      if focused and enabled() then
        require("yggdrasil.reviews.flow").poll()
      end
    end)
  )
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = function()
      review_timer:close()
    end,
  })
  timer = assert(vim.uv.new_timer())
  vim.defer_fn(M.check, 5000)
end

return M
