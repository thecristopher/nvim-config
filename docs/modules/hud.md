# HUD

## Atlas

Open the dashboard with `<leader>jh` or `:Hud`. Elizabeth defaults to Atlas.
Elden Ring defaults to the Roundtable and Resident Evil to the attaché case.
Use `:YggHUD classic` or `:YggHUD atlas` to change the active franchise for
this session. Setting `vim.g.yggdrasil_hud_classic` explicitly at startup
chooses a global default. Leave it unset for each franchise’s own design.

Atlas keeps three tabs in the same order across worlds. The first offers a next step, the second tracks tickets and the third shows [Campaign progress](campaign.md), companion moments and trophies.

### Landing screen

Launching without files or opening `:YggHUD global` brings up recent projects. One asynchronous SQLite request per project list reads active tickets and the latest delivery from up to 12 known roots. The editor maps the hashes back to local paths. No extra remote requests are made. Digits 1–9 keep their project bindings. Select a ticket to open its checkout through the normal session restore flow. Travel never checks out a branch. Use `<leader>pn` to inspect the current step or resolve a branch mismatch.

Inside a repository, `:Hud` returns to the local view. After finishing a quest in Atlas, the next `<leader>pn` returns to the landing screen once if no quest is active. A new quest takes priority.

### Universe configuration

Elizabeth declares shared labels, symbols, victory wording and project travel effects in `lua/yggdrasil/franchise/lore/elizabeth/universes.lua`. In `regions.lua`, set `universe` to a key from this table and optionally set `atlas` to override individual fields. For example, Westview and Limbo share Marvel defaults and supply their own home names. Other franchises retain their own layouts. Missing fields fall back to the generic Atlas labels and franchise travel.

Project travel uses eclipse, portal, grace or door effects at a nominal 500 ms when configured. Motion settings and the fog toggle still apply. The global greeting can refer to a confirmed delivery in the last week with a different companion. A recovery line requires multiple recorded failures followed by a passing Trial. The greeting stays local and uses the ticket key, previous companion and failure count. It never reads notes, PR contents or terminal text.

Atlas uses one expression portrait for Shadowheart, Triss or Magik, the region name,
four diamonds for the bond stage and the latest line. Tab changes and new
dialogue select a still. Each character keeps her last reaction in the session
for up to five minutes. Longer lines leave the avatar in place. The compact
layout below 76 columns or 22 rows also skips photos. Use the classic dressing
room for photo selection and rotation. With no available avatar, Atlas shows
a landscape where space allows.

The logo lights from the center outward over 320 ms at normal pace.
The active tab settles over 150 ms and the selection over 100 ms. Text appears
immediately. The entrance changes five highlight groups without redrawing the
buffer. The classic weather and marquee loops stay off in Atlas. Use
`<leader>um` to toggle motion.

Tab and Shift-Tab move between categories. Use hjkl or the arrow keys for
items and projects. Moving down past the last item reaches changed files.
Enter uses an item, K inspects and C combines. Resident Evil keeps its command menu.

In a normal editing window of at least 96 columns by 24 rows, saving a file or
yanking at least five lines can briefly show a local portrait. It only appears
in a clear right corner. Diagnostics influence the expression on save.
It stays visible for five seconds while the cursor moves, closing early when
you start typing, scroll or leave the window, with a 45-second cooldown.
Notification and diagnostic floats changing size do not dismiss it.
Set `vim.g.yggdrasil_glances = false` to disable just these appearances.
`:Yggdrasil avatars` toggles them together with HUD and dialogue expressions.
These portraits use the existing PNG files and make no audio requests.

## Implementation and classic layouts

