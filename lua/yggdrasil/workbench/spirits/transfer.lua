-- Select from the snapshot displayed on screen. Only Ctrl-S plus confirmation may apply it.
local patch = require("yggdrasil.workbench.spirits.patch")
local panel = require("yggdrasil.ui.panel")
local api = vim.api
local M = {}
local applying = {}
local ns = api.nvim_create_namespace("yggdrasil_spirit_transfer")

local function warn(msg)
  vim.notify(msg or "Could not load changes", vim.log.levels.WARN, { title = "Spirit Summons" })
end

local function active(win, buf)
  return api.nvim_get_current_win() == win and api.nvim_get_current_buf() == buf
end

local function lines_for(plan)
  local lines = {}
  local rows = {}
  local function append(text)
    if text ~= "" then
      vim.list_extend(
        lines,
        vim.split(text:gsub("\n$", ""):gsub("\r\n", "\n"), "\n", { plain = true })
      )
    end
  end
  append(plan.header)
  for index, part in ipairs(plan.parts) do
    rows[index] = #lines + 1
    append(part)
  end
  return lines, rows
end

local function preview(plan)
  local lines, rows = lines_for(plan)
  local selected = {}
  local count = 0
  local win, buf
  local ctx = plan.ctx
  local path = plan.file.path
  local target = ctx.root .. "/" .. path
  local function current(row)
    for i = #rows, 1, -1 do
      if row >= rows[i] then
        return i
      end
    end
    return 1
  end
  local function draw()
    api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    for i, row in ipairs(rows) do
      api.nvim_buf_set_extmark(buf, ns, row - 1, 0, {
        sign_text = selected[i] and "✓" or "○",
        sign_hl_group = selected[i] and "DiagnosticOk" or "Comment",
        line_hl_group = selected[i] and "Visual" or nil,
      })
    end
    local title = ("%d/%d · %s → %s · %s"):format(
      count,
      #rows,
      ctx.item.provider,
      ctx.branch,
      path
    )
    api.nvim_win_set_config(win, { title = " " .. require("yggdrasil.skin").title(title) .. " " })
  end
  local function jump(index)
    api.nvim_win_set_cursor(win, { rows[index], 0 })
  end
  local function toggle(row)
    if applying[target] then
      return
    end
    local i = current(row)
    selected[i] = not selected[i]
    count = count + (selected[i] and 1 or -1)
    draw()
    jump(math.min(i + 1, #rows))
  end
  local function submit(_, close)
    if applying[target] then
      return warn("Already applying changes to this file")
    end
    if count == 0 then
      return warn("Select a change with Tab first")
    end
    local action = plan.patch:find("\ndeleted file mode ", 1, true) and "Delete file"
      or plan.patch:find("\nnew file mode ", 1, true) and "Create file"
      or "Apply changes"
    local question = ("%s · %d of %d selected\nFrom %s · %s · %s\nTo %s @ %s\n%s\nThe index will stay unchanged."):format(
      action,
      count,
      #rows,
      ctx.item.provider,
      ctx.item.skill,
      ctx.item.id,
      ctx.branch,
      ctx.head:sub(1, 10),
      target
    )
    if vim.fn.confirm(question, "&Apply\n&Cancel", 2) ~= 1 then
      return
    end
    applying[target] = true
    patch.apply(plan, selected, function(file, err)
      applying[target] = nil
      if not file then
        return warn(err)
      end
      close()
      for _, id in ipairs(api.nvim_list_bufs()) do
        if
          api.nvim_buf_is_loaded(id)
          and not vim.bo[id].modified
          and api.nvim_buf_get_name(id) == file
        then
          pcall(api.nvim_command, "checktime " .. id)
        end
      end
      require("yggdrasil.engine").emit(
        "SpiritApplied",
        { root = ctx.root, branch = ctx.branch, changes = count }
      )
      vim.notify(
        "Applied to " .. file .. " · unstaged",
        vim.log.levels.INFO,
        { title = "Spirit Summons" }
      )
    end, function()
      return active(win, buf)
    end)
  end
  win, buf = panel.open({
    title = "Review changes",
    lines = lines,
    width = 120,
    footer = "Tab mark   a all/none   [c ]c move   Ctrl-S apply   q back",
    keys = {
      ["<Tab>"] = toggle,
      a = function()
        if applying[target] then
          return
        end
        local all = count ~= #rows
        for i = 1, #rows do
          selected[i] = all
        end
        count = all and #rows or 0
        draw()
      end,
      ["]c"] = function(row)
        jump(current(row) % #rows + 1)
      end,
      ["[c"] = function(row)
        jump((current(row) - 2) % #rows + 1)
      end,
      ["<C-s>"] = submit,
    },
  })
  vim.wo[win].signcolumn = "yes"
  vim.bo[buf].syntax = "diff"
  draw()
  jump(1)
end

function M.open(item)
  local source, origin = api.nvim_get_current_win(), api.nvim_get_current_buf()
  patch.list(item, function(ctx, err)
    if not active(source, origin) then
      return
    end
    if not ctx then
      return warn(err)
    end
    if #ctx.files == 0 then
      return vim.notify(
        "No changes since the spirit's base commit",
        vim.log.levels.INFO,
        { title = "Spirits" }
      )
    end
    local lines = {}
    for _, file in ipairs(ctx.files) do
      table.insert(lines, (file.extra and "  NEW    " or "  DIFF   ") .. vim.fn.strtrans(file.path))
    end
    local win, buf
    local waiting = false
    win, buf = panel.open({
      title = "Integrate · " .. vim.fs.basename(ctx.root) .. " · " .. ctx.branch,
      lines = lines,
      width = 104,
      footer = "Enter review file   q back",
      keys = {
        ["<CR>"] = function(row)
          if waiting then
            return
          end
          waiting = true
          patch.preview(ctx, ctx.files[row], function(plan, why)
            waiting = false
            if not active(win, buf) or api.nvim_win_get_cursor(win)[1] ~= row then
              return
            end
            if not plan then
              return warn(why)
            end
            preview(plan)
          end)
        end,
      },
    })
  end)
end
return M
