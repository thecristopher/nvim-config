-- Compare the change sets against their own pinned bases. Read file patches only on Enter.
local M = {}
local api = vim.api
local panel = require("yggdrasil.ui.panel")
local git = require("yggdrasil.workbench.spirits.git")

function M.stats(raw, untracked)
  local summary = { files = {}, added = 0, removed = 0, binaries = 0, new = 0 }
  for record in raw:gmatch("[^%z]+") do
    local plus, minus, path = record:match("^([%d%-]+)\t([%d%-]+)\t(.+)$")
    if path then
      if plus == "-" then
        summary.binaries = summary.binaries + 1
        summary.files[path] = "binary"
      else
        summary.added = summary.added + tonumber(plus)
        summary.removed = summary.removed + tonumber(minus)
        summary.files[path] = "+" .. plus .. " -" .. minus
      end
    end
  end
  for path in untracked:gmatch("[^%z]+") do
    if not summary.files[path] then
      summary.files[path] = "untracked"
      summary.new = summary.new + 1
    end
  end
  return summary
end

local function collect(item, done)
  git.stats(item, function(raw, new, err)
    if not raw then
      return done(nil, err)
    end
    done(M.stats(raw, new))
  end)
end

function M.overlap(a, b)
  local paths, shared = {}, 0
  for path in pairs(a.files) do
    table.insert(paths, path)
    if b.files[path] then
      shared = shared + 1
    end
  end
  for path in pairs(b.files) do
    if not a.files[path] then
      table.insert(paths, path)
    end
  end
  table.sort(paths, function(x, y)
    local both = a.files[x] and b.files[x] ~= nil or false
    local other = a.files[y] and b.files[y] ~= nil or false
    if both ~= other then
      return both
    end
    return x < y
  end)
  return paths, shared
end

local function label(s)
  local item = s.item
  local ops = require("yggdrasil.workbench.spirits.operations")
  local report = ops.result(s)
  return ("%s · %s · %s · %s · %s%s"):format(
    item.provider,
    item.skill,
    item.id:sub(1, 6),
    item.base:sub(1, 8),
    ops.phase(s),
    report ~= "" and " · " .. vim.fn.strtrans(report) or ""
  )
end
-- Load a file only after Enter. Ignore late replies when selection or focus changed.
local function inspect(path, a, b, left, right)
  local win, buf = api.nvim_get_current_win(), api.nvim_get_current_buf()
  local row = api.nvim_win_get_cursor(win)[1]
  local sides = {}
  local function show(i, lines)
    if
      api.nvim_get_current_win() ~= win
      or api.nvim_get_current_buf() ~= buf
      or api.nvim_win_get_cursor(win)[1] ~= row
    then
      return
    end
    sides[i] = lines
    if not sides[1] or not sides[2] then
      return
    end
    local out = { "  A  " .. label(a), "" }
    vim.list_extend(out, sides[1])
    local start = #out + 2
    vim.list_extend(out, { "", "  B  " .. label(b), "" })
    vim.list_extend(out, sides[2])
    local function jump(line)
      api.nvim_win_set_cursor(0, { line, 0 })
      vim.cmd("normal! zt")
    end
    local _, detail = panel.open({
      title = vim.fn.strtrans(path),
      lines = out,
      width = 116,
      footer = "a jump A   b jump B   q back",
      keys = {
        a = function()
          jump(1)
        end,
        b = function()
          jump(start)
        end,
      },
    })
    vim.bo[detail].syntax = "diff"
  end
  local function read(i, s, stat)
    if not stat then
      return show(i, { "  No change reported for this path." })
    end
    if stat == "binary" then
      return show(i, { "  Binary change." })
    end
    git.verify(s.item, function(item, why)
      if not item then
        return show(i, { vim.fn.strtrans(why) })
      end
      require("yggdrasil.workbench.spirits.patch").preview(
        { item = item },
        { path = path, extra = stat == "untracked" },
        function(plan, err)
          if not plan then
            return show(i, { vim.fn.strtrans(err or "Refresh the comparison.") })
          end
          show(i, vim.split(plan.patch:gsub("\r\n", "\n"), "\n", { plain = true }))
        end
      )
    end)
  end
  read(1, a, left.files[path])
  read(2, b, right.files[path])
end

local function describe(stats)
  return ("     %d files     +%d -%d tracked     %d binary     %d untracked"):format(
    vim.tbl_count(stats.files),
    stats.added,
    stats.removed,
    stats.binaries,
    stats.new
  )
end
function M.open(a, b, review)
  if a.item.path == b.item.path then
    return vim.notify("Choose a second spirit", vim.log.levels.INFO, { title = "Spirits" })
  end
  local win, buf = api.nvim_get_current_win(), api.nvim_get_current_buf()
  local pair = {}
  local failed = false
  local function receive(index)
    return function(stats, err)
      if failed or api.nvim_get_current_win() ~= win or api.nvim_get_current_buf() ~= buf then
        return
      end
      if not stats then
        failed = true
        return vim.notify(err, vim.log.levels.WARN, { title = "Spirits" })
      end
      pair[index] = stats
      if not (pair[1] and pair[2]) then
        return
      end
      local left, right = pair[1], pair[2]
      local same = (a.item.project or a.item.root) == (b.item.project or b.item.root)
        and a.item.base == b.item.base
      local paths, shared = M.overlap(left, right)
      local lines = {
        "  A  " .. label(a),
        "     " .. vim.fn.strtrans(a.item.root),
        describe(left),
        "",
        "  B  " .. label(b),
        "     " .. vim.fn.strtrans(b.item.root),
        describe(right),
        "",
      }
      if same then
        table.insert(
          lines,
          ("  %d %s touched by both · shared paths first"):format(
            shared,
            shared == 1 and "path" or "paths"
          )
        )
      else
        table.insert(
          lines,
          "  Different projects or bases · matching names alone do not imply overlap"
        )
      end
      table.insert(lines, "  A              B              Path")
      local header = #lines
      for _, path in ipairs(paths) do
        table.insert(
          lines,
          ("  %-14s %-14s %s"):format(
            left.files[path] or "-",
            right.files[path] or "-",
            vim.fn.strtrans(path)
          )
        )
      end
      if #paths == 0 then
        table.insert(lines, "  Neither checkout has file changes.")
      end
      local comparison = panel.open({
        title = "Spirit comparison",
        width = 114,
        lines = lines,
        footer = "Enter compare file   a review A   b review B   q back",
        keys = {
          ["<CR>"] = function(row)
            local path = paths[row - header]
            if path then
              inspect(path, a, b, left, right)
            end
          end,
          a = function()
            review(a.item)
          end,
          b = function()
            review(b.item)
          end,
        },
      })
      if #paths > 0 then
        api.nvim_win_set_cursor(comparison, { header + 1, 0 })
      end
    end
  end
  collect(a.item, receive(1))
  collect(b.item, receive(2))
end
return M
