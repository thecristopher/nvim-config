# Voice

`lua/yggdrasil/voice/`: the region's character speaks in the dialogue box, titled with their name, when
`:Trial` passes or fails, CI finishes, a push lands or an unstaged boss falls
(`require("yggdrasil.voice").say(moment, vars)`). Lines live per region and moment in the lore's
`voices.lua` (`{branch}`, `{boss}` holes), written from the voice sheets in `docs/voices/`.
`MOMENTS` in its actions is the list `:checkhealth` asks every region for, and `:Franchise new`
copies `template/voices.lua` too. A region without lines stays quiet, `vim.g.yggdrasil_voice =
false` silences all. `MOMENTS` also has `committed` ({branch}), `pr_opened` ({number}),
`region_arrived` (a region picked with an announce), `morning`, `conflicts_cleared` and `woke`
(waking from rest). `M.setup()` greets on the first nvim of the day (`yggdrasil_morning` in state).
A boss cast in the lore's `foes` speaks under its own name with `say(moment, vars, { as = name })`, and `next` chains a moment right after another ([ladder](ladder.md)). A new PR is celebrated with `shipped_<kind>` and `{deed}` by the characters who have words for it ([deed](deed.md)). A character with an arc speaks from the stage her approval reached ([approval](approval.md)): her entries in `voices.lua` and `script.lua` keep a table per stage under `stages`, and each stage is its own role in the studio. A region's `spoken` in `voices.lua` maps moments to clips in `sounds/<franchise>/voices/<region>/`
(file name without extension to the words it says, brought in with `scripts/sounds.py --voice`), and
`say` plays one out loud on the voice channel of `yggdrasil/sound` (`speak`, over the moments and the
HUD) with its words in the dialogue box, falling back to the written line when sound is off, nvim
is unfocused or another nvim was used after it (only one speaks, see [sound](sound.md)). A spoken line stays up until its voice is over, a cached clip or a
Fish Audio take still on its way alike (`on_done` through `yggdrasil/sound`'s `speak`), then lingers
`LINGER_MS` and never leaves before `SHOWN_MIN_MS` (`linger` in its actions), with `SHOWN_MAX_MS`
as a cap for a voice that never says it ended. `SPOKEN` lists the moments only heard out loud (btb's lesson, solves in a row and a
failed submit from `solve_moment`, hint, boss appearing, rest, expedition, the first travel to a
repo, commit and PR drafting, `:Trial` starting, `:Review` asking Claude, the map, bestiary and
chronicle opening, a ground message written, the title screen), quiet without a clip, and
`SKILLS` lists the moments a finished Claude skill says (yggdrasil/summon), optional like the
celebrations. `COMPANION` lists what she says about the rest of the day, optional too: a feat
unlocked (`{feat}`, yggdrasil/feats, the first of a save), a focus block ending (`{rank}`,
yggdrasil/expedition), new review threads on the PR (`{count}`, yggdrasil/threads), conflict
markers a merge just left (`{count}` files, yggdrasil/conflicts) and a passing remark on a new
song (`{song}`, yggdrasil/music). `say(moment, vars, { quiet = true })` leaves the words off screen where the moment already shows its
own.

Only one character speaks at a time, and nobody is ever cut. Each moment has a priority
(`PRIORITY` in its actions: `URGENT` for verdicts, bosses, a new PR and the lesson's solves,
`ASIDE` for openings and drafts, `NORMAL` for the rest), and `admit` decides what a new moment does
while a voice is speaking: an aside stays quiet, anything else waits for the voice to end. One
moment waits at most (`enqueue` keeps the louder, or the newest), and it goes stale after
`QUEUE_TTL_MS`. Only the voice speaking now releases the queue, by id, and one that never says it
ended releases it after `SHOWN_MAX_MS`. A take still on its way from Fish Audio when its moment no
longer holds the voice stays cached and quiet on arrival, so it never talks over another voice and
leaves its words on screen over the wrong audio.

Nobody talks over the title screen's music: while it plays (`music_playing()` in `yggdrasil/title`),
every moment is held in the order it came (`hold` in its actions, once per moment), and they speak
`AFTER_TITLE_MS` after it ends (`User YggdrasilTitleMusicOver`), so the morning greeting, the
title's own line and `region_arrived` after a switch all wait for the franchise to be announced.
They speak one at a time: each one waits for the voice before it to end.
`MUSIC_MAX_MS` in the title's actions caps the wait for a player that never says the music ended.

Every moment fills `{weekday}`, `{daypart}` and `{repo}` (`context` in its actions) under its own
holes. The lines said lately per moment live in `yggdrasil_voice_recent.json` in state
(`yggdrasil/voice/recent.lua`, `RECENT_SIZE`), so a line comes back only after the others had their
turn, across restarts too. The written fallback of a moment in `MOMENTS` also reads every take of
the role's script and fresh ones as words (`written` in the studio's actions), so a new line can be
read when it cannot be heard. `:Voice last` shows what was said last and how.

