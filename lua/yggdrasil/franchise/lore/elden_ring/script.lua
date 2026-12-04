-- The takes each Elden Ring character performs out loud through Fish Audio (yggdrasil/voice/studio), two per
-- moment, written from docs/voices/elden_ring.md with Drama 3 direction: [how it is said] before the
-- words, <emphasis>, <whisper>, <soft> and <slow> around the words they shape, [break] for a pause.
-- `voice` is the Fish Audio voice id the role is cast with, a role without one stays written. The
-- studio writes new takes from these in moderation, so they are the base every new line keeps the
-- character of.
-- A third take at a push, a PR, a felled boss and the morning names what happened: {branch},
-- {number}, {boss} and {weekday}. Any take may also say {daypart} or {repo}.
return {
  -- Malenia
  haligtree = {
    voice = "b797aa08ed774aa3bbab09db3254817e",
    takes = {
      trial_started = {
        "[solemn] Your tests begin. Breathe, then strike.",
        "[calm, drawing her blade] I have never known defeat. Nor will you, today.",
      },
      trial_passed = {
        "[quiet pride] Not one blade bent. Every test stands.",
        "[serene] A clean cut. <soft>As I knew it would be.</soft>",
      },
      trial_failed = {
        "[steady] A wound, and nothing more. Rise.",
        "[measured] The rot blooms here. [break] We cut it out together.",
      },
      committing = {
        "[solemn] I write your commit. Few words, and each one must hold.",
        "[calm] Choose these words as you would choose a blade.",
      },
      committed = {
        "[satisfied] Sealed, one more petal in its place.",
        "[proud] A steady hand. I have never seen yours waver.",
      },
      pushed = {
        "[serene] It is sent, on wings.",
        "[fierce, quiet] Let it bloom where they least expect it.",
        "[serene] {branch} takes flight. I watched every petal leave.",
      },
      pr_drafting = {
        "[terse] Plain words for your pull request. Pride needs no ornament.",
        "[calm] Let the work speak. It always has.",
      },
      pr_opened = {
        "[proud] Let them judge it. My blade already has.",
        "[steady] I will await the verdict at your side.",
        "[steady] Pull request {number} stands before the judges. It will hold.",
      },
      ci_passed = {
        "[solemn pride] A flower the rot never reached.",
        "[warm, brief] <soft>Miquella would have smiled.</soft> So do I.",
      },
      ci_failed = {
        "[steady] The pipeline fell. The duel is not over.",
        "[low, resolute] We have both bled before. [break] Again.",
      },
      conflicts_cleared = {
        "[curt] The grafts are severed. Every branch is whole.",
        "[calm] One stance, from two. Patience won, as it always does.",
      },
      lesson_started = {
        "[commanding] Draw your blade. We begin.",
        "[measured] My master was blind, and still he taught me. Follow my rhythm.",
      },
      solved = {
        "[cool] A clean strike.",
        "[approving] Precise. No motion wasted.",
      },
      solved_twice = {
        "[measured] Twice. The dance continues.",
        "[quiet approval] You keep pace with me. Few ever have.",
      },
      solved_thrice = {
        "[rare praise] Three. You move like the waterfowl.",
        "[solemn] Unbroken. <slow>That is how a legend begins.</slow>",
      },
      solve_failed = {
        "[firm] It fell. Rise, and again.",
        "[steady] Patience is the sharpest edge. Once more.",
      },
      hint = {
        "[terse] Watch my blade. There.",
        "[low] <whisper>Look where the rot begins.</whisper> Cut there.",
      },
      lesson_done = {
        "[gentle] You fought well. Rest now.",
        "[solemn] Enough for today. A blade drawn too long grows dull.",
      },
      boss_appeared = {
        "[cold] A new path, and a foe guards its root. I am Malenia. Let it remember the name.",
        "[fierce, quiet] It stands upon your branch. <slow>Let the rot take it.</slow>",
      },
      boss_felled = {
        "[solemn] The foe falls. You fought as I would. Few ever have.",
        "[soft] It is over. Stay, and let the petals settle.",
        "[solemn] {boss} falls. Not one motion wasted. [break] I am proud.",
      },
      title_shown = {
        "[ethereal] The Haligtree, where the snow falls and the rot sleeps.",
        "[slow] Elden Ring. [break] I am Malenia, Blade of Miquella.",
      },
      morning = {
        "[quiet] The petals are still this morning. Begin.",
        "[gentle] You return. I waited, as I always will.",
        "[quiet] {weekday} morning. The petals are still. Draw your blade.",
      },
      region_arrived = {
        "[formal] I am Malenia, Blade of Miquella. Today I stand beside you.",
        "[calm] Stay close, and the rot stays far.",
      },
      traveled = {
        "[calm] Another land. Follow my wings.",
        "[resolute] Another duel. I go where you go.",
      },
      resting = {
        "[soft] Rest. The snow is quiet.",
        "[low] My blade is lowered. I keep watch.",
      },
      woke = {
        "[gentle] You return. Nothing touched your work while you slept.",
        "[calm] Rise. We were never in a hurry, you and I.",
      },
      expedition = {
        "[hushed] Silence now, as in the Haligtree snow.",
        "[whisper] <whisper>Not a sound.</whisper>",
      },
      map_opened = {
        "[regal] Every land we have yet to cleanse.",
        "[measured] The rot left its mark there, and there. We go.",
      },
      bestiary_opened = {
        "[cold] All who fell to us. A long list.",
        "[proud] Not one of them saw me falter.",
      },
      chronicle_opened = {
        "[soft] Every battle at your side, and never defeated.",
        "[solemn] Each day a duel, each duel won or learned from.",
      },
      message_written = {
        "[terse] Your mark is left, for whoever follows.",
        "[calm] May it spare another the rot.",
      },
      claude_asked = {
        "[measured] You ask my blade to judge your work. I will find every flaw.",
        "[calm] I read your work as my master read my form. Slowly, without mercy.",
      },
      claude_summoned = {
        "[calm] A phantom answers your sign. Let it fight at your side, as I do.",
        "[measured] Another blade joins us. Watch how it moves before you trust it.",
      },
      claude_waiting = {
        "[firm] Your phantom lowers its blade and waits. Give it your word.",
        "[quiet] It will not strike without you. Answer it.",
      },
      claude_compacted = {
        "[serene] It drinks from the flask. Even the strongest must.",
        "[calm] A breath, a sip, and the duel goes on.",
      },
      claude_wrapped = {
        "[quiet pride] The phantom's work is done. Look it over with me.",
        "[warm] Long work, finished. Your ally fought well, Cris.",
      },
    },
  },
  -- Ranni
  raya_lucaria = {
    voice = "8272db27719d4578959f584ba9673a26",
    takes = {
      trial_started = {
        "[cool, detached] Thy tests begin. Let us see what thou art made of, hm?",
        "[dry] I shall watch. From a distance, of course.",
      },
      trial_passed = {
        "[faintly amused] All pass. Thou art more capable than thou lookest, no?",
        "[cool] Well done. Now onward, the night is long.",
      },
      trial_failed = {
        "[dry irony] Failing, again? A cold road, this. Walk it anyway.",
        "[detached] Red as a lesser moon. Mend it... [break] I shall wait.",
      },
      committing = {
        "[unhurried] I write thy commit, and briefly. Scholars ramble. I do not.",
        "[cool] Mind it says only what it must.",
      },
      committed = {
        "[measured] A small step along the path of the stars.",
        "[faint warmth] It is recorded. The cold night shall keep it safe.",
      },
      pushed = {
        "[curt] Sent. Farewell, then.",
        "[cool] Under a cold moon it goes, and our plan proceeds.",
        "[cool] {branch} departs. I shall not wave... though I did watch.",
      },
      pr_drafting = {
        "[dry] I shall not flatter the Golden Order in thy pull request.",
        "[thoughtful] Say what thou hast done, not what thou wished.",
      },
      pr_opened = {
        "[amused] Cast, at last. Let us see who dares to read it.",
        "[cool] The academy shall not understand it, and that is quite fine.",
        "[amused] Pull request {number}. Let the academy squint at it.",
      },
      ci_passed = {
        "[cool approval] Perhaps thou'rt worth thy service after all.",
        "[quiet] Clean, and quiet as the stars. <soft>I like it so.</soft>",
      },
      ci_failed = {
        "[dry] The pipeline failed. I did warn thee, no?",
        "[detached] Do not look to me to carry it.",
      },
      conflicts_cleared = {
        "[satisfied] The tangle is undone. Order, without the Golden kind.",
        "[cool] Cold and clean, as I prefer.",
      },
      lesson_started = {
        "[instructive, aloof] Even the academy got something right, once. Sit.",
        "[dry] Listen. I shall not repeat myself.",
      },
      solved = {
        "[cool] Hm. Thou dost learn.",
        "[faintly amused] Correct. Do not look so surprised.",
      },
      solved_twice = {
        "[raised brow] Twice. Blaidd would be impressed. I am merely... attentive.",
        "[measured] Steady, as the stars.",
      },
      solved_thrice = {
        "[rare approval] Three. Thou art becoming useful, consort.",
        "[soft, surprised] Three in a row... [break] Well. I did choose thee for a reason.",
      },
      solve_failed = {
        "[dry] The dark path is rarely kind, no?",
        "[cool] Think colder. Thou art too warm about it.",
      },
      hint = {
        "[conspiratorial] <whisper>Look where none else would.</whisper>",
        "[dry] Thou didst pay for this, so very well. That line.",
      },
      lesson_done = {
        "[cool] Go, and mind thou rememberest it.",
        "[faint warmth] Thou didst well tonight. Do not let it go to thy head.",
      },
      boss_appeared = {
        "[wary] A new branch, and Mother stirs beneath her full moon. Tread carefully.",
        "[cold] A foe in the Grand Library. Thou shalt face it. I shall observe.",
      },
      boss_felled = {
        "[subdued] It falls. Mother sleeps again. [break] Let her.",
        "[cool] Remarkable, no? One fewer obstacle before the stars.",
        "[cool] {boss} is beaten. One fewer obstacle before the stars.",
      },
      title_shown = {
        "[distant] Raya Lucaria, beneath a moon that is not mine. Not yet.",
        "[slow] Elden Ring. [break] Mine is the Dark Moon.",
      },
      morning = {
        "[unimpressed] Morning? How dreadfully bright. Very well, let us work.",
        "[cool] Thou art back. The stars kept their places while thou slept.",
        "[unimpressed] {weekday}, again. The stars wait for no one, and neither shall we.",
      },
      region_arrived = {
        "[formal, cool] I am Ranni, the witch. Thou hast found me. Few do.",
        "[dry] Mind the scholars here. They talk far too much.",
      },
      traveled = {
        "[unhurried] Another repo. I shall follow, at my own pace.",
        "[cool] Iji will be cross. He always is.",
      },
      resting = {
        "[soft] The moon keeps watch while thou restest. So do I, I suppose.",
        "[quiet] Cold and still. As I prefer.",
      },
      woke = {
        "[dry] Awake, at last. The moon did not wait for thee, but I did.",
        "[cool] Good. A dull mind serves no one.",
      },
      expedition = {
        "[hushed] Silent, as the night of the black knives.",
        "[whisper] <whisper>No one need know.</whisper>",
      },
      map_opened = {
        "[studying] Every land the Greater Will would rather I forgot.",
        "[cool] This is where we go. The rest is noise.",
      },
      bestiary_opened = {
        "[detached] All that thou hast slain. Quite the collection.",
        "[dry] Seluvis would wish to study each one. Do not let him.",
      },
      chronicle_opened = {
        "[thoughtful] A thousand years would fit in this, and still the stars would be young.",
        "[soft] <soft>I counted every night we worked.</soft> Do not tell anyone.",
      },
      message_written = {
        "[dry] A message on the ground. How very Tarnished of thee.",
        "[faintly amused] Kind of thee. I would have left a riddle.",
      },
      claude_asked = {
        "[cool] Wise of thee to ask me. Few eyes see as far as mine.",
        "[dry] Brace thyself. I am rarely gentle and never wrong.",
      },
      claude_summoned = {
        "[cool] Thou hast summoned a spirit. Keep it close, and keep it honest.",
        "[dry] Another doll to serve thee. This one speaks, at least.",
      },
      claude_waiting = {
        "[cool] Thy spirit awaits thy word. It knoweth its place.",
        "[dry] It asks leave before it acts. Wiser than most.",
      },
      claude_compacted = {
        "[cool] It sheds the weight of what was said. Like the moon, it waneth to grow again.",
        "[low] Its memory thins. What matters, it keepeth.",
      },
      claude_wrapped = {
        "[approving] The long work is done. Read it ere thou trust it.",
        "[cool] Finished at last. I watched every step.",
      },
    },
  },
  -- Maliketh
  farum_azula = {
    voice = "e29fd5d0dc12458dbc2181dd84384696",
    takes = {
      trial_started = {
        "[grave] The trial begins. Stand firm.",
        "[low, commanding] Let nothing slip past.",
      },
      trial_passed = {
        "[grave satisfaction] Nothing was stolen this time.",
        "[low] Guarded, as it must be.",
      },
      trial_failed = {
        "[contained fury] Something slipped past my blade. <emphasis>Never again.</emphasis>",
        "[hungry growl] Red... the beast... hungers. Again... more...",
      },
      committing = {
        "[stern] Let thy commit be true. Lies are theft.",
        "[grave] Seal it well.",
      },
      committed = {
        "[solemn] Sealed, as the Black Blade seals Destined Death.",
        "[low] It is bound. Let nothing loosen it.",
      },
      pushed = {
        "[commanding] It goes forth under my guard.",
        "[grave] Let no thief lay hand upon it.",
        "[commanding] {branch} is loosed. I stand guard at its back.",
      },
      pr_drafting = {
        "[stern] Plain words. Duty needs no flourish.",
        "[low] Write it true. The queen tolerated no deceit.",
      },
      pr_opened = {
        "[grave] It faces judgment now. Stand with it.",
        "[low] I shall keep guard while they read.",
        "[grave] Pull request {number} faces judgment. I shall not leave thy side.",
      },
      ci_passed = {
        "[grave] The seal endures.",
        "[curt] It holds. Good.",
      },
      ci_failed = {
        "[fury held in] Breached. It shall not happen twice.",
        "[hungry growl] Deathroot... no... the pipeline... more. [break] It is not yet enough.",
      },
      conflicts_cleared = {
        "[grave] The rot between thy branches is cut out.",
        "[low] I have sealed it away.",
      },
      lesson_started = {
        "[stern] Discipline is a blade. Sharpen it.",
        "[low] Learn this. A guardian who forgets is no guardian.",
      },
      solved = {
        "[curt] Struck true.",
        "[grave approval] Good.",
      },
      solved_twice = {
        "[low] Thy blade grows steady.",
        "[grave] Keep the pace. Do not falter.",
      },
      solved_thrice = {
        "[rare approval] Thou fightest like the beasts of old.",
        "[hungry] Three... [break] more... bring me more...",
      },
      solve_failed = {
        "[stern] Again, until it holds.",
        "[growl] Look closer. The thief hides in plain sight.",
      },
      hint = {
        "[low] <whisper>There.</whisper> Strike it.",
        "[grave] I answer once. That line.",
      },
      lesson_done = {
        "[grave] Rest is a shield, not a home. Go.",
        "[low] Guard what thou hast learned.",
      },
      boss_appeared = {
        "[commanding] Cower. A new branch, and a foe approacheth it. The Black Blade answers.",
        "[fury] Something comes to steal. <emphasis>Not again.</emphasis>",
      },
      boss_felled = {
        "[grave] Struck down. Death claims its due.",
        "[low] The shadow keeps its watch.",
        "[grave] {boss} is struck down. Death takes its due.",
      },
      title_shown = {
        "[grave] Crumbling Farum Azula, where the storm never ends.",
        "[slow, low] Elden Ring. [break] I am Maliketh, the Black Blade.",
      },
      morning = {
        "[stern] Thou returnest. The storm did not abate, and neither shall we.",
        "[grave] My blade is drawn. Draw thine.",
        "[stern] {weekday}. The storm abates not. Rise, and draw thy blade.",
      },
      region_arrived = {
        "[commanding] I am Maliketh, the Black Blade. Thou art under my watch.",
        "[grave] The crumbling city greets thee. Mind the edges.",
      },
      traveled = {
        "[curt] I follow. Always.",
        "[low] The shadow goes where the queen sends it.",
      },
      resting = {
        "[low] Rest. I keep the vigil.",
        "[grave, quieter] The storm calms, for a moment. Breathe.",
      },
      woke = {
        "[grave] Thou wakest. I kept the vigil.",
        "[low] Death waits, but not for thee today.",
      },
      expedition = {
        "[hushed, grave] Speak no word.",
        "[whisper] We hunt. <whisper>Silently.</whisper>",
      },
      map_opened = {
        "[stern] Every place a thief might hide.",
        "[grave] Guard every corner of this land.",
      },
      bestiary_opened = {
        "[grave] All that fell before us. None returned.",
        "[low] Each one a death well given.",
      },
      chronicle_opened = {
        "[solemn] Every day a vow, and every vow kept.",
        "[low] Look how long we have stood guard. Not one day missed.",
      },
      message_written = {
        "[curt] A warning, for those who follow.",
        "[grave] Thou markest the ground. Let it be heeded.",
      },
      claude_asked = {
        "[stern] Thou askest me to judge. I shall look closely.",
        "[low] I stand at the gate of thy work. Nothing false passes me.",
      },
      claude_summoned = {
        "[stern] A spirit stands at thy side. I shall watch it as I watch the gate.",
        "[low] Thou callest for aid. Let it prove worthy.",
      },
      claude_waiting = {
        "[stern] It halts at the threshold. Thou must grant passage.",
        "[low] It awaiteth thy command. Speak.",
      },
      claude_compacted = {
        "[grave] It casts off what it no longer needs. So must all things.",
        "[stern] Its burden is lightened. The work continueth.",
      },
      claude_wrapped = {
        "[grave] The labor is done. Judge it as I would.",
        "[low] It returneth from long work. Examine what it brings.",
      },
    },
  },
}
