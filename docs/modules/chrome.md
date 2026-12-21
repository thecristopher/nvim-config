# Chrome

`lua/yggdrasil/chrome/`: the editor's chrome per franchise. The mode badge says the franchise's mode
names (`chrome.modes` in the lore) and fades into the next mode's color, line numbers fade with
their distance to the cursor (the statuscolumn wraps snacks' one), windows out of focus drop their
cursor line and dim every number to the faintest step (`number_group(relnum, focused)`), so the eye
finds the active window at once (trees, pickers and lists keep their cursor line, it is their
selection), the statusline's language piece is the filetype icon plus the attached servers
(`language_label`) and terminals are named by their shell (`terminal_title`), with no toggleterm
extension so the bar stays the same everywhere, every statusline piece has a minimum editor width in
`STATUSLINE_MIN` (music leaves first, the language last) so a narrow screen drops pieces instead of
lualine cutting the bar with `<`, scratch screens like the HUD show neither a file name nor a
language (`names_itself`), bufferline tabs are sized to their names (`tab_size = 12`) and a new file
opens beside the current one, the neo-tree root shows the project's name instead of its path and the
tree drops the "(1 hidden item)" row, there is no colorcolumn: `yggdrasil/chrome/ruler.lua` tints only
the part of a line past `textwidth` (or 100) with `YggOverLength`, so inline blame and long
comments are never split, and wrapped prose without a textwidth goes without (`ruler_applies`),
closed folds carry their hidden line tally as a quiet italic note (`UfoFoldedEllipsis`) instead of
catppuccin's bright pill, notifications are titled with the franchise's word for their level and the
hour (`chrome.notify`), and `<leader>uN` opens Yggdrasil's own notification history
(`yggdrasil/chrome/notify.lua` `show_history`, lines from `history_lines`) titled `chrome.history`
between the skin's ornaments with the same level words, since snacks keeps its history style
private, pickers take the layout the skin names (`picker`: `grace`, `inventory` or `vanity`) with
titles between the ornaments and the preview called `chrome.examine`, and the noice command line is
titled `chrome.cmdline` / `chrome.search` with the skin's `cmdline` glyphs, renamed in place on
every switch. Words live in the lore's `chrome`, shapes in the skin, `:checkhealth` checks both.
Statusline tiers in `STATUSLINE_MIN`, one key per piece: everything from 170 columns, from 120 the
bar keeps mode, branch, path, diagnostics, language, the character's approval and position (CI,
threads and reviews from 130, the diff from 140, the status piece from 150), below 120 only mode,
path, diagnostics and position. Each piece sits by what it talks about: CI and threads beside the
branch, diagnostics beside the file, the rest on the right. The status piece never names the region
or any themed place, the rest of the editor already does. The status piece is drawn by the module
`status_module` names for the franchise's `status` mechanic (`chrome.status()`), so a new mechanic
only adds a row to `STATUS_MODULES`. The rune tally lives in the HUD's purse, not in the bar. The
path is fitted by `fit_path` within `path_budget` and the branch cut by `short_branch`, so lualine
never cuts with `<`.

Mode labels, notifications and command line titles read `skin.chrome()`, so a character's
`skin.presentation.chrome` can override the franchise's words. Popups use the profile's title
alignment and footer caption; the notification's own title still wins. Warning and error
colors keep their severity. Mode reveals, mode color fades and save glints use the profile's
motion timings on the shared clock. Noice refreshes its cached formats when a region settles,
including after a preview, so changing characters also changes the next command popup.

Character surfaces are drawn by `chrome/surface.lua`, with geometry, strokes, colors and
condition instruments in `chrome/actions/surface.lua`. Notifications have a character masthead
and a finite ornament reveal. Shared panels enter from the side or open from the center,
retaining opaque text. Closing, resizing or disabling motion cancels their old animation.
`chrome/condition.lua` observes edits, saves and diagnostics on the active source buffer;
it has no ambient timer. The character's condition piece is connected to lualine beside
Campaign. Native hovers and diagnostics share the new float colors and border.

Pickers use each profile's layout and preview proportions. Noice receives character geometry
both at setup and in its cached views on region changes and resize. `:YggUiPreview` uses the
same renderers, with fictional state samples and a sample notification.
