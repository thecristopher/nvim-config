-- All widths are terminal cells. Keep combining marks attached to their base character.
local M = {}

---@param text string
---@param max integer
---@return string
function M.fit(text, max)
  if max <= 0 then
    return ""
  end
  if vim.fn.strdisplaywidth(text) <= max then
    return text
  end
  local room = max - vim.fn.strdisplaywidth("…")
  if room < 0 then
    return ""
  end
  local lo, hi = 0, vim.fn.strchars(text, true)
  while lo < hi do
    local mid = math.ceil((lo + hi) / 2)
    if vim.fn.strdisplaywidth(vim.fn.strcharpart(text, 0, mid, true)) <= room then
      lo = mid
    else
      hi = mid - 1
    end
  end
  return vim.fn.strcharpart(text, 0, lo, true) .. "…"
end

return M
