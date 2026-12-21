--- Resolves a single expression within one wardrobe, including missing frames.
local M = {}
local profiles = require("yggdrasil.voice.motion.profiles")

local function dimensions(path)
  local file = io.open(path, "rb")
  if not file then
    return
  end
  local header = file:read(24)
  file:close()
  if header and #header == 24 and header:sub(1, 16) == "\137PNG\r\n\26\n\0\0\0\13IHDR" then
    return header:sub(17, 24)
  end
end

--- Checks only the selected expression, keeping an incomplete sheet static.
---@param file string
---@return table
function M.inspect(file)
  local face = vim.fs.basename(file):match("^([%w_-]+)%.png$")
  local sheet = { file = file, face = face, frames = {}, missing = {}, count = 0 }
  if vim.fn.filereadable(file) == 0 then
    sheet.missing[1] = vim.fs.basename(file)
    return sheet
  end
  local size = face and dimensions(file)
  if face and not size then
    sheet.missing[1] = vim.fs.basename(file)
    return sheet
  end
  sheet.count = 1
  if not face or not profiles.has(face) then
    return sheet
  end
  local root = vim.fs.joinpath(vim.fs.dirname(file), "motion", face)
  local exists = vim.fn.isdirectory(root) == 1
  for _, pose in ipairs(profiles.poses) do
    if pose ~= "neutral" then
      local path = vim.fs.joinpath(root, pose .. ".png")
      if exists and dimensions(path) == size then
        sheet.frames[pose] = path
        sheet.count = sheet.count + 1
      else
        table.insert(sheet.missing, pose)
      end
    end
  end
  sheet.ready = sheet.count == #profiles.poses
  return sheet
end

--- Locates the requested face without substituting a photo or another outfit.
---@param spec table
---@param face string
---@param outfit string
---@return string
function M.path(spec, face, outfit)
  local folder = require("yggdrasil.voice.characters").directory(spec, outfit)
  return vim.fs.joinpath(
    require("yggdrasil.utils").root(),
    "images",
    "companions",
    folder,
    face .. ".png"
  )
end

return M