`lua/yggdrasil/hud/`: the start screen, an inventory HUD drawn in its own buffer (`yggdrasil_hud`),
opened on an empty start, with `:Hud` or `<leader>jh`. `init.lua` holds the state, the keys and the
lifecycle, and hands the rest to its siblings: `world.lua` (the style, view, palette and HUD words),
`model.lua` (everything a view draws, `build`), `life.lua` (the highlights, transitions and ambient
loop), `floats.lua` (details, the file reader, the toast) and `window.lua` (the window it wears).
The pure logic is split the same way: `actions/text.lua` (fitting text, chunks), `actions/looks.lua`
(highlight looks, the cascade) and `actions/case.lua` (the attaché case), all reachable through
`yggdrasil.hud.actions`. `skin.dashboard` picks the classic view in
`yggdrasil/hud/views/`: `roundtable` (Elden Ring: the open tab on a pill, the Inventory as filled
cards with ghost cards in the free slots, the Sites of Grace beside it, the description on a panel
under them), `inventory` (Resident Evil: STATUS and DATA as filled panels in thin round frames,
plate tabs with round ends ITEM KEYS BOX FILE MAP EXIT, the COMMAND menu EQUIP CHECK COMBN, the
item banner between fading rules) and
`wardrobe` (Elizabeth: her whole figure in a vanity mirror ringed with hearts on the left, over a
dressing table with the role's name and her signature under it in `YggSignature`, standing every row the mirror leaves up to `PORTRAIT.max` (60), and beside her a
marquee sign framed by bulbs, the tabs hanging as tags from a clothes rail and two framed columns, the rack with a
close up of the selected piece and the stages with the call sheet of the quest, capped at
`SIDE_MAX`. The mirror stays on the left while its portrait stands at least `LEFT_SHARE` of the
tallest any shape allows, otherwise it stands above the body). A region with other photos lists them in `looks` (a portrait and a figure each), and `look_of` in `yggdrasil/hud/actions` wears one a day in turn with the region's own, unless one was picked: `:Portrait` / `<leader>ji` (`yggdrasil/hud/photos.lua`) previews every photo of the region and keeps the one chosen, per franchise and region in `yggdrasil_portraits.json` in state, until another one is picked or `Daily` lets it turn again (`:Portrait 2`, `:Portrait daily`). Hub keys may carry an `available` check (`offered` in the HUD's actions): `i` opens the photo picker only while the region `has_other_looks`, and `D` the `:Daylight` picker only while the light turns. Every key stays mapped in the HUD buffer (`keys.every()`), so one that becomes available while it is open still answers. The hub chases light around every
heart (`HEART` in the view, `heart_lit` in the hub's actions), and a lore's `hud_tabs` renames the
roundtable and wardrobe tabs (Elizabeth's Vanity, Props, Roles). Views are pure (model in, lines and
marks out) and size themselves from the window in their `plan`: the portrait gets the room first and
should always show: every shape is tried (beside a body of two columns or more, beside a single
column, above the body with the name under it) and `biggest_portrait` in `yggdrasil/hud/actions` keeps
the one where it stands tallest, the quest or changed file rows give way before it does, then the
grid, and in roundtable the quest's changes also give their rows up before the inventory drops under
`GRID_ROWS.comfort` (two rows). In inventory both columns share their edges: the plates start on
STATUS's top edge and DATA ends on its bottom edge, the room left over goes between the grid and
DATA. The whole stage is centered, chunks carry a `spot` so the cursor and the portrait land exactly
where the layout put them. The quest's last file is the newest recent file inside the project
(`last_in`), not the newest anywhere. `yggdrasil/hud/actions/surface.lua` is the modern surface the views stand on: rules fading into the
background a shade at a time (`fade_rule`, `YggHudFade1` to `YggHudFade6`), pills with round
ends (`pill`), the half cell edges of a filled card (`edge`), section labels led by an accent bar
(`label`) and rows painted onto a surface (`fill`), its looks built from `overlay0` since some
regions keep `surface0` as dark as the base, and worn in the base's hue and saturation
(`in_tone_of` in yggdrasil/themes/actions), so a card reads as a lighter patch of a lifted morning
page instead of a gray one. A chunk's background goes on at `BG_PRIORITY`, and the
hub keeps its weather out of every row holding one, the same way it stays out of framed rows.
`yggdrasil/hud/actions/ambient.lua` is each world's own life over that surface, drawn by changing a few
highlight groups per frame (never the buffer) in a `yggdrasil/motion` loop that waits for the entrance
to settle (`SETTLE_MS`) and only sets a group again when its look changed: the light of grace
flowing out from the Roundtable's title along every fading rule (`grace_boost`, `grace_looks`),
the Resident Evil CRT (a refresh bar rolling down the screen, `roll_row`, scanlines under every
other row, `scanline`, only on a solid body since on a see through one they would be opaque
stripes, and the banner's name under a lamp that fails now and then, `lamp_dark`, `YggHudLamp`)
and the marquee's bulbs chasing round the dressing room's sign in three phases (`bulb_group`,
`bulb_phase`, `bulb_looks`).
`yggdrasil/hud/views/parts.lua` holds the pieces the views share
(the champion's plaque, the quest block with branch and changes, the changed files).
`yggdrasil/hud/items.lua` fills the tabs from real data, and anything that needs a process (branches with
their ahead counts in one `for-each-ref`, stashes, the map survey) goes through
`yggdrasil/hud/background.lua`, a cache fetched again in the background every 10 s that rebuilds the tabs
when something new lands, so building them never waits on git. Snacks' image detection runs in the
background too, and nothing may touch snacks' image code until the terminal answers: snacks would
settle its environment without the answer (Ghostty is only known from it) and keep it all session.
Meanwhile `supports_images` in `yggdrasil/terminal` says no, `awaiting_images` says whether pixels are
coming, and portraits asked for in that moment wait and draw on `User YggdrasilImagesKnown` (hub
keys in `yggdrasil/hud/keys.lua`, recent files, branches and stashes, ground messages, regions, projects
with changed file counts, map rooms), every item has `use`, `check` and maybe `combine`. hjkl move,
Tab switches tabs, Enter uses (or opens COMMAND in RE), K checks, C combines, `?` opens the palette,
the hub keys and digits still work directly. Reopening lands on the tab and slot you left
(`resume_place`), unless the franchise changed. `yggdrasil/hud/portrait.lua` draws the champion with
chafa or real pixels, first throwing away snacks' converted copies older than the image
(`stale_copies`), since snacks keys its cache by path alone and a recropped portrait would keep its
old pixels, and converting and sending it again when its mtime changed during the session
(`reload_if_changed`), since snacks also keeps every image it loaded in memory. The HUD's looks come
from `hud_groups` in `yggdrasil/hud/actions`, and its transitions start from a lit or sunk copy and fade
to rest on yggdrasil/motion's clock: the selection glows and settles on every move (`selection_flash`), a
new tab flashes its plate or rule, and the whole HUD rises out of the background when it opens
(`sunk`), unveiling itself row by row from the top (`cascade`, `CASCADE_MS`) with the portrait
waiting for the front to reach it. The key hints color each key apart from its label (`hint_chunks`). The selected item's
description types itself in (`typing_ms`, `reveal` in yggdrasil/hud/actions, views cut it with
`model.typed`). The trophies tab (`items.trophies`, counting in `yggdrasil/hud/actions/trophies.lua`,
words in `lore.trophies`) sits inside Resident Evil's FILE tab. While music plays, `parts.player`
takes the stats row (the gap above the message in inventory), reading `yggdrasil.music.now_playing()` and
redrawing on `User YggdrasilMusicChanged`. The snacks dashboard is off Each lore has a `hud.lua`
(`lore.hud`): `keys` (name, slot, desc and flavor per hub key), `tabs`, `tab_icons`, `kinds`
(category and flavor per item kind), `trophy_icons`, `stats` (the Roundtable's attributes, RE's
conditions and ribbons, the call sheet's labels), `used` (the Roundtable's use toast), a lore's
optional `guest_messages` (`GUEST_CHANCE`), and `validate` asks each view for what it reads.
Roundtable: runes held in the corner, an item screen band (name, category, effect, italic flavor), a glint along the
selected card's edges (`state.glint`, `glint_run`), the attributes under the plaque when
every pair fits or in the footer otherwise, and an "Obtained" toast on use. Resident Evil: the grid
is an attaché case of thin walls with round outer corners (`pack`, `case_move`, `case_scroll`,
`joint` with `thin` in `yggdrasil/hud/actions`, items carry `size`), items on filled tiles and empty
cells faint, with the condition (FINE, CAUTION, DANGER) under the survivor, the typewriter caret and ink
ribbons on the banner, and Check opening a paged file reader (`pages`). Elizabeth: the call sheet
reads SCENE, CAST, LOCATION and CALL, and a spotlight spills onto the rows beside the selection. HUD
floats open beside the selection (`float_beside`) and hide the portrait while open, `:Hud` from a
float opens in a regular window and wipes the blank start buffer, Recent files carry their folder
when names collide (`file_labels`) and the trophies say where each number comes from. HUD text never
shows a label or a sentence cut mid word: names are only cut where they break (`fit_words`,
`fit_name`), dates, call times and DATA values shorten to their first whole form (`first_fit`), and
greetings, flavor lines, messages and areas show whole or give their row away (`wrap_whole`,
`parts.whole_line`).

## Today

The first tab of every view is Today (Guidance in the Roundtable, RADIO on Resident Evil's
plates, Tonight in the dressing room, `tabs.today` and `today_empty` in each lore's `hud.lua`):
one place for what the day holds. `items.today` asks every module in `SOURCES`
(`yggdrasil/hud/actions/today.lua`) for its `hub_item()`, only the modules already loaded, so one
left out by `vim.g.yggdrasil_modules` never shows. A `hub_item` returns one HUD item (`icon`,
`name`, `slot`, `desc`, maybe `count`, `use` and `check`) built from what the module already
cached, never from a process, or nil when it has nothing to say. `gather` keeps the order of
`SOURCES` and skips a source that fails, so one broken module never empties the tab, and a quiet
day shows the lore's `today_empty`. A module whose item changed fires `User YggdrasilTodayChanged`
and an open HUD gathers its tabs again. Resident Evil's plates show only the run around the open
one when they outgrow the column (`visible_tabs`), with an arrow on each side that hides some.

## Rendering and Spirit Operations

`hud/paint.lua` retains one frame per HUD buffer, replacing only changed lines and
highlights. A changed buffer tick or frame height triggers a full paint. The chafa
portrait cache uses least-recently-used eviction with limits of 32 entries and 4 MiB.

Choose Spirit Summons in Today to open [Spirit Operations](roadmap.md#spirit-operations).
The HUD shows active terminals, reported progress and reviews from session state.
Git discovery runs on opening Operations or requesting a refresh. No Git calls run
during the item render. The `summon` switch controls visibility.
