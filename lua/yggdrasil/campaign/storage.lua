local M = {}
local store = require("yggdrasil.campaign.store")
local function mb(n)
  return ("%.2f MB"):format(n / 1048576)
end
function M.show(op)
  if op == "clean" then
    if
      vim.fn.confirm(
        "Remove expired unpinned activity and task metadata across projects?",
        "&Cancel\n&Clean",
        1
      ) ~= 2
    then
      return
    end
  end
  store.request(nil, { op = op or "stats" }, function(s)
    local lines = {
      "Campaign     " .. mb(s.size) .. "   ·   reusable " .. mb(s.reusable),
      "Voice cache  " .. mb(s.audio) .. "   ·   :Voice prune for obsolete clips",
      "Snapshots    " .. mb(s.snapshots) .. "   ·   last three kept",
      ("Quests       %d open   ·   %d completed"):format(s.active, s.closed),
      ("Expired      %d transient records across projects"):format(s.eligible),
      "Last cleanup " .. (s.last > 0 and os.date("%Y-%m-%d %H:%M", s.last) or "pending"),
      "",
      "Active quests, pinned history, decisions and XP are preserved.",
      "Snapshots are local. Keep a separate copy before moving devices.",
    }
    if s.audio > (vim.g.yggdrasil_audio_mb or 1024) * 1048576 then
      table.insert(lines, "Voice cache above budget. Check :Voice prune.")
    end
    if s.size > (vim.g.yggdrasil_campaign_mb or 500) * 1048576 then
      table.insert(lines, "Above soft budget. Review long-lived records and backups.")
    end
    if s.removed then
      table.insert(lines, "Removed " .. s.removed .. " expired records.")
    end
    if s.backup then
      table.insert(lines, "Verified " .. s.backup)
    end
    local function action(key)
      return function(_, close)
        close()
        M.show(key)
      end
    end
    require("yggdrasil.ui.panel").open({
      title = "Storage",
      lines = lines,
      width = 78,
      footer = "p preview   b backup   c clean   q close",
      keys = { p = action("stats"), b = action("backup"), c = action("clean") },
    })
  end)
end

function M.tasks(root)
  store.request(root, { op = "tasks" }, function(rows)
    local lines = { "Recent task results · this project", "" }
    for _, t in ipairs(rows) do
      table.insert(
        lines,
        ("%s  %s · %s · %.1fs"):format(
          os.date("%m-%d %H:%M", t.at),
          t.name,
          t.status,
          t.ms / 1000
        )
      )
    end
    if #rows == 0 then
      table.insert(lines, "Enable vim.g.yggdrasil_task_history to record outcomes.")
    end
    require("yggdrasil.ui.panel").open({ title = "Campaign · tasks", lines = lines, width = 82 })
  end)
end
return M
