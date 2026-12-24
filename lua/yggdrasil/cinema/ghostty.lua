-- Local Ghostty only. Each PNG crosses the terminal once, then we place regions by ID.
local M = {}
local serial = 0
local pending

-- The TUI is another process on the same terminal. Writing beside it cuts escapes in half and
-- moves the cursor under a placement, so everything goes through its own queue.
local function send(view, commands)
  local bytes = table.concat(commands)
  if view.write then
    return view.write(bytes)
  end
  vim.api.nvim_ui_send(bytes)
end

local function geometry()
  local ffi = require("ffi")
  ffi.cdef("int ioctl(int, unsigned long, ...);")
  local size = ffi.new("unsigned short[4]")
  local request = ffi.os == "OSX" and 0x40087468 or 0x5413
  if ffi.C.ioctl(1, request, size) ~= 0 or size[0] == 0 or size[1] == 0 then
    return
  end
  return math.floor(size[2] / size[1]), math.floor(size[3] / size[0])
end

local function surface(compact)
  local ui = vim.api.nvim_list_uis()[1]
  if
    vim.env.TERM_PROGRAM ~= "ghostty"
    or vim.env.TMUX
    or vim.env.SSH_CONNECTION
    or not ui
    or not ui.stdout_tty
    or not vim.api.nvim_ui_send
    or vim.g.yggdrasil_boss_png == false
  then
    return
  end
  local ok, cw, ch = pcall(geometry)
  if not ok or not cw or cw < 1 or ch < 1 then
    return
  end
  local w, h = cw * vim.o.columns, ch * vim.o.lines
  if w < (compact and 1100 or 1430) or h < (compact and 1120 or 1500) then
    return
  end
  return { cw = cw, ch = ch, w = w, h = h, ids = {}, commands = {} }
end

-- Retry once if the palette query following this particular batch never came back.
local function preload(view, commands)
  local ready = { done = false }
  view.ready = ready
  local slot = 16 + serial % 200
  local response = "]4;" .. slot .. ";"
  local listener = vim.api.nvim_create_autocmd("TermResponse", {
    callback = function(event)
      local sequence = event.data and event.data.sequence
      if sequence and sequence:find(response, 1, true) then
        ready.done = true
        return true
      end
    end,
  })
  table.insert(commands, "\27]4;" .. slot .. ";?\7")
  send(view, commands)
  vim.defer_fn(function()
    if not ready.done and not ready.cancelled then
      send(view, commands)
    end
  end, 1200)
  vim.defer_fn(function()
    if not ready.done then
      ready.failed, ready.done = true, true
      pcall(vim.api.nvim_del_autocmd, listener)
    end
  end, 4000)
end

--- Reserve private IDs for this scene. Other portraits stay intact.
---@param directory string
---@param effect? string
---@param spells? boolean
---@return table?
function M.open(directory, effect, spells)
  local view = surface(effect)
  if not view then
    return
  end
  if pending and pending.path == directory then
    view.ids, view.ready = pending.ids, pending.ready
    pending = nil
    return view
  end
  local commands = {}
  serial = (serial + 1) % 1000
  local assets = { "moon", "star", "hit", "pose0", "pose1", "pose2", "eclipse" }
  if not effect then
    vim.list_extend(assets, { "amber", "pose3", "pose4", "pose5", "eyes" })
  end
  if spells then
    table.insert(assets, "spells")
  end
  for index, name in ipairs(assets) do
    local folder = name == "hit" and "images/bosses/rennala" or directory
    if name == "spells" then
      folder = "images/bosses"
    end
    local path = vim.api.nvim_get_runtime_file(folder .. "/" .. name .. ".png", false)[1]
    if not path or vim.fn.filereadable(path) ~= 1 then
      return
    end
    local id = 711000 + serial * 16 + index
    view.ids[name] = id
    commands[index] = ("\27_Ga=t,t=f,f=100,i=%d,q=2;%s\27\\"):format(id, vim.base64.encode(path))
  end
  preload(view, commands)
  return view
end

