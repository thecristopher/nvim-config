-- An explicit, offline inventory of the active lazy.nvim configuration.
local M = {}
local actions = require("yggdrasil.plugin_audit.actions")

local function read(path)
  local stat = vim.uv.fs_stat(path)
  if not stat or stat.type ~= "file" or stat.size > 2 * 1024 * 1024 then
    return nil
  end
  local ok, lines = pcall(vim.fn.readfile, path)
  return ok and table.concat(lines, "\n") or nil
end

local function head(plugin)
  if type(plugin.dir) ~= "string" then
    return nil
  end
  local git = vim.fs.joinpath(plugin.dir, ".git")
  -- Do not resolve arbitrary gitdir pointers. Ordinary lazy clone directories are enough.
  return actions.head(function(path)
    return read(vim.fs.joinpath(git, path))
  end)
end

function M.open(issues)
  local config = package.loaded["lazy.core.config"]
  if not config or type(config.plugins) ~= "table" then
    return vim.notify(
      "lazy.nvim has not resolved the plugin specs",
      vim.log.levels.WARN,
      { title = "Plugin audit" }
    )
  end
  local lock_path = config.options and config.options.lockfile
  local raw = type(lock_path) == "string" and read(lock_path)
  local ok, lock = pcall(vim.json.decode, raw or "")
  if not ok or type(lock) ~= "table" then
    return vim.notify(
      "Plugin lock file unavailable or invalid",
      vim.log.levels.WARN,
      { title = "Plugin audit" }
    )
  end
  local rows = actions.rows(config.plugins, lock, head)
  local counts = {}
  local lines =
    { "", "  Plugin                         State              Pinned       Installed", "" }
  for _, row in ipairs(rows) do
    counts[row.status] = (counts[row.status] or 0) + 1
    if not issues or row.status ~= "matched" then
      local name = require("yggdrasil.ui.text").fit(vim.fn.strtrans(row.name), 28)
      name = name .. string.rep(" ", math.max(0, 28 - vim.fn.strdisplaywidth(name)))
      table.insert(
        lines,
        ("  %s %s %-16s %-12s %s"):format(
          name,
          row.loaded and "●" or " ",
          row.status,
          row.pin and row.pin:sub(1, 10) or "?",
          row.actual and row.actual:sub(1, 10) or "?"
        )
      )
    end
  end
  local summary = {}
  for _, status in ipairs(vim.fn.sort(vim.tbl_keys(counts))) do
    table.insert(summary, counts[status] .. " " .. status)
  end
  lines[1] = "  " .. table.concat(summary, " · ")
  require("yggdrasil.ui.panel").open({
    title = "Plugin audit · " .. (issues and "exceptions" or "all"),
    lines = lines,
    width = 110,
    footer = "f exceptions/all   r refresh   q close",
    keys = {
      r = function(_, close)
        close()
        M.open(issues)
      end,
      f = function(_, close)
        close()
        M.open(not issues)
      end,
    },
  })
end

function M.setup()
  vim.api.nvim_create_user_command("YggPlugins", function()
    M.open(false)
  end, { desc = "Inspect installed plugin pins offline" })
end

return M
