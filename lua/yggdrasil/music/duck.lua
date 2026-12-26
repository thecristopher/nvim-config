-- Lowers Apple Music while a character's spoken line plays and brings it back up after, so the
-- voice is heard clearly. Follows yggdrasil/sound's User YggdrasilVoiceStarted and YggdrasilVoiceEnded.
-- The volume it came from is kept in state, so two editors never take the lowered one for yours, and
-- the next one to open brings it back after a crash.
-- vim.g.yggdrasil_music_duck = false leaves the music alone.
local actions = require("yggdrasil.music.actions.duck")

local M = {}

-- the volume before the voice, nil while the music is not lowered
local saved = nil
-- every duck and every restore takes a new number, so a late answer or step knows it is stale
local generation = 0

local FILE = vim.fn.stdpath("state") .. "/yggdrasil_music_duck.json"

local function alive(pid)
  return require("yggdrasil.utils").alive(pid)
end

local function record()
  return require("yggdrasil.utils").read_json_state(FILE)
end

-- whether this editor is still the one to bring the music back, another may have lowered it since
local function mine()
  local kept = record()
  return kept ~= nil and kept.pid == vim.fn.getpid()
end

local function forget()
  saved = nil
  if mine() then
    os.remove(FILE)
  end
end

local function set_volume(volume)
  pcall(vim.system, actions.set_volume_command(volume))
end

local function ask_volume(on_volume)
  pcall(
    vim.system,
    actions.volume_command(),
    { text = true },
    vim.schedule_wrap(function(result)
      local volume = actions.parse_volume(result.stdout)
      if volume then
        on_volume(volume)
      end
    end)
  )
end

-- keeps where the music comes from before lowering it, so a crash right after can still be undone
local function lower(volume, asked)
  require("yggdrasil.state").update(FILE, function(kept)
    -- the voice may already be over, or another duck took over, by the time Music answers
    if asked ~= generation or saved then
      return nil
    end
    local next_record = actions.take(kept, volume, vim.fn.getpid(), alive)
    return next_record, next_record
  end, function(ok, taken)
    if ok and taken then
      saved = taken.original
      set_volume(taken.lowered)
    end
  end)
end

local function playing_in_music()
  local track, source = require("yggdrasil.music").now_playing()
  return source == "music" and track ~= nil and track.playing
end

local function enabled()
  return vim.g.yggdrasil_music_duck ~= false and vim.fn.has("mac") == 1
end

---Lowers the music for a voice that just started, keeping its volume to bring it back.
function M.duck()
  generation = generation + 1
  if saved and not mine() then
    -- another editor lowered it after this one, its record says where it came from
    saved = nil
  end
  if saved then
    -- a restore was on its way, the new voice takes the music back down
    return set_volume(actions.lowered(saved))
  end
  if not enabled() or not playing_in_music() then
    return
  end
  local asked = generation
  ask_volume(function(volume)
    if volume > 0 then
      lower(volume, asked)
    end
  end)
end

local function climb(volumes, step, turn)
  if turn ~= generation or not saved then
    return
  end
  if not mine() then
    saved = nil
    return
  end
  set_volume(volumes[step])
  if step == #volumes then
    return forget()
  end
  vim.defer_fn(function()
    climb(volumes, step + 1, turn)
  end, actions.RESTORE_STEP_MS)
end

---Brings the music back to where it was, gently, unless another voice started meanwhile.
function M.restore()
  -- a line cut by the next one ends after the next one started, the music stays down for it
  if require("yggdrasil.sound").speaking() then
    return
  end
  generation = generation + 1
  local turn = generation
  vim.defer_fn(function()
    if turn ~= generation or not saved or require("yggdrasil.sound").speaking() then
      return
    end
    local volumes = actions.ramp(actions.lowered(saved), saved, actions.RESTORE_STEPS)
    climb(volumes, 1, turn)
  end, actions.RESTORE_DELAY_MS)
end

---Puts the volume back at once, for nvim closing while the music is lowered.
function M.release()
  if not saved then
    return
  end
  generation = generation + 1
  if mine() then
    pcall(function()
      vim.system(actions.set_volume_command(saved)):wait(1000)
    end)
  end
  forget()
end

---Brings back the music an editor that crashed left low, unless you moved the volume since.
function M.recover()
  local kept = record()
  if not kept or not enabled() or actions.live(kept, alive) then
    return
  end
  ask_volume(function(volume)
    if not vim.deep_equal(record(), kept) then
      -- another editor took it from here meanwhile
      return
    end
    if actions.abandoned(kept, volume, alive) then
      set_volume(kept.original)
    end
    os.remove(FILE)
  end)
end

function M.setup()
  local group = vim.api.nvim_create_augroup("yggdrasil_music_duck", { clear = true })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YggdrasilVoiceStarted",
    callback = M.duck,
  })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YggdrasilVoiceEnded",
    callback = M.restore,
  })
  vim.api.nvim_create_autocmd("VimLeavePre", { group = group, callback = M.release })
  M.recover()
end

return M
