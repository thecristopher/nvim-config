# Links

`lua/yggdrasil/links/`: opens links terminals print and notifications carry (Ctrl+click on a
notification's url opens it, ahead of dive's go to definition and the tag jump). Ctrl+click opens the one under the mouse in a
toggleterm buffer (the terminal never sends Cmd to nvim) and hovering underlines it with
`YggLink`, `<leader>to` opens the last one printed in any terminal. A url keeps a closing
parenthesis only when it opened one (a wiki page, not an aside), and a long url the terminal wrapped
over several lines opens whole, from whichever line was clicked (`logical_line` joins lines that
fill the terminal's width).

Every url on screen, in any buffer, wears `YggLink` (the theme's link color, underlined in it) from
`yggdrasil/links/decor.lua`: a decoration provider paints ephemeral extmarks only on the lines being
drawn, with `spell = false`, so a url in markdown, a commit or the PR draft never gets the red
misspelled undercurl. Treesitter's own link groups (`@markup.link.url`, `@string.special.url`) wear
the same look in the colorscheme. Ctrl+click opens a url in any buffer (`url_link_at`), while file
references stay to terminals and notifications, where a word with a dot is not code. The hover
brightens to `YggLinkHover` in terminals and notifications.
