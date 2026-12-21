--- A small terminal sprite for studying independent eyelid and breathing timing.
local M = {}
local api = vim.api
local ns = api.nvim_create_namespace("YggOwl")
local colors = {
  k = "#251e3c",
  p = "#514377",
  v = "#9474bd",
  l = "#c7ace9",
  w = "#fff1d2",
  a = "#ffbb54",
  r = "#db6b53",
  t = "#54dfcd",
}
local half = {
  "..............",
  "....l.........",
  "....vl.....tt.",
  "....pvl...t..t",
  "....pvvlllpttp",
  "....kpvvvvpppp",
  "....kvllvvvvvp",
  "...kvlwwllvvvp",
  "...klwwwwwwlvp",
  "...klwwEEEwwlv",
  "...klwwEEEwwlv",
  "...klwwEEEwwla",
  "...kvlwwwwwlar",
  "....kvlwwwlvpk",
  ".....kpvvvppkk",
  "....kppkkkpppt",
  "...kvppvlppptw",
  "...klpkvwlpppt",
  "...kvpkvlwwwll",
  "...kppkpvlwwww",
  "...kpk.kpvllww",
  "...kk...kppvvv",
  ".........kkppp",
  ".........aaakk",
  ".........rrr..",
  "..............",
}
local eyes = { { "wkk", "kkk", "kaa" }, { "lll", "kkk", "kaa" }, { "lll", "lll", "kkk" } }

--- Returns the blink phase and the two stages of a breath.
---@param ms number
---@return integer, integer
function M.pose(ms)
  local phase = ms % 3600
  local breath = phase >= 500 and phase < 2600 and 1 or 0
  if phase >= 1000 and phase < 1900 then
    breath = 2
  end
  for _, start in ipairs({ 850, 3950, 4300 }) do
    local age = ms - start
    if age >= 0 and age < 200 then
      return age >= 50 and age < 150 and 3 or 2, breath
    end
  end
  return 1, breath
end

--- Builds a symmetric frame with planted feet and a rising collar.
---@param eye integer
---@param breath integer
---@return string[]
function M.rows(eye, breath)
  local rows = {}
  for i = 1, #half do
    local source = breath > 0 and i <= 18 and i + 1 or i
    local row = half[source]
    if source >= 10 and source <= 12 then
      row = row:gsub("EEE", eyes[eye][source - 9])
    end
    if breath == 2 and i >= 16 and i <= 21 then
      row = row:sub(2, 6) .. "p" .. row:sub(7)
    end
    rows[i] = row .. row:reverse()
  end
  return rows
end

local function cell(top, bottom)
  if top == "." and bottom == "." then
    return { " " }
  end
  local glyph = "▀"
  if top == "." then
    glyph, top, bottom = "▄", bottom, top
  end
  local name = "YggOwl" .. top .. (bottom == "." and "Clear" or bottom)
  if vim.fn.hlexists(name) == 0 then
    api.nvim_set_hl(0, name, { fg = colors[top], bg = colors[bottom] })
  end
  return { glyph, name }
end

--- Draws only changed poses and finishes after two breaths.
---@param buf integer
---@return fun(ms:number):boolean
function M.renderer(buf)
  local previous
  return function(ms)
    local eye, breath = M.pose(ms)
    local key = eye * 10 + breath
    if previous ~= key then
      previous = key
      local rows = M.rows(eye, breath)
      for i = 1, #rows, 2 do
        local chunks = {}
        for x = 1, #rows[i] do
          chunks[x] = cell(rows[i]:sub(x, x), rows[i + 1]:sub(x, x))
        end
        api.nvim_buf_set_extmark(buf, ns, (i - 1) / 2, 2, {
          id = (i + 1) / 2,
          virt_text = chunks,
          virt_text_pos = "overlay",
        })
      end
    end
    return ms < 7200
  end
end

return M
