-- Expression sheets are unpacked once. Event and direction select a local static portrait.
local M = {}
M.faces = {
  "neutral",
  "happy",
  "smug",
  "angry",
  "thinking",
  "worried",
  "flustered",
  "sleepy",
  "proud",
  "affectionate",
  "laughing",
  "surprised",
}
local cast = { Magik = "magik", Shadowheart = "shadowheart", Triss = "triss" }
local reactions = {
  editor_done = "proud",
  editor_todo = "thinking",
  editor_plugin = "surprised",
  song_noticed = "happy",
  trial_started = "thinking",
  trial_passed = "happy",
  ci_passed = "proud",
  committed = "smug",
  pushed = "happy",
  pr_opened = "proud",
  trial_failed = "worried",
  ci_failed = "angry",
  boss_appeared = "surprised",
  boss_felled = "proud",
  solved = "happy",
  solved_twice = "smug",
  solved_thrice = "laughing",
  solve_failed = "worried",
  conflicts_found = "worried",
  conflicts_cleared = "happy",
  feat_unlocked = "proud",
  revived = "worried",
  spirit_review = "thinking",
  ticket_analyzed = "thinking",
  ticket_implemented = "proud",
  pr_reviewed = "thinking",
  pr_drafting = "thinking",
  committing = "thinking",
  claude_asked = "thinking",
  resting = "sleepy",
  woke = "sleepy",
  devoted = "affectionate",
  doubting = "worried",
  turned = "happy",
  morning = "happy",
}
local directions = {
  { "laugh", "laughing" },
  { "chuckl", "laughing" },
  { "blush", "flustered" },
  { "fluster", "flustered" },
  { "shy", "flustered" },
  { "sleep", "sleepy" },
  { "yawn", "sleepy" },
  { "surpris", "surprised" },
  { "startled", "surprised" },
  { "affection", "affectionate" },
  { "tender", "affectionate" },
  { "furious", "angry" },
  { "angry", "angry" },
  { "worri", "worried" },
  { "concern", "worried" },
  { "thought", "thinking" },
  { "proud", "proud" },
  { "smug", "smug" },
  { "smirk", "smug" },
  { "teas", "smug" },
  { "happy", "happy" },
  { "delight", "happy" },
}

function M.expression(moment, take)
  local hint = (take or ""):match("^%s*%[([^%]]+)%]")
  if hint then
    for _, pair in ipairs(directions) do
      if hint:lower():find(pair[1], 1, true) then
        return pair[2]
      end
    end
  end
  return reactions[moment] or "neutral"
end

-- The layout is shared with the plain dialogue so its frame follows the same geometry.
M.layout = require("yggdrasil.voice.actions").avatar_place

function M.close()
  local portrait = package.loaded["yggdrasil.hud.portrait"]
  if portrait then
    portrait.close("companion")
  end
end

local outfit_path = vim.fn.stdpath("state") .. "/yggdrasil_triss_outfit.json"

local function outfit()
  local saved = require("yggdrasil.utils").read_json_state(outfit_path)
  return saved and saved.name == "armor" and "armor" or "classic"
end

local function dress(cmd)
  local name = cmd.args
  local approval = require("yggdrasil.approval")
  local unlocked = approval.triss_armor()
  if name == "" then
    return vim.notify(
      "Triss · " .. outfit() .. (unlocked and " · armor unlocked" or " · armor at 90 affinity")
    )
  end
  if name ~= "classic" and name ~= "armor" then
    return vim.notify("Use :TrissOutfit classic or :TrissOutfit armor", vim.log.levels.WARN)
  end
  if name == "armor" and not unlocked then
    return vim.notify("Triss unlocks armor at 90 lifetime affinity")
  end
  require("yggdrasil.state").update(outfit_path, function()
    return { name = name }
  end, function(ok)
    if not ok then
      return vim.notify("Could not save outfit", vim.log.levels.WARN)
    end
    local hud = package.loaded["yggdrasil.hud"]
    if hud then
      hud.refresh(true)
    end
    require("yggdrasil.voice.dialogue").write("Triss", "Triss · " .. name, "proud")
  end)
end

function M.file(character, face)
  local hero = cast[character]
  if not hero or vim.g.yggdrasil_avatars == false or not vim.tbl_contains(M.faces, face) then
    return
  end
  if
    character == "Triss"
    and outfit() == "armor"
    and require("yggdrasil.approval").triss_armor()
  then
    hero = "triss/armor"
  end
  return ("%s/images/companions/%s/%s.png"):format(require("yggdrasil.utils").root(), hero, face)
end

function M.available(character, face)
  local file = M.file(character, face or "neutral")
  if not file or vim.g.yggdrasil_voice == false or vim.fn.filereadable(file) == 0 then
    return
  end
  local terminal = require("yggdrasil.terminal")
  if terminal.awaiting_images() or terminal.can_draw(file) or vim.fn.executable("chafa") == 1 then
    return file
  end
end

function M.show(win, place, file)
  if not file or not place.anchor then
    return M.close()
  end
  -- A newly opened float may not have resolved its border until the next redraw.
  -- Use the same editor coordinates for both windows, including that border.
  local anchor = vim.tbl_extend("force", place.anchor, {
    row = place.row + 1 + place.anchor.row,
    col = place.col + 1 + place.anchor.col,
    relative = "editor",
  })
  require("yggdrasil.hud.portrait").show(win, file, anchor, "companion")
end

function M.setup()
  require("yggdrasil.voice.editor_avatar").setup()
  vim.api.nvim_create_user_command("TrissOutfit", dress, {
    nargs = "?",
    desc = "Show or equip Triss's outfit",
    complete = function()
      return { "classic", "armor" }
    end,
  })
  vim.api.nvim_create_user_command("Companion", function(cmd)
    local name = cmd.fargs[1] or require("yggdrasil.themes").current().character
    local face = cmd.fargs[2] or "neutral"
    if not cast[name] or not vim.tbl_contains(M.faces, face) or #cmd.fargs > 2 then
      return vim.notify(
        "Use :Companion <Magik|Shadowheart|Triss> <expression>",
        vim.log.levels.WARN
      )
    end
    require("yggdrasil.voice.dialogue").write(name, name .. "  ·  " .. face, face)
  end, {
    nargs = "*",
    desc = "Preview a companion expression locally",
    complete = function(_, line)
      return #vim.split(line, "%s+") <= 2 and vim.fn.sort(vim.tbl_keys(cast)) or M.faces
    end,
  })
end
return M
