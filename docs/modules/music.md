# Music

Open the player with `<leader>o`. The following keys apply inside the panel.

| Key | Action |
| --- | --- |
| `Tab` | Switch between the compact player and the album view with larger art, yearly play count and nine lyric rows |
| `f` | Save or remove a local favorite |
| `v` | Cycle animated bars, a wave and hidden visuals for this session. The pattern follows time and playback state. |
| `h` / `F` | Pick a title from this year's listening history or all favorites and copy it to the unnamed register |
| `l` / `t` | Toggle lyrics or the translation for this session |
| `b` / `p` / `n` | Previous, play or pause, next |
| `q` / `Esc` | Close the player |

Use `:MusicHistory` or `:MusicHistory!` for the same pickers when the player is closed.
Favorites live in `yggdrasil_favorites.json` in Neovim state and never change the streaming service's
library. History records the last time a song played. Earlier counts without timestamps sort last.

Resizing the editor reduces the panel from 72 columns to 52 before hiding lyrics when short.
When fewer than 56 columns or 10 content rows remain the player panel closes. The lyrics
preference survives shrinking and the panel's progress timer pauses while Neovim is unfocused.

`lua/yggdrasil/music/`: what Cider (REST API on `localhost:10767`, any OS) or Apple Music (osascript on
macOS, the system media controls through Windows PowerShell on Windows, in `actions/windows.lua`) is
playing, in the statusline. `<leader>o` or a click on it opens the now playing panel
(`yggdrasil/music/panel.lua`, layout in `actions/panel.lua`) with the album cover drawn by the HUD
portrait, the song, artist and album beside it over a two row equalizer and the progress bar, and
the lyrics from LRCLIB (`yggdrasil/music/lyrics.lua`, timing in `actions/lyrics.lua`) between two
dividers, the sung line swept karaoke style and its neighbors fading with distance, `l` shows or
hides the lyrics (the panel shrinks without them), `j`/`k` scroll lyrics without timing. The bar,
dividers and sung marks come from `music` in the skin, the panel title and lyric messages from
`music` in the lore, `p` play/pause, `n` next, `b` previous. Covers are cached per album and lyrics
per song in `stdpath("cache")/yggdrasil/music`, `vim.g.yggdrasil_lyrics = false` starts with the
lyrics hidden, and hidden lyrics never ask LRCLIB. `:Music [playpause|next|previous]`. Cider is
asked first, polling stops while nvim is unfocused. `vim.g.yggdrasil_cider_token` when Cider's auth
is on, `vim.g.yggdrasil_music = false` turns it off. A new song tints the panel's accents and the
statusline's `YggMusicLine` with its cover's dominant vivid color (`yggdrasil/music/tint.lua`, logic in
`actions/tint.lua`, ImageMagick's colors kept per album as `cover_<hash>.tint.json`) and fires `User
YggdrasilMusicChanged` (`require("yggdrasil.music").now_playing()` returns `track, source`). Its notice
(titled `music.now_playing`) replaces itself in place and stays quiet for 10 s after startup and
while the panel or the HUD names the song. Now and then the week's character remarks on the new
song (`song_noticed`, an aside): never on the one playing at startup, only while nvim has the
focus and at most once per `REMARK_GAP_MS` (`remarks` in its actions). While the panel is closed and lyrics are shown the
statusline sings the synced line (`yggdrasil/music/ticker.lua`, its timer runs only while a song plays),
and music notes (`NOTES`) instead of the song's name while nobody sings or the song is instrumental,
which asks LRCLIB for every song while lyrics are shown. The sung line takes all the room the rest
of the statusline leaves (`lyric_room` in its actions, never under the song name's 40 columns),
measured from the bar lualine rendered last before each new line, so it is only cut when the bar
really is full. The panel refuses to open under `WIDTH + 4`
columns.

Every new song heard while it plays counts one play per year in `yggdrasil_music.json` in state
(`actions/history.lua`, keyed by `track_key`). A pause and a return to the same song never count
again. `:Wrapped` reads it for the song of the year.

While a character's spoken line plays (`User YggdrasilVoiceStarted` and `YggdrasilVoiceEnded` from
`yggdrasil/sound`'s `speak`) Apple Music drops to `RATIO` of its volume and climbs back in
`RESTORE_STEPS` once the voice is over, `RESTORE_DELAY_MS` later so a line cut by the next one keeps
it down (`yggdrasil/music/duck.lua`, math and osascript calls in `actions/duck.lua`). Only on macOS and
only while Apple Music is the one playing, Cider is left alone. Closing nvim while the music is down
puts the volume back, `vim.g.yggdrasil_music_duck = false` turns it off.

Every new synced line the ticker sings flashes the statusline's song toward the text color and
fades it back to the album's tint over 700 ms (`yggdrasil/music/pulse.lua`), so the bar moves with the
song's own timing. It reads the resting colors only between pulses, skips while motion is stilled,
and `vim.g.yggdrasil_music_pulse = false` turns it off.

`vim.g.yggdrasil_expedition_playlist` makes every `:Expedition` block play a playlist from the
library in Apple Music (osascript, macOS only) when it starts and pause the player that answered last
(Cider through its `pause` route, Apple Music otherwise) when it ends or is stopped. It names one
playlist for every world, or a table keyed by `franchise/region`, region or franchise with `default`
for the rest (`pick` in `actions/playlist.lua`). Unset, the block leaves the music alone. Cider's API
cannot start a playlist by name, so the playlist always plays in Apple Music.

The panel shows the sung line's translation on the row under it (`YggMusicLyricTranslation`). Claude
headless (`yggdrasil/claude`, quiet, with the subscription) translates a song's synced lyrics once in
the background, each repeated line sent once (`unique_lines`), and answers `SAME` when the song is
already in the language, which is remembered too (`yggdrasil/music/translation.lua`, prompt and
parsing in `actions/translation.lua`). Answers live in `yggdrasil/translations` in state, one file per
song and language, and nothing shows until one lands. An answer that fails is asked again only in a
later session. `vim.g.yggdrasil_lyrics_language` picks the language (`es` by default),
`vim.g.yggdrasil_lyrics_translation = false` turns it off.

`require("yggdrasil.music").hub_item()` is the song playing now as a HUD item (title, artist and
album, the sung line in its details, using it opens the panel), nil when nothing plays, read from
the players' last answer so it never waits on them.

Press `w` to open the current project's soundtrack. See
[Wrapped and activity](roadmap.md#soundtrack-and-activity) for date filters and counting rules.
