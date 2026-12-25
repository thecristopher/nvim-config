--- Locate the pause after a spoken gesture without delaying playback.
local M = {}

--- Return the first useful pause in milliseconds, skipping leading silence.
---@param log string
---@return integer?
function M.pause(log)
  for value in log:gmatch("silence_start: ([%d%.]+)") do
    local seconds = tonumber(value)
    if seconds and seconds >= 0.24 and seconds <= 1.1 then
      return math.floor(seconds * 1000 + 0.5)
    end
  end
end

--- Switch on the pause or on a reading beat when there is no reliable cue.
---@param path string?
---@param change fun()
function M.after(path, change)
  local start = vim.uv.now()
  local chosen = false
  local function choose(ms)
    if chosen then
      return
    end
    chosen = true
    vim.defer_fn(change, math.max(0, ms - (vim.uv.now() - start)))
  end
  if not path then
    return choose(1250)
  end
  if vim.fn.executable("ffmpeg") == 0 then
    return choose(820)
  end
  vim.defer_fn(function()
    choose(820)
  end, 500)
  local args = {
    "ffmpeg",
    "-nostdin",
    "-hide_banner",
    "-i",
    path,
    "-t",
    "1.25",
    "-af",
    "silencedetect=n=-38dB:d=0.08",
    "-f",
    "null",
    "-",
  }
  pcall(
    vim.system,
    args,
    { text = true, timeout = 500 },
    vim.schedule_wrap(function(res)
      choose(res.code == 0 and M.pause(res.stderr or "") or 820)
    end)
  )
end
return M
