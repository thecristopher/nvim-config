-- nvim-ufo: closed folds keep their syntax colors and tell you how many lines they hide

return {
  {
    "kevinhwang91/nvim-ufo",
    event = { "BufReadPost", "BufNewFile" },
    dependencies = { "kevinhwang91/promise-async" },
    keys = {
      {
        "zR",
        function()
          require("ufo").openAllFolds()
        end,
        desc = "Open all folds",
      },
      {
        "zM",
        function()
          require("ufo").closeAllFolds()
        end,
        desc = "Close all folds",
      },
      {
        "zK",
        function()
          require("ufo").peekFoldedLinesUnderCursor()
        end,
        desc = "Peek fold",
      },
    },
    opts = {
      provider_selector = function()
        return { "treesitter", "indent" }
      end,
      fold_virt_text_handler = function(virt_text, lnum, end_lnum, width, truncate)
        local seals = require("yggdrasil.skin").current().combat.seal
        return require("yggdrasil.folds.actions").fold_chunks(
          virt_text,
          end_lnum - lnum,
          width,
          truncate,
          require("yggdrasil.combat.actions").seal_for(seals, lnum)
        )
      end,
      preview = { win_config = { border = require("yggdrasil.skin").border(), winblend = 0 } },
    },
  },
}