The dialogue box (`yggdrasil/voice/dialogue.lua`) is one float centered at the bottom, right above the
statusline, with the character's name on the skin's frame. Notifications keep the top right, so
what a character says and what the editor reports never share a stack. A new line replaces the one
on screen (`speak`), except a written line arriving while a voice speaks, which waits for it to
end (`write`). A written line stays `reading_ms` (`READ_MS_PER_CHAR`, never under `SHOWN_MIN_MS`), and `dialogue_place` in its actions sizes it
(`DIALOGUE_SHARE` and `DIALOGUE_MIN_WIDTH` when space allows, `DIALOGUE_GAP` rows above
the statusline). The decorated title counts toward the width. Text wraps in terminal cells and can
use more of the editor when rows run short, with an ellipsis only when the full line cannot fit.
`avatar_place` holds a portrait at its own size, centered beside the words with an empty row above
and below. The frame grows for longer lines and falls back to plain dialogue when space runs out.
Both layouts are drawn again on resize. Commit and PR drafting, the commit landing and a new PR speak there too, and their
progress notification keeps only its own words. Malenia, Ranni, Maliketh, Claire, Leon, Ada and every one of Elizabeth's roles speak through the
studio (Triss borrows Shadowheart's voice, Elden Ring's Malenia and Resident Evil's Ada share the ones Elizabeth's wear), their audio lives out of the repo.

## Studio

`lua/yggdrasil/voice/studio/`: a role cast with a Fish Audio voice speaks its takes out loud. The takes
live in each lore's `script.lua`, two per moment written with Drama 3 direction (`[how it is said]`
before the words, `<emphasis>`, `<whisper>`, `<soft>`, `<slow>`, `[break]`), and `voice` is the Fish
Audio voice id the role is cast with. A role without `voice` stays written, and `say` falls back to
the recorded clips and the written lines whenever the studio has nothing to play.

A role that speaks another language than the one it is read in sets `language` (Elizabeth's Mai
speaks Japanese, `language = "ja"`), and each of its takes is `spoken words || English subtitle`.
Fish Audio only gets the spoken part (`spoken`, `for_model`), the dialogue box and the written
fallback only show the subtitle (`plain`), the checks measure the subtitle, and the writer asks
Claude for both parts. A spec fails when such a role has a take without its subtitle, or any other
role has one with it.

- A script take recorded by hand in the repo (`sounds/<franchise>/voices/<region>/`, named
  `<moment>-<fingerprint>` from what the take says out loud, `clip_name` in its actions) counts as
  voiced: it plays first and is never baked again. Editing the take's words changes its name, so an
  old clip never plays under new words, the take is voiced again instead.
- The dialogue box waits for the voice: a take still on its way to Fish Audio shows its words only
  when its audio starts, and one that never plays (late, failed) shows them as a written line, so
  the words on screen are always the ones being heard. Clips made by hand in the Fish Audio app can also go straight into
  the cache under their take's name (`store.path(voice, "drama-3", take)`), the way Claire's 64 did.
- A moment plays a cached take at once. A share of them (`FRESH_CHANCE`) also voices a take nobody
  has heard yet in the background (`choose` returns it as the prefetch), so the next time it plays
  from the cache. Only a moment with nothing cached, or a take that names what just happened, waits
  on the network, and a take that arrives after `LATE_MS` stays cached without playing: its words
  leave written.
- A take already on its way to Fish Audio is never asked twice: the baker and every moment that
  wants it wait on the same request.
- Holes (`HOLES` in its actions) let a take say what really happened: `{branch}` read as words
  (`speakable_branch`), `{number}` and `{boss}`. `SHARED_HOLES` (`{weekday}`, `{daypart}`,
  `{repo}`) work at any moment. Every role has a third take at `pushed`, `pr_opened`,
  `boss_felled` and `morning` with one, and a spec keeps each hole on a moment that can fill it.
  Takes with holes are voiced when they happen and cached per text.
