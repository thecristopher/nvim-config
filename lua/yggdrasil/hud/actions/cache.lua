-- Chafa frames can be large when the HUD fills a wide terminal. Bound bytes as well as
-- entry count. Touches are constant time, only a cache miss can trigger an eviction scan.
local M = {}

function M.new(max_entries, max_bytes)
  local entries, count, bytes, clock = {}, 0, 0, 0
  local hits, misses, evictions = 0, 0, 0
  local cache = {}
  function cache.stats()
    return { count = count, bytes = bytes, hits = hits, misses = misses, evictions = evictions }
  end
  function cache.has(key)
    return entries[key] ~= nil
  end
  function cache.get(key)
    local item = entries[key]
    if not item then
      misses = misses + 1
      return nil
    end
    clock = clock + 1
    hits = hits + 1
    item.used = clock
    return item.text
  end
  function cache.set(key, text)
    if #text > max_bytes then
      return
    end
    local old = entries[key]
    count = count + (old and 0 or 1)
    bytes = bytes + #text - (old and #old.text or 0)
    clock = clock + 1
    entries[key] = { text = text, used = clock }
    while bytes > max_bytes or count > max_entries do
      local oldest, age = key, clock
      for name, item in pairs(entries) do
        if item.used < age then
          oldest, age = name, item.used
        end
      end
      bytes = bytes - #entries[oldest].text
      entries[oldest] = nil
      evictions = evictions + 1
      count = count - 1
    end
  end
  return cache
end

return M
