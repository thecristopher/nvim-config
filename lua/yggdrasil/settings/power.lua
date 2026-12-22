-- An automatic profile is a session overlay. Never persist machine power state.
local M = {}
local timer
local generation = 0

function M.source(text)
  if text:find("Battery Power", 1, true) or text:match("^Discharging") then
    return "battery"
  end
  if text:find("AC Power", 1, true) or text:match("^Charging") or text:match("^Full") then
    return "balanced"
  end
end

function M.stop()
  generation = generation + 1
  if timer then
    timer:stop()
    timer:close()
    timer = nil
  end
end

function M.start(apply)
  M.stop()
  local id = generation
  local file = vim.fn.glob("/sys/class/power_supply/BAT*/status", false, true)[1]
  local mac = vim.fn.executable("pmset") == 1
  if not mac and not file then
    vim.notify("No supported power source detected", vim.log.levels.WARN, { title = "Settings" })
    return false
  end
  local last
  local function read(text)
    local name = M.source(text)
    if name and generation == id and last ~= name then
      last = name
      apply(name)
    end
  end
  timer = assert(vim.uv.new_timer())
  timer:start(
    0,
    60000,
    vim.schedule_wrap(function()
      if generation ~= id then
        return
      end
      if mac then
        vim.system(
          { "pmset", "-g", "batt" },
          { text = true, timeout = 3000 },
          vim.schedule_wrap(function(res)
            if res.code == 0 then
              read(res.stdout or "")
            end
          end)
        )
      elseif file then
        local ok, lines = pcall(vim.fn.readfile, file, "", 1)
        if ok then
          read(lines[1] or "")
        end
      end
    end)
  )
  return true
end
return M
