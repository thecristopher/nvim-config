-- The cinema: moments shot like a game's cutscenes. Big banners play inside letterbox bars, every
-- foe an edit fells pops a damage number, a window moving to another buffer burns the old page
-- away, a commit hits its branch's boss and a PR fells it
-- (sendoff.lua), and :Lantern leaves only the lines around the cursor in the light.
-- vim.g.yggdrasil_cinema = false turns the moments off, the lantern stays a choice of its own.
local M = {}

local function enabled()
  return vim.g.yggdrasil_cinema ~= false and require("yggdrasil.motion").enabled()
end

--- Plays the letterbox bars around a banner when its kind is big enough.
---@param name string banner kind
---@param duration integer ms the banner stays
function M.banner(name, duration, kind)
  if enabled() and require("yggdrasil.cinema.actions").letterboxed(name, kind) then
    require("yggdrasil.cinema.letterbox").play(duration)
  end
end

--- Whether the moments may play at all.
---@return boolean
function M.enabled()
  return enabled()
end

--- Pops the damage of the foes an edit just felled beside the cursor line.
---@param buf integer the buffer the foes left
---@param kills table<string, integer> felled count by bestiary key
---@param name_of fun(key: string): string names a foe from the lore
function M.damage(buf, kills, name_of)
  if not enabled() or buf ~= vim.api.nvim_get_current_buf() then
    return
  end
  require("yggdrasil.cinema.damage").show(vim.api.nvim_get_current_win(), kills, name_of)
end

--- Lights the lantern or puts it out.
function M.toggle_lantern()
  local lantern = require("yggdrasil.cinema.lantern")
  lantern.toggle()
  vim.notify(
    lantern.lit() and "Lantern lit" or "Lantern out",
    vim.log.levels.INFO,
    { title = "Lantern" }
  )
end

function M.setup()
  local group = vim.api.nvim_create_augroup("yggdrasil_cinema", { clear = true })
  local function stop_route()
    local route = package.loaded["yggdrasil.cinema.route"]
    if route then
      route.stop()
    end
  end
  vim.api.nvim_create_autocmd({ "VimResized", "TabLeave", "FocusLost", "DirChanged" }, {
    group = group,
    callback = stop_route,
  })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = { "YggdrasilMotion", "YggdrasilCommitted", "YggdrasilPublished" },
    callback = stop_route,
  })
  vim.api.nvim_create_autocmd("BufLeave", {
    group = group,
    callback = function()
      if enabled() then
        require("yggdrasil.cinema.transition").remember()
      end
    end,
  })
  vim.api.nvim_create_autocmd("BufEnter", {
    group = group,
    callback = function()
      if enabled() and vim.v.vim_did_enter == 1 then
        require("yggdrasil.cinema.transition").play()
      end
    end,
  })
  vim.api.nvim_create_user_command("Lantern", M.toggle_lantern, {
    desc = "Leave only the lines around the cursor in the light",
  })
  vim.api.nvim_create_user_command("Cutscene", function(cmd)
    require("yggdrasil.cinema.sendoff").preview(cmd.args)
  end, {
    nargs = "*",
    complete = function(_, line)
      if line:match("^%S+%s+%l+%s") then
        return require("yggdrasil.cinema.battle").drawn()
      end
      return { "commit", "pr" }
    end,
    desc = "Preview the scene of a commit or a PR: :Cutscene [commit|pr] [boss]",
  })
end

return M
