# Links

`lua/yggdrasil/links/`: opens links terminals print and notifications carry (Ctrl+click on a
notification's url opens it, ahead of dive's go to definition and the tag jump). Ctrl+click opens the one under the mouse in a
toggleterm buffer (the terminal never sends Cmd to nvim) and hovering underlines it with
`YggLink`, `<leader>to` opens the last one printed in any terminal. A url keeps a closing
parenthesis only when it opened one (a wiki page, not an aside), and a long url the terminal wrapped
over several lines opens whole, from whichever line was clicked (`logical_line` joins lines that
fill the terminal's width).
