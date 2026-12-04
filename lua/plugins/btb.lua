-- back-to-basics: daily drills by hand, coached by the character of the day's region (Claire,
-- Malenia and Ada by their own persona, anyone else summoned by btb). <leader>kk starts the lesson,
-- <leader>kb opens the lesson library.
-- vim.g.yggdrasil_btb_dir points at the clone when it is not in ~/Documents/GitHub/back-to-basics.

local dir = vim.g.yggdrasil_btb_dir or vim.fn.expand("~/Documents/GitHub/back-to-basics")

return {
  {
    dir = dir,
    name = "back-to-basics",
    cond = vim.fn.isdirectory(dir) == 1,
    opts = function()
      local bridge = require("yggdrasil.btb")
      return {
        root = dir,
        persona = bridge.persona,
        portrait = bridge.portrait,
        sound = bridge.on_sound,
        -- the coach's quick reactions land in the dialogue box, never in a notification
        speak = bridge.speak,
        before_hint = bridge.before_hint,
        progress = require("yggdrasil.progress").start,
        -- Yggdrasil decides what completes in an exercise: blink with function names only, Copilot muted
        completion = true,
        -- the coach takes the stage once the solve's banner is done, never on top of it
        advance_ms = require("yggdrasil.banner.actions").KINDS.felled.duration,
      }
    end,
    config = function(_, opts)
      require("back-to-basics").setup(opts)
      require("yggdrasil.btb").setup()
    end,
  },
}
