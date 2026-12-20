-- Commit helper: Claude drafted commit messages from inside nvim.
-- <leader>pc: preview staged or related changes, pick a vibe, get a message, edit, commit with Ctrl-S.

return {
  {
    dir = vim.fn.stdpath("config"),
    name = "commit-helper",
    lazy = true,
    keys = {
      {
        "<leader>pc",
        function()
          require("yggdrasil.commit").open()
        end,
        desc = "Commit: draft with Claude",
      },
    },
  },
}