- A baker caches the role in use ahead of time with Drama 3, one take every 20 seconds while the
  budget allows. While the editor rests (`resting` in yggdrasil/rest) or late at night
  (`NIGHT_FROM` to `NIGHT_UNTIL`, `night` in its actions) it bakes every 5 seconds
  (`NIGHT_BAKE_EVERY_MS`), so what is left of the day's paid budget goes to tomorrow instead of
  being lost at midnight: a moment with no audio at all goes first (`next_to_bake_at_night`), and
  the stage her arc may reach next is baked too (`stage_after`). The pace drops back on the tick
  the rest ends, a take already on its way still lands. Once every take has audio, a writer asks Claude (headless, quiet) for fresh takes
  for the moments with the fewest, from the role's voice sheet in `docs/voices/` and the takes it
  already has, a few runs a day (`MAX_FRESH` kept per moment). Claude answers `CANDIDATES` lines
  per moment and the first that passes `actions/check.lua` joins: one leading direction, one known
  paired tag at most, closed, holes the moment can fill, `MAX_WORDS`, and no paraphrase of a take
  the role has or banned (`SIMILAR` word overlap). Past `MAX_FRESH`, the oldest take without audio
  leaves first, so paid audio stays. The writer is also told where Cris is right now
  (`context_brief` in its actions): the repo, the branch, the weekday and daypart and the song
  playing, by name only and never a file's contents, to set the mood. Since takes are said again on
  other days, it is told never to name the branch or song outright and to use the holes instead.
- Every new take is leveled to the same loudness (`LOUDNESS`, `loudnorm_command` in its fish
  actions) by ffmpeg in the background once it lands, and put over the take when done, so it plays
  at once and later plays sound as loud as the rest. Takes already cached, imported or recorded by
  hand are left as they are, and without ffmpeg nothing is leveled.
- `:Voice ban` bans the take said last: it leaves the role and the library, its audio goes, and the
  writer is told to write nothing like it. Bans live in `banned.json` beside `lines.json`, travel
  with an export, survive `:Voice prune all` and stop an import from bringing the take back.
- Money: Drama 3 while the day's spend stays under `vim.g.yggdrasil_studio_daily` (0.50) and the
  balance above `vim.g.yggdrasil_studio_floor` (0.50), the free model (`s2.1-pro-free`) after that
  or when Fish Audio answers 402. The ledger lives in `yggdrasil_studio.json` in state, and the
  prepaid balance is the hard cap.
- Audio and fresh takes live in `stdpath("data")/yggdrasil/voices`, out of the repo:
  `<voice id>/<model>-<hash>-<length>.mp3` at 64 kbps, and `lines.json` for the fresh takes.
- The key comes from `FISH_API_KEY` or `~/.config/fish-audio/key`
  (`vim.g.yggdrasil_fish_key_file`).
- `:Voice status` shows the mode, the money and how much of the role is voiced. `:Voice stats`
  shows the prepaid balance (Fish Audio's wallet, read again in the background), today's spend
  and what is left for Drama 3, the month, and this week's tallies (`TALLIES` in its budget
  actions, `stats` in the ledger, starting over every Monday): takes played from the cache against
  the ones voiced on the spot (`hit_rate`), and takes voiced by Drama 3 against the free model.
  `hub_item()` gives the HUD the same in one item from the ledger alone. `:Voice local`
  never calls Fish Audio again and plays only what is cached, `:Voice live` brings it back.
  `:Voice write` asks Claude for fresh takes now. `:Voice prune` deletes free takes that have a paid
  version and takes no role says anymore once they are a month old (it also runs once a day on its
  own), `:Voice prune all` empties the cache and leaves the recorded clips alone. `:Voice export [file]` packs the audio and fresh
  takes into a `.tar.gz` (the desktop by default), `:Voice import <file>` adds one without
  overwriting what is cached. That is how the voices reach another machine, Windows included
  (`tar` and `curl` ship with Windows 10 and later, the cache lands in its own
  `stdpath("data")`). `vim.g.yggdrasil_studio = false` turns the studio off.

### Dialogue presentation

`:YggDialogue` opens the presentation picker. The `compact` mode shows words without
a portrait, `immersive` retains the original layout, and `cinematic` uses a larger
portrait and more space in a wide terminal. Smaller terminals still use the normal
portrait or the text fallback. The choice applies to the current session; set
`vim.g.yggdrasil_dialogue_mode` in local options for a permanent default.

Written dialogue can stay longer with `vim.g.yggdrasil_dialogue_reading_factor = 1.5`.
The multiplier is bounded from 0.5 to 3; it does not change spoken audio timing.
