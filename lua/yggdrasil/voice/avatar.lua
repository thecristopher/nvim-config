-- Expression sheets are unpacked once. Event and direction select a local portrait.
local M = {}
local characters = require("yggdrasil.voice.characters")
local wardrobe = require("yggdrasil.voice.wardrobe")
M.faces = characters.faces
local reactions = {
  quest_delegated = "proud",
  quest_reviewed = "thinking",
  quest_resolved = "happy",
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
    require("yggdrasil.voice.motion.player").close("companion")
  end
end

--- Resolves a registered character's expression from its selected wardrobe.
---@param character string
---@param face string
---@return string?
function M.file(character, face)
  local spec = characters.get(character)
  if not spec or vim.g.yggdrasil_avatars == false or not vim.tbl_contains(spec.faces, face) then
    return
  end
  local directory = characters.directory(spec, wardrobe.current(spec))
  local root = require("yggdrasil.utils").root()
  local file = ("%s/images/companions/%s/%s.png"):format(root, directory, face)
  if vim.fn.filereadable(file) == 0 and spec.portrait then
    return root .. "/images/portraits/" .. spec.portrait
  end
  return file
end

function M.available(character, face)
  local file = M.file(character, face or "neutral")
  if not file or vim.fn.filereadable(file) == 0 then
    return
  end
  local terminal = require("yggdrasil.terminal")
  if terminal.awaiting_images() or terminal.can_draw(file) or vim.fn.executable("chafa") == 1 then
    return file
  end
end

function M.show(win, place, file, hero)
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
  require("yggdrasil.voice.motion.player").show(win, file, anchor, "companion", { hero = hero })
end

function M.setup()
  require("yggdrasil.voice.editor_avatar").setup()
  vim.api.nvim_create_user_command("AelithOutfit", function(cmd)
    wardrobe.equip("Aelith", cmd.args)
  end, {
    nargs = "?",
    desc = "Show or equip Aelith's outfit",
    complete = function()
      return { "classic", "armor" }
    end,
  })
  vim.api.nvim_create_user_command("Companion", function(cmd)
    local name, face = require("yggdrasil.voice.characters").parse(
      cmd.args,
      require("yggdrasil.themes").current().character
    )
    local spec = name and characters.get(name)
    if not spec or not vim.tbl_contains(spec.faces, face) then
      return vim.notify(
        "Use :Companion <" .. table.concat(characters.names(), "|") .. "> <expression>",
        vim.log.levels.WARN,
        { title = "Voice" }
      )
    end
    require("yggdrasil.voice.dialogue").write(name, name .. "  ·  " .. face, face)
  end, {
    nargs = "*",
    desc = "Preview a companion expression locally",
    complete = function(_, line)
      return characters.complete(line:gsub("^%s*Companion%s*", ""))
    end,
  })
  require("yggdrasil.voice.animation").setup()
end
return M