--- Upload a short section of the blade at the grid's actual pixel slope.
function M.edge(view, slope)
  local pixels = {}
  for y = 0, 31 do
    for x = 0, 23 do
      local d = math.abs(y - 15.5 - (x - 11.5) * slope)
      local a = math.max(0, math.min(1, (9 - d) / 5))
      pixels[#pixels + 1] = string.char(255, 104 + 151 * a, 24 + 217 * a, 255 * a)
    end
  end
  view.ids.edge = view.ids.moon + 11
  local command = "\27_Ga=t,f=32,i=%d,s=24,v=32,q=2;%s\27\\"
  send(view, { command:format(view.ids.edge, vim.base64.encode(table.concat(pixels))) })
end

--- Load both faces together or leave the fight unobstructed.
function M.clash(view, path, directory)
  local command = "\27_Ga=t,t=f,f=100,i=%d,q=2;%s\27\\"
  local small = view.w < 1600
  local suffix = small and "-small.png" or ".png"
  local hero = vim.api.nvim_get_runtime_file(path .. suffix, false)[1]
  local foe = vim.api.nvim_get_runtime_file(directory .. "/clash" .. suffix, false)[1]
  if hero and foe then
    view.panel = small and 640 or 1024
    view.ids.hero, view.ids.foe = view.ids.moon + 14, view.ids.moon + 15
    send(view, {
      command:format(view.ids.hero, vim.base64.encode(hero)),
      command:format(view.ids.foe, vim.base64.encode(foe)),
    })
  end
end

--- Send the masked pixels as a single texture. The file lives until the placements are released.
function M.fragments(view, bytes, width, height)
  local path = vim.fn.tempname()
  local fd = vim.uv.fs_open(path, "wx", 384)
  if not fd then
    return false
  end
  local written = vim.uv.fs_write(fd, bytes, 0)
  vim.uv.fs_close(fd)
  if written ~= #bytes then
    vim.uv.fs_unlink(path)
    return false
  end
  view.file = path
  view.ids.glass = view.ids.moon + 12
  local command = "\27_Ga=t,t=f,f=32,i=%d,s=%d,v=%d,q=2;%s\27\\"
  send(view, { command:format(view.ids.glass, width, height, vim.base64.encode(path)) })
  return true
end

--- Position one native resolution rectangle with a subcell offset.
function M.place(view, name, z, x, y, rect)
  local cw, ch = view.cw, view.ch
  x, y = math.floor(x), math.floor(y)
  if x < 0 or y < 0 or x >= view.w or y >= view.h then
    return
  end
  local crop = rect and (",x=%d,y=%d,w=%d,h=%d"):format(unpack(rect)) or ""
  local command = "\27[%d;%dH\27_Ga=p,i=%d,p=%d,C=1,q=2,z=%d,X=%d,Y=%d%s;\27\\"
  local n = #view.commands + 1
  local row, col = math.floor(y / ch) + 1, math.floor(x / cw) + 1
  view.commands[n] = command:format(row, col, view.ids[name], n, z, x % cw, y % ch, crop)
end

-- During recoil a native pose may start above or to the left of the grid.
function M.crop(view, name, z, x, y, rect)
  local dx, dy = math.max(0, -math.floor(x)), math.max(0, -math.floor(y))
  local w, h = math.min(rect[3], view.w - x) - dx, math.min(rect[4], view.h - y) - dy
  if w > 0 and h > 0 then
    M.place(view, name, z, x + dx, y + dy, { rect[1] + dx, rect[2] + dy, w, h })
  end
end

local function clear(view, release)
  local commands = { "\27[?2026h\27" .. "7" }
  for _, id in pairs(view.ids) do
    table.insert(commands, ("\27_Ga=d,d=%s,i=%d,q=2;\27\\"):format(release and "I" or "i", id))
  end
  return commands
end

--- Replace placements in one write and restore the TUI cursor.
function M.commit(view, release)
  if view.closed then
    return
  end
  local commands = clear(view, release)
  if not release then
    vim.list_extend(commands, view.commands)
  end
  table.insert(commands, "\27" .. "8\27[?2026l")
  send(view, commands)
  view.commands = {}
  view.closed = release
  if release and view.ready then
    view.ready.cancelled = true
  end
  if release and view.file then
    local path = view.file
    vim.defer_fn(function()
      vim.uv.fs_unlink(path)
    end, 5000)
  end
end

--- Decode ahead of the fight while the draft is on screen.
---@param directory string
---@param effect? string
---@param spells? boolean
function M.warm(directory, effect, spells)
  if pending then
    return
  end
  local view = M.open(directory, effect, spells)
  if not view then
    return
  end
  view.path = directory
  pending = view
  vim.defer_fn(function()
    if pending == view then
      pending = nil
      M.commit(view, true)
    end
  end, 120000)
end

return M
