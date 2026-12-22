-- Opt-in practice. Persist totals by motion family only.
local M = {}
local api = vim.api
local namespace = api.nvim_create_namespace("yggdrasil_practice")
local path = vim.fn.stdpath("state") .. "/yggdrasil_practice.json"
local branches = {
  { "words", "Footwork", "w b e W B E", "Cross words and punctuation" },
  { "edges", "Precision", "0 ^ $", "Reach the start or end of a line" },
  { "blocks", "Traversal", "{ }", "Jump between paragraphs" },
  { "pairs", "Alignment", "%", "Find a matching delimiter" },
  { "search", "Pursuit", "n N * #", "Follow a search or a word" },
}
local keys = {}
for _, branch in ipairs(branches) do
  for key in branch[3]:gmatch("%S+") do
    keys[key] = branch[1]
  end
end
local group, pending
local delta = {}
local function flush()
  if not next(delta) then
    return
  end
  local changes = delta
  delta = {}
  require("yggdrasil.state").update(path, function(data)
    for name, count in pairs(changes) do
      data[name] = (data[name] or 0) + count
    end
    return data
  end, function(ok)
    if not ok then
      for name, count in pairs(changes) do
        delta[name] = (delta[name] or 0) + count
      end
      vim.notify(
        "Practice totals could not be saved",
        vim.log.levels.WARN,
        { title = "Skill Tree" }
      )
    end
  end)
end
function M.moved(before, win, buf, tick, pos)
  if
    before
    and before.win == win
    and before.buf == buf
    and before.tick == tick
    and (before.pos[1] ~= pos[1] or before.pos[2] ~= pos[2])
  then
    return before.branch
  end
end
function M.stop()
  if not group then
    return
  end
  vim.on_key(nil, namespace)
  api.nvim_del_augroup_by_id(group)
  group, pending = nil, nil
  flush()
end
function M.start()
  if group then
    return
  end
  group = api.nvim_create_augroup("yggdrasil_practice", { clear = true })
  vim.on_key(function(key, typed)
    pending = nil
    if
      not keys[key]
      or key ~= typed
      or api.nvim_get_mode().mode ~= "n"
      or vim.bo.buftype ~= ""
      or vim.fn.reg_executing() ~= ""
    then
      return
    end
    pending = {
      branch = keys[key],
      win = api.nvim_get_current_win(),
      buf = api.nvim_get_current_buf(),
      tick = api.nvim_buf_get_changedtick(0),
      pos = api.nvim_win_get_cursor(0),
    }
  end, namespace)
  api.nvim_create_autocmd("CursorMoved", {
    group = group,
    callback = function()
      if not pending then
        return
      end
      local branch = M.moved(
        pending,
        api.nvim_get_current_win(),
        api.nvim_get_current_buf(),
        api.nvim_buf_get_changedtick(0),
        api.nvim_win_get_cursor(0)
      )
      pending = nil
      if branch then
        delta[branch] = (delta[branch] or 0) + 1
      end
    end,
  })
  api.nvim_create_autocmd({ "FocusLost", "VimLeavePre" }, { group = group, callback = flush })
end
function M.rows(totals)
  local rows = {}
  for _, branch in ipairs(branches) do
    local count = totals[branch[1]] or 0
    local level = count >= 100 and "Master"
      or count >= 30 and "Adept"
      or count >= 10 and "Scout"
      or "Novice"
    local goal = count >= 30 and 100 or count >= 10 and 30 or 10
    local filled = math.min(10, math.floor(10 * count / goal))
    rows[#rows + 1] = ("  %-10s  %-12s  %s%s  %3d/%d  %s"):format(
      branch[2],
      branch[3],
      ("◆"):rep(filled),
      ("·"):rep(10 - filled),
      count,
      goal,
      level
    )
    rows[#rows + 1] = "              " .. branch[4]
  end
  return rows
end
function M.open()
  local totals = require("yggdrasil.utils").read_json_state(path) or {}
  for name, count in pairs(delta) do
    totals[name] = (totals[name] or 0) + count
  end
  require("yggdrasil.ui.panel").open({
    title = "Skill Tree · " .. (group and "practicing" or "paused"),
    width = 72,
    lines = M.rows(totals),
    footer = group and "p pause and save   q close" or "p start practice   q close",
    keys = {
      p = function(_, close)
        close()
        if group then
          M.stop()
        else
          M.start()
        end
        vim.notify(
          group and "Movement practice started" or "Movement practice paused",
          vim.log.levels.INFO,
          { title = "Skill Tree" }
        )
      end,
    },
  })
end
return M
