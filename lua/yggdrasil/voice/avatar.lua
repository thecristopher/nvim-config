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
local cast = { Shadowheart = "shadowheart", Triss = "triss" }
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

-- Sit beside the dialogue. Preserve text width and skip the portrait in cramped layouts.
function M.anchor(place, columns, lines, cursor)
  local height = math.min(13, math.floor(lines * 0.34), math.floor((place.col - 1) / 2))
  if height < 6 then
    return
  end
  local width = height * 2
  local top = place.row + place.height + 2 - height
  if top < 1 then
    return
  end
  for _, col in ipairs({ place.col + place.width + 3, place.col - width - 1 }) do
    local under = cursor
      and cursor.row >= top
      and cursor.row < top + height
      and cursor.col >= col
      and cursor.col < col + width
    if not under and col >= 0 and col + width <= columns then
      return {
        row = top - place.row - 1,
        col = col - place.col - 1,
        width = width,
        height = height,
        zindex = 201,
      }
    end
  end
end

function M.close()
  local portrait = package.loaded["yggdrasil.hud.portrait"]
  if portrait then
    portrait.close("companion")
  end
end

function M.file(character, face)
  local hero = cast[character]
  if not hero or vim.g.yggdrasil_avatars == false or not vim.tbl_contains(M.faces, face) then
    return
  end
  return ("%s/images/companions/%s/%s.png"):format(require("yggdrasil.utils").root(), hero, face)
end

function M.show(win, place, character, face)
  local file = M.file(character, face or "neutral")
  if not file or vim.g.yggdrasil_voice == false then
    return M.close()
  end
  local anchor = M.anchor(
    place,
    vim.o.columns,
    vim.o.lines,
    { row = vim.fn.screenrow() - 1, col = vim.fn.screencol() - 1 }
  )
  if not anchor then
    return M.close()
  end
  local terminal = require("yggdrasil.terminal")
  if
    not terminal.awaiting_images()
    and not terminal.can_draw(file)
    and vim.fn.executable("chafa") == 0
  then
    return M.close()
  end
  require("yggdrasil.hud.portrait").show(win, file, anchor, "companion")
end

function M.setup()
  require("yggdrasil.voice.editor_avatar").setup()
  vim.api.nvim_create_user_command("Companion", function(cmd)
    local name = cmd.fargs[1] or require("yggdrasil.themes").current().character
    local face = cmd.fargs[2] or "neutral"
    if not cast[name] or not vim.tbl_contains(M.faces, face) or #cmd.fargs > 2 then
      return vim.notify(
        "Use :Companion Shadowheart or :Companion Triss followed by an expression",
        vim.log.levels.WARN
      )
    end
    require("yggdrasil.voice.dialogue").write(name, name .. "  ·  " .. face, face)
  end, {
    nargs = "*",
    desc = "Preview a companion expression locally",
    complete = function(_, line)
      return #vim.split(line, "%s+") <= 2 and { "Shadowheart", "Triss" } or M.faces
    end,
  })
end
return M
