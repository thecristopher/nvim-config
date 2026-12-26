-- Pure Fish Audio plumbing: the curl commands the studio runs and what their answers mean.
local curl = require("yggdrasil.utils.curl")

local M = {}

M.TTS_URL = "https://api.fish.audio/v1/tts"
M.WALLET_URL = "https://api.fish.audio/wallet/self/api-credit"
-- notifications are short and mono, so half the default bitrate halves the cache with no loss heard
M.BITRATE = 64
-- smaller than this is an error page, not a take
M.MIN_AUDIO_BYTES = 2000
M.TIMEOUT_S = 30

---The JSON body that asks Fish Audio to voice a take.
---@param text string the take, already rewritten for its model
---@param voice string the Fish Audio voice id
---@return string
function M.body(text, voice)
  return vim.json.encode({
    text = text,
    reference_id = voice,
    format = "mp3",
    mp3_bitrate = M.BITRATE,
    latency = "balanced",
  })
end

---The curl command that voices a take into a file and prints only the HTTP status. The key and
---the body go on stdin.
---@param key string the API key
---@param model string
---@param out string where the audio lands
---@param body string from M.body
---@return CurlCommand
function M.tts_command(key, model, out, body)
  local headers = {
    "Authorization: Bearer " .. key,
    "Content-Type: application/json",
    "model: " .. model,
  }
  return {
    "curl",
    "-sS",
    "--max-time",
    tostring(M.TIMEOUT_S),
    "-o",
    out,
    "-w",
    "%{http_code}",
    "--config",
    "-",
    M.TTS_URL,
    stdin = curl.config(headers, body),
  }
end

---The curl command that reads the prepaid balance.
---@param key string
---@return CurlCommand
function M.wallet_command(key)
  return {
    "curl",
    "-sS",
    "--max-time",
    "10",
    "--config",
    "-",
    M.WALLET_URL,
    stdin = curl.config({ "Authorization: Bearer " .. key }),
  }
end

---What a voicing answer means: ok, broke when the account has no credit left for the model, failed
---for anything else.
---@param code integer curl's exit code
---@param status string the HTTP status curl printed
---@param size integer bytes of the file it wrote
---@return "ok"|"broke"|"failed"
function M.outcome(code, status, size)
  if code ~= 0 then
    return "failed"
  end
  if status == "402" then
    return "broke"
  end
  if status == "200" and size >= M.MIN_AUDIO_BYTES then
    return "ok"
  end
  return "failed"
end

---The prepaid balance in a wallet answer, nil when it has none.
---@param text string|nil the answer's body
---@return number|nil dollars
function M.balance(text)
  local ok, data = pcall(vim.json.decode, text or "")
  return ok and type(data) == "table" and tonumber(data.credit) or nil
end

-- the loudness every new take is leveled to, the same for every voice so none sounds twice as loud
M.LOUDNESS = "loudnorm=I=-16:TP=-1.5:LRA=11"

---The ffmpeg call that levels a take's loudness into another file, at the cache's bitrate.
---@param input string the take as Fish Audio sent it
---@param output string where the leveled take lands
---@return string[]
function M.loudnorm_command(input, output)
  return {
    "ffmpeg",
    "-y",
    "-loglevel",
    "error",
    "-i",
    input,
    "-af",
    M.LOUDNESS,
    "-ar",
    "44100",
    "-b:a",
    M.BITRATE .. "k",
    output,
  }
end

return M
