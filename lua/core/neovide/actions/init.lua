-- Pure pieces of the Neovide dressing: the vim.g settings a franchise's skin asks Neovide for.
local M = {}

-- what every franchise shares: floats blur what is under them and cast a shadow, scrolling glides
M.SHARED = {
  neovide_floating_blur_amount_x = 3.0,
  neovide_floating_blur_amount_y = 3.0,
  neovide_floating_shadow = true,
  neovide_floating_z_height = 10,
  neovide_light_angle_degrees = 45,
  neovide_light_radius = 5,
  neovide_scroll_animation_length = 0.3,
  neovide_cursor_animation_length = 0.12,
  neovide_cursor_trail_size = 0.8,
  neovide_cursor_antialiasing = true,
  neovide_cursor_animate_in_insert_mode = true,
  neovide_cursor_vfx_particle_density = 12.0,
  neovide_padding_top = 8,
  neovide_padding_left = 8,
  neovide_padding_right = 8,
  neovide_padding_bottom = 8,
}

-- what a stilled motion turns off, so <leader>um stills Neovide too
M.STILL = {
  neovide_scroll_animation_length = 0,
  neovide_cursor_animation_length = 0,
  neovide_cursor_trail_size = 0,
  neovide_cursor_vfx_mode = "",
  neovide_position_animation_length = 0,
}

--- The guifont a skin's fonts ask for, the size taken from its Ghostty settings.
---@param terminal table the skin's terminal table
---@return string|nil like "MonaspiceXe Nerd Font Mono:h16"
function M.guifont(terminal)
  local ghostty = terminal.ghostty or {}
  local family = ghostty["font-family"]
  if not family then
    return nil
  end
  return ("%s:h%d"):format(family:gsub(" ", "_"), ghostty["font-size"] or 14)
end

--- Every vim.g setting Neovide should wear for a skin.
---@param terminal table the skin's terminal table, with its neovide table
---@param still boolean whether motion is stilled
---@return table<string, any>
function M.settings(terminal, still)
  local settings = vim.deepcopy(M.SHARED)
  local own = terminal.neovide or {}
  settings.neovide_cursor_vfx_mode = own.vfx or ""
  settings.neovide_cursor_vfx_particle_lifetime = own.particle_lifetime or 1.2
  settings.neovide_cursor_vfx_particle_speed = own.particle_speed or 10.0
  settings.neovide_opacity = own.opacity or 1.0
  settings.neovide_window_blurred = (own.opacity or 1) < 1
  if still then
    settings = vim.tbl_extend("force", settings, M.STILL)
  end
  return settings
end

return M
