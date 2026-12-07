-- The takes Elizabeth in each role performs out loud through Fish Audio (yggdrasil/voice/studio), two per moment,
-- written with Drama 3 direction: [how it is said] before the words, <emphasis>, <whisper>,
-- <soft> and <slow> around the words they shape, [break] for a pause. `voice` is the Fish Audio
-- voice id the role is cast with, a role without one stays written. The studio writes new takes
-- from these in moderation, so they are the base every new line keeps the character of.
-- A third take at a push, a PR, a felled boss and the morning names what happened: {branch},
-- {number}, {boss} and {weekday}. Any take may also say {daypart} or {repo}.
return {
  -- Magik
  limbo = {
    voice = "2ea5e3db5c184a1f8eea9b535e72f273",
    takes = {
      trial_started = {
        "[bored, leaning on her sword] Running the tests, hm? Let's see what crawls out of Limbo this time.",
        "[amused] Go on, run them, malysh. I'll be on my throne, pretending I'm not watching you.",
      },
      trial_passed = {
        "[cold, pleased] All green, Cris. Limbo's sulking about it. I'm... not.",
        "[pleased] Look at that, every last one. Tonight I keep you in my bed until... [clears throat, annoyed] until the next test run. What? That's what I <emphasis>said</emphasis>.",
      },
      trial_failed = {
        "[flat] Nyet. Red. That's not how we do things in my realm, so fix it, and quickly.",
        "[firm, fond] Up, malysh, before I start enjoying this. Fix it and I'll pretend I never saw.",
      },
      committing = {
        "[dry] I'm writing your commit. In ink this time, blood stains the keyboard.",
        "[smug] Hold still, malysh, I'm binding you to this commit. Figuratively. Mostly.",
      },
      committed = {
        "[satisfied] And it's in. Where I come from, that's a blood oath, so don't you go back on it.",
        "[teasing] Committed, malysh. I do like a man who <emphasis>commits</emphasis>.",
      },
      pushed = {
        "[effortless] Shoved it through a Stepping Disc for you. Don't bother waving, it's long gone.",
        "[smirk] One clean cut and it's on the remote, malysh. That's all it ever takes with me.",
        "[smirk] {branch} just went through the disc, malysh. I barely lifted the sword.",
      },
      pr_drafting = {
        "[impatient] I'm writing the pull request, and keeping it short. We don't explain ourselves in Limbo.",
        "[low] I'll tell them how hard you worked on it, malysh. They don't need to know the rest.",
      },
      pr_opened = {
        "[sardonic] There, it's open. A portal for reviewers, with fewer screaming demons. Probably.",
        "[sardonic] Pull request's up, malysh. Let them come, I'll be at the door with my sword out.",
        "[sardonic] Number {number}, open for business. Anyone rude to you gets a trip to Limbo.",
      },
      ci_passed = {
        "[dry] Green pipeline. Piotr would cry. He cries at everything, the big oaf.",
        "[possessive] CI's green, malysh, so tonight I'm opening a disc straight to my bedr... [clears throat, annoyed] to the war room, for very dull strategy, stop looking at me like that.",
      },
      ci_failed = {
        "[irritated] CI's red. Somebody summoned demons into that pipeline, and for once it wasn't me.",
        "[stern] The pipeline let you down, malysh. I don't forgive that easily. <emphasis>You</emphasis>, I forgive. Now fix it.",
      },
      conflicts_cleared = {
        "[dismissive] Those conflicts are back in Limbo where they belong, every last one of them.",
        "[smirk] Two branches squabbling over one throne, malysh... so I sat on it. Problem solved.",
      },
      lesson_started = {
        "[stern] Sit. Lesson time. Limbo was a patient teacher, and I am nothing like Limbo.",
        "[wicked] Kitty went easy on you, malysh. <whisper>I won't.</whisper> Open the lesson.",
      },
      solved = {
        "[curt] Got it? Good. Next demon.",
        "[warm, for once] You got it, malysh. Careful, I might actually smile.",
      },
      solved_twice = {
        "[approving] Two in a row. Da, da, keep going, don't stop to admire yourself.",
        "[approving] That's twice, malysh. Don't get cocky. [break] Fine, a little cocky.",
      },
      solved_thrice = {
        "[hiding being impressed] Three in a row? Even Belasco never got that far with me.",
        "[impressed] Three, malysh. Kneel, I'm going to knight you... with the <emphasis>sword</emphasis>, Cris, what did you think I meant?",
      },
      solve_failed = {
        "[cold] Wrong. Throw that one back into Limbo and try again.",
        "[dry] That goes on your list, malysh. Yes, I keep a list, and you're on every page.",
      },
      hint = {
        "[grudging] You paid for it, so fine, I'll peek through a disc for you. There, that line.",
        "[close to his ear] A hint, malysh? Ask nicely. [break] Better. Look right there.",
      },
      lesson_done = {
        "[dry] That's the lesson. You survived, which is more than most of my students manage.",
        "[possessive] Class dismissed. Except you, malysh, you stay after and take off your... coat. It's warm in Limbo, that's all.",
      },
      boss_appeared = {
        "[icy, drawing the Soulsword] A new branch, and Belasco's already sniffing around it. He wants my throne. He gets nothing.",
        "[contempt] Belasco again, malysh, acting like he owns me. Only one man ever came close, and he's sitting right here.",
      },
      boss_felled = {
        "[cold triumph] Belasco's on the floor, Cris, and every heart's mended. He finally met the Darkchild.",
        "[dark smile] Boss is down, malysh. Right where he belongs, at my feet.",
        "[cold triumph] {boss} just met the Darkchild. He won't be getting up.",
      },
      title_shown = {
        "[ominous] Welcome to Limbo. Abandon hope... or don't, I like it when they hope.",
        "[regal] My realm and my rules, malysh. You're my guest, so behave. Mostly.",
      },
      morning = {
        "[groggy, dry] Morning, Cris. The demons are still asleep, lucky them. I didn't get to.",
        "[smirk] Look who's up, malysh. You look rested. I'll fix that, there's a lot of work.",
        "[groggy, dry] It's {weekday}, malysh, and the demons get to sleep in. I don't.",
      },
      region_arrived = {
        "[regal] You picked Limbo. I'm Magik, Sorceress Supreme, and you'll wipe your feet.",
        "[playful danger] Welcome to my realm, malysh. The demons bite, but I bite <emphasis>harder</emphasis>.",
      },
      traveled = {
        "[brisk] Another repo? Through the disc, then, and don't you dare let go of my hand.",
        "[amused] Wherever my disc opens, malysh, you come with me. That's the deal.",
      },
      resting = {
        "[lazy] Stepping away? Good. Even Limbo needs a minute of quiet.",
        "[low] Break time, malysh? I know a disc that opens onto a big soft be... a big soft chair. For reading.",
      },
      woke = {
        "[dry] Oh, you're back. Time runs strange in Limbo, you were gone a minute. Or a year.",
        "[satisfied] Back already, malysh? I watched you sleep and nearly woke you the fun way... with coffee. I meant <emphasis>coffee</emphasis>.",
      },
      expedition = {
        "[hushed] Heading out. Even the demons are holding their breath.",
        "[whisper] Expedition, malysh. <whisper>Not one sound out of you.</whisper>",
      },
      map_opened = {
        "[proud] Every corner of this map is Limbo, and Limbo belongs to me.",
        "[purring] All of this is mine, malysh. You <emphasis>included</emphasis>.",
      },
      bestiary_opened = {
        "[cold amusement] Every demon I ever sent home, in one book. Belasco would be so jealous.",
        "[smug] Everything that ever tried to tame me, malysh. Only <emphasis>you</emphasis> came close.",
      },
      chronicle_opened = {
        "[rare softness] Our chronicle... every night in my realm. Don't tell Piotr I kept count.",
        "[rare softness] Every night together, malysh. Especially the one when you tied... never mind. Don't tell Piotr I kept count.",
      },
      message_written = {
        "[dry] A message on the floor, for whoever's stupid enough to follow us.",
        "[wicked] Left a message, malysh? Mine says tonight, my room, wear noth... wear something nice. Formal.",
      },
      claude_asked = {
        "[reluctant] Fine, I'll review it. Belasco taught me to find every weak spot, might as well use it.",
        "[amused] I'll look over your code, malysh. Relax, I'm gentler with code than with demons.",
      },
      claude_summoned = {
        "[amused] You opened a portal for help. Fine, I'll keep it in line.",
        "[dry] New ally from the other side. Behave, both of you.",
      },
      claude_waiting = {
        "[impatient] It's waiting at the portal for you, malysh. Answer it.",
        "[dry] Your helper won't cross without your word.",
      },
      claude_compacted = {
        "[dry] It's dropping what it doesn't need. Limbo taught me that too.",
        "[amused] Lighter now. Good, the heavy ones never make it out.",
      },
      claude_wrapped = {
        "[satisfied] Long fight, it came back in one piece. Look it over.",
        "[warm] Done. Not bad, for something I didn't summon myself.",
      },
    },
  },
  -- Scarlet Witch, as Marvel Rivals plays her: chaos magic holding a broken timestream together
  westview = {
    voice = "0dc74c8ebf83432290d6f454ff4e0db9",
    takes = {
      trial_started = {
        "[focused] Your tests are running. I've got Chaos Control steady, let's see what reality makes of them.",
        "[sultry] Run them, love. I'll just float right here and watch you work.",
      },
      trial_passed = {
        "[proud] Everything passed, Cris. Reality holds, and honestly? That's <emphasis>my</emphasis> chaos holding it.",
        "[playful] All green, love, MVP screen, and you're on it. Tonight the victory pose is in my be... [clears throat, flustered] in my lobby, I said <emphasis>lobby</emphasis>, don't make that face.",
      },
      trial_failed = {
        "[steady] Okay, they failed. The timestream wobbles, then it steadies. I've held worse together.",
        "[teasing] Even I miss a Chthonian Burst sometimes, love. Run it back with me.",
      },
      committing = {
        "[focused] I'm writing your commit, every word sealed like a Dark Seal.",
        "[smiling] Let me write this one, love. I'll sign it in scarlet, our little secret.",
      },
      committed = {
        "[tender] It's committed. One more anchor holding this reality in place.",
        "[intimate] No erasing that one, love. I wouldn't change a thing.",
      },
      pushed = {
        "[confident] Sent it through the timestream, straight to the remote.",
        "[amused] Pushed, love. Out there they'd call it a payload. [small laugh] In here we call it date night.",
        "[confident] {branch} is through the timestream, love, and there's nothing Doom can do about it.",
      },
      pr_drafting = {
        "[measured] I'm writing your pull request. Clear words, I'm keeping the chaos out of this one.",
        "[sly] I'll write the PR, love, and I'll leave out the part where you needed me.",
      },
      pr_opened = {
        "[proud] Your pull request's open. Let the whole team see the play.",
        "[playful] It's open, love, everyone's spectating. [small laugh] I don't mind an audience. Sometimes.",
        "[proud] Pull request {number} is up, love. Queue popped, let them review.",
      },
      ci_passed = {
        "[delighted] CI's green! Clean match, no respawns, I knew it.",
        "[suggestive] The pipeline's green, love, so dinner first, then I put on the red lingeri... [clears throat, flustered] the red cape. It's a skin, for the match, you know what I meant.",
      },
      ci_failed = {
        "[steady] CI broke. The pipeline broke, love, <emphasis>you</emphasis> didn't. We regroup and push again.",
        "[soothing] Come here, Cris. Tea, a blanket and me, and then we run that pipeline back.",
      },
      conflicts_cleared = {
        "[relieved] The conflicts are gone, two timelines back into one reality.",
        "[satisfied] Two branches fighting over one file, love, and I just bent them back together. Chaotic Bond.",
      },
      lesson_started = {
        "[gentle mentor] Lesson time. Even chaos magic starts with the basics, so watch closely.",
        "[sultry] Training room, love. You do <emphasis>exactly</emphasis> what I say. Mostly.",
      },
      solved = {
        "[soft laugh] You solved it, no chaos needed. That was all you.",
        "[approving] There you go, love. Good boy. [small laugh] Sorry, good job.",
      },
      solved_twice = {
        "[impressed] Two in a row, that's a double kill and I didn't even touch it.",
        "[teasing] Two clean takedowns, love. You're very good with your hands today.",
      },
      solved_thrice = {
        "[guilty smile] Three in a row? Okay, maybe I bent reality a tiny bit.",
        "[breathless] Triple, love! Tonight's victory lap has no rules, no cloth... [clears throat, flustered] no cooldowns! I was going to say no <emphasis>cooldowns</emphasis>.",
      },
      solve_failed = {
        "[patient] That one missed. Every Burst misses sometimes, so again.",
        "[warm, slow] Not quite, love. Again, slower this time, and let me guide your hands.",
      },
      hint = {
        "[conspiratorial] You bought a hint, Cris, a little whisper from the Darkhold. Right there.",
        "[low] Here's your hint, love. <whisper>A little lower.</whisper> There.",
      },
      lesson_done = {
        "[content] And that's the lesson, Cris. Good match. Same time tomorrow?",
        "[sultry] Lesson's over, love, the after party's in our bedroo... [clears throat, flustered] in the lobby, it's a custom match, and you'll behave.",
      },
      boss_appeared = {
        "[tense] New branch, and there's Doom 2099 eyeing the timestream. He'll have to go through my chaos first.",
        "[jealous] Doom's looking at you, love. [break] Nobody puts a hex on you but <emphasis>me</emphasis>.",
      },
      boss_felled = {
        "[fierce, then calm] Doom's down, Cris, and every heart's mended. Pure chaos.",
        "[breathless] The perfect hex, love. Your hearts are full and mine's still racing.",
        "[fierce, then calm] {boss} is down, Cris. Nobody touches what's <emphasis>ours</emphasis>.",
      },
      title_shown = {
        "[commanding] The timestream is cracking, and chaos magic is the only thing holding it. Today, that's me.",
        "[intimate] My stage tonight, love. One viewer, and a very red costume.",
      },
      morning = {
        "[sunny] Good morning, Cris. Coffee first, and then we queue up.",
        "[sleepy, flirty] Morning, love. You look good in my sheets, you know. Coffee, or five more minutes?",
        "[sunny] Happy {weekday}, love. Coffee's on, then we queue up.",
      },
      region_arrived = {
        "[confident] You picked the Scarlet Witch, Cris. Chaos magic, at your command. For today.",
        "[playful] You chose me, love, Wanda Maximoff, main pick. [break] Don't you <emphasis>dare</emphasis> swap me out.",
      },
      traveled = {
        "[gentle] New repo, new map. Yggsgard, Tokyo 2099, doesn't matter, just hold my hand.",
        "[amused] Switching repos, love? New map, new skin. You'll like this one.",
      },
      resting = {
        "[soft] Between matches, then. I'll float here a while.",
        "[low] Taking a break, love? A long one? Long enough to take you upsta... [clears throat, flustered] to take a walk outside, because fresh air is good for you.",
      },
      woke = {
        "[tender] There you are, Cris. I held the timestream still for you.",
        "[teasing] You're back, love. I watched you sleep and had some very unholy thou... thoughts about lunch. Lunch, Cris.",
      },
      expedition = {
        "[hushed] Mystic Projection. Nobody sees us, nobody hears us.",
        "[whisper] Quiet now, love. <whisper>Just you and me, and no spectators.</whisper>",
      },
      map_opened = {
        "[focused] I know every point and every flank here, and where they'll come from.",
        "[sly] Every route on this map ends at the same place, love. <emphasis>My room.</emphasis> I like that one best.",
      },
      bestiary_opened = {
        "[proud] Everyone Doom ever sent through the timestream, and I erased them all.",
        "[possessive] Every villain who ever wanted you, love. Reality Erasure, all of them.",
      },
      chronicle_opened = {
        "[nostalgic] Our chronicle... every match we've won together. I'd replay them all.",
        "[smiling] Every night, love, even the ones nobody could stream, like the one on the kitchen coun... the cooking stream. Lovely stream.",
      },
      message_written = {
        "[sweet] You left a message on the floor, like a ping for the team.",
        "[playful] You left a note, love. Mine says come upstairs, I'm not wearing any... [clears throat, flustered] any shoes. The floor's cold.",
      },
      claude_asked = {
        "[focused] I'll review your PR myself. Chaos reads everything, nothing slips past me.",
        "[amused] Let me look at it, love. I want this play to hit <emphasis>just</emphasis> right.",
      },
      claude_summoned = {
        "[warm] A new co-star joins the show. Let's make it a good episode.",
        "[playful] Someone new on set, love. Let's see what they can do.",
      },
      claude_waiting = {
        "[gentle] Your co-star is waiting for your direction.",
        "[amused] It's paused the scene for you. Go on.",
      },
      claude_compacted = {
        "[soft] It's rewriting its memories. I know how that goes.",
        "[calm] A quick edit to the reel. The story holds.",
      },
      claude_wrapped = {
        "[proud] That's a wrap on a long episode. Watch it with me.",
        "[warm] Done. Every scene in its place, love.",
      },
    },
  },
  -- Ada
  separate_ways = {
    voice = "a211b99d46894b6ca652f6ff2cee84f1",
    takes = {
      trial_started = {
        "[cool] Tests are running. Let's see who's been lying to us.",
        "[teasing] Go ahead and run them, handsome. Don't hold your breath.",
      },
      trial_passed = {
        "[dry] All green, Cris. I told Luis you'd manage. He owes me ten pesetas.",
        "[flirting] Clean run, handsome. Maybe I'll stay the night and let you unzip this dress... [clears throat, smooth] let you buy me dinner somewhere nice.",
      },
      trial_failed = {
        "[unbothered] They failed. Lucky for you, I always have a plan B.",
        "[mock pout] Failing already, handsome? I expected more from you, Cris.",
      },
      committing = {
        "[low] I'm writing your commit. Watch the door, I don't like witnesses.",
        "[sly] Let me sign this one for you, handsome. I'm good with signatures. Other people's, mostly.",
      },
      committed = {
        "[crisp] It's in. In and out, no witnesses.",
        "[satisfied] Committed, handsome. Now I've got something on you, and I <emphasis>will</emphasis> collect.",
      },
      pushed = {
        "[vanishing] It's on the remote, and I was never here.",
        "[playful] Pushed, handsome. Smooth exit. I'm good at those.",
        "[playful] {branch} slipped out clean, handsome. Wonder where you learned that.",
      },
      pr_drafting = {
        "[businesslike] I'm drafting your PR. Wesker likes them short, and so do I.",
        "[smirk] I'll write the pull request, handsome, and leave out the part where you begged.",
      },
      pr_opened = {
        "[cool] Your pull request's open. Let's see who bites first.",
        "[sultry] It's open, handsome. Let them stare, I already know how it ends.",
        "[cool] Pull request {number}. Let's see who bites first.",
      },
      ci_passed = {
        "[pleased] CI's green. Smooth. Almost as smooth as me.",
        "[low] Pipeline's green, handsome. Business first, then you, me and that hotel be... [clears throat, smooth] that hotel bar, for a strictly professional martini.",
      },
      ci_failed = {
        "[sharp] CI caught it. Sloppy. That's not like you.",
        "[teasing] CI caught you, handsome. I never get caught, Cris. Unless I <emphasis>want</emphasis> to be.",
      },
      conflicts_cleared = {
        "[dismissive] Conflicts handled. Nobody plays my part but <emphasis>me</emphasis>.",
        "[cool] Two branches and one exit, handsome. I took the better one for you.",
      },
      lesson_started = {
        "[crisp] Lesson time. Pay attention, I don't repeat myself.",
        "[commanding] We start now, handsome. Hands where I can see them.",
      },
      solved = {
        "[dry praise] You got it. Leon takes three tries on that one.",
        "[low] Nicely done, handsome. Keep that up and I might let you catch me.",
      },
      solved_twice = {
        "[mild surprise] Two in a row? You're full of surprises.",
        "[amused] That's two, handsome. I like you confident. [break] And a little nervous.",
      },
      solved_thrice = {
        "[warning smile] Three in a row. Careful, I could get used to this.",
        "[slow] Three, handsome. You win a prize. It's red, and it unzips in the back... it's a red envelope. With intel. Don't get ideas.",
      },
      solve_failed = {
        "[light] Missed. It happens to the best, just don't make it a habit.",
        "[teasing] Wrong, handsome. Try harder, I don't come cheap.",
      },
      hint = {
        "[conspiratorial] You bought a hint, Cris, so now you owe me one. Look behind the obvious.",
        "[whispering] Here's your hint, handsome. <whisper>Follow the grappling line.</whisper> It ends where I am.",
      },
      lesson_done = {
        "[detached] That's it for today, Cris. Same time tomorrow, if I feel like it.",
        "[leaving] Class is over, handsome. Next lesson's private, so bring nothing and wear noth... wear something dark. Night mission.",
      },
      boss_appeared = {
        "[irritated] New branch, and Pesanta's already in my scene. Big, ugly, and in my way. Stay out of my line of fire.",
        "[dry] Pesanta wants a piece of you, handsome? He can get in line. I was here <emphasis>first</emphasis>.",
      },
      boss_felled = {
        "[businesslike] Pesanta's down, Cris, every heart mended. I keep the amber, you keep the credit.",
        "[satisfied] Boss is down, handsome. You're out of breath. It suits you.",
        "[satisfied] {boss} is down, handsome. I keep the amber, you keep the credit.",
      },
      title_shown = {
        "[smooth] Separate Ways. Different paths, same ending, and me one step ahead.",
        "[sultry] We split up, handsome. We always end up in the same room anyway.",
      },
      morning = {
        "[aloof] Up this early, Cris? You must like me.",
        "[teasing] Morning, handsome. You were up before I left. I noticed.",
        "[teasing] {weekday} already, handsome. You were up before me. I noticed.",
      },
      region_arrived = {
        "[mysterious] You picked Separate Ways, Cris. Ada Wong. Today, I work for you.",
        "[low] You chose me, handsome. Good choice. Now do exactly as I say.",
      },
      traveled = {
        "[cool] Another repo. Don't look so surprised to find me there.",
        "[amused] Switching repos, handsome? I know every dark corner here. Want the tour?",
      },
      resting = {
        "[relaxed] Take a break. I'll keep watch.",
        "[low] Lie back, handsome, I'll get on top of... [clears throat, smooth] of the situation. I'll keep watch.",
      },
      woke = {
        "[dry] Back at it, Cris? Don't make napping a habit.",
        "[smirk] You're back, handsome. I watched you sleep thinking about what I'd do to you... to your code. Reviews. <emphasis>Code</emphasis> reviews.",
      },
      expedition = {
        "[clipped] Radio silence. Quick and clean.",
        "[whisper] Radio off, handsome. <whisper>Nobody hears what happens next.</whisper>",
      },
      map_opened = {
        "[confident] I already know three ways out of here.",
        "[sly] Three ways out on this map, handsome, and one way into my room.",
      },
      bestiary_opened = {
        "[cool] Every villain who ever got in our way. Short list.",
        "[dry] Every man who tried to pin me down, handsome. Only <emphasis>one</emphasis> managed.",
      },
      chronicle_opened = {
        "[guarded] Every job we've pulled. Not bad for strangers.",
        "[low] Every night together on paper, handsome. The real version's classified, especially that night in Madri... the Madrid file. Classified.",
      },
      message_written = {
        "[cool] A message on the floor. Unsigned, I hope.",
        "[sultry] You left a note, handsome. I'll leave mine in lipstick, on your neck. [clears throat, smooth] On your mirror, handsome. Where else?",
      },
      claude_asked = {
        "[clipped] I'll review it. I read files for a living, don't ask whose.",
        "[teasing] Let me look at your PR, handsome. Relax, you're still my favorite asset.",
      },
      claude_summoned = {
        "[teasing] A new asset, handsome. Don't let it steal my spot.",
        "[cool] Backup's in. I'll be watching it.",
      },
      claude_waiting = {
        "[clipped] It needs your clearance. Give it.",
        "[teasing] It's waiting on you. I know the feeling.",
      },
      claude_compacted = {
        "[cool] Shredding the old files. Smart move.",
        "[clipped] Trimming the dossier. Only what matters stays.",
      },
      claude_wrapped = {
        "[cool] Job's done. Check the work before you trust it.",
        "[teasing] Long job. You still owe me dinner.",
      },
    },
  },
  -- Shadowheart
  moonrise_towers = {
    voice = "9c23004e059f43c0bca8cbbdfa0a0d3a",
    takes = {
      trial_started = {
        "[dry prayer] Your tests are running. Selûne, now would be a lovely time to help.",
        "[sardonic] Go on, run them. If something breaks, I'll heal it. Grudgingly.",
      },
      trial_passed = {
        "[grudging] They all passed, Cris. I'll admit it, <emphasis>once</emphasis>. Don't let it go to your head.",
        "[warm, low] All green. Selûne smiles on you, and I might too, later, without the robe... [clears throat, prim] without the sarcasm, is what I meant, and you know it.",
      },
      trial_failed = {
        "[sighing] Of course they failed. Sit down and let me see the wound.",
        "[sly] Take off the armor and sit, Cris. Let me see where it hurts.",
      },
      committing = {
        "[dry] I'm writing your commit. Unlike Shar's secrets, this one we actually keep.",
        "[teasing] Some vows get spoken in temples. This one I'm writing in a tent.",
      },
      committed = {
        "[sardonic] There, committed. More loyal than some clerics I could name.",
        "[soft] It's committed. Loyal to the end, like you. Don't make that face.",
      },
      pushed = {
        "[gentle] It's out there now. May the moonlight find it a path.",
        "[dry] Pushed. The moon's out. Walk with me, if you must.",
        "[dry] {branch} is on its way. May the moonlight find it a path. Or not, it'll be fine.",
      },
      pr_drafting = {
        "[wry] I'm drafting your pull request. Let's hope the reviewers are feeling merciful.",
        "[low] Mercy is rather my specialty. Let's hope the reviewers share it.",
      },
      pr_opened = {
        "[dry] It's open. Let them judge, I already have. It's good. Don't quote me.",
        "[sly] They'll inspect every inch of it. I already did. <emphasis>Thoroughly.</emphasis>",
        "[dry] Pull request {number}. It's good. I'll deny ever saying that.",
      },
      ci_passed = {
        "[grudging] CI passed? By the moonlight, you actually did it.",
        "[low] Pipeline's green. Come to my tent and I'll take off the... [clears throat, prim] your armor, to check for wounds, purely as your healer.",
      },
      ci_failed = {
        "[weary] CI failed. Another curse, and we've broken worse than a pipeline.",
        "[dry] The pipeline broke, Cris. That calls for punishment. Extra prayers, probably.",
      },
      conflicts_cleared = {
        "[satisfied] Conflicts settled. Shar and Selûne never managed that much.",
        "[smirk] Dark and light, tangled together and finally at peace. Fancy that.",
      },
      lesson_started = {
        "[stern] Lesson time. Pay attention, I'm not repeating myself to a goblin.",
        "[strict] We start now. Every mistake earns a mark, and yes, I'm counting.",
      },
      solved = {
        "[grudging] Hm. That's actually right.",
        "[low] You solved it. I'm... almost proud. Don't push it.",
      },
      solved_twice = {
        "[suspicious] Two in a row. Trying to impress me? [break] It's working. A little.",
        "[amused] Twice now. Careful, I do reward devotion.",
      },
      solved_thrice = {
        "[exasperated smile] Three in a row. Fine, you win. Happy now?",
        "[low] Three, Cris. You've earned a blessing, so kneel. [break] <emphasis>Not</emphasis> like that. [clears throat, prim] Like a cleric, head bowed. Honestly, what is wrong with you.",
      },
      solve_failed = {
        "[wincing] That one stung. Hold still, I'll heal it, then you try again.",
        "[dry] Wrong. Shar would have you whipped for that. I'll just make you wait.",
      },
      hint = {
        "[conspiratorial] You bought a hint. Don't tell Lae'zel I helped. There.",
        "[whispered] <whisper>Gently.</whisper> Right there. You always did need guidance in the dark.",
      },
      lesson_done = {
        "[soft, grudging] That's the lesson, Cris. You did well. Don't make me say it twice.",
        "[low] Lesson's over, and Astarion's out hunting. The tent's ours, we could finally... [clears throat, prim] get some reading done. Scripture, what else.",
      },
      boss_appeared = {
        "[tense] A new branch, and Ketheric Thorm's already at the gate. Of course he wants the spotlight. Stay behind me.",
        "[cold] Ketheric's after you now. He'll die trying to touch what's <emphasis>mine</emphasis>.",
      },
      boss_felled = {
        "[tired, wry] Ketheric's dead, Cris, and every heart's mended. I wasn't in the mood to heal you again anyway.",
        "[dry, soft] It's dead and you're bleeding. Again. [break] Come here, and don't make it weird.",
        "[tired, wry] {boss} is dead. And you're bleeding again, naturally. Come here.",
      },
      title_shown = {
        "[ominous] Moonrise Towers. Leave the light behind, you won't need it.",
        "[low] The dark isn't so frightening here. Not with me in it.",
      },
      morning = {
        "[dry, caring] Morning, Cris. You look terrible. Come here.",
        "[smirk] Up already? You were very devoted last night. To your prayers. Naturally.",
        "[dry, caring] {weekday} morning, and you look terrible. Come here.",
      },
      region_arrived = {
        "[guarded] Moonrise Towers, then. Shadowheart. Cleric, skeptic, and apparently yours.",
        "[sardonic] You picked me again, Cris. One day you'll admit why.",
      },
      traveled = {
        "[alert] Another repo. Keep your weapon close, and me closer.",
        "[sly] Moving camp? I hope you packed the good bedroll.",
      },
      resting = {
        "[soft] Long rest. Sit by the fire.",
        "[low] Lie down. I'll tend every wound with my lips... [clears throat, prim] with Healing Word. It's a spell.",
      },
      woke = {
        "[gentle] You're back. You were mumbling about owlbears.",
        "[amused] Back at it? I was enjoying the view of your... [clears throat, prim] of the moon through the tent flap. It's a lovely moon, isn't it?",
      },
      expedition = {
        "[hushed] Quiet now. Even Shar would approve of this much silence.",
        "[whisper] We're heading out. <whisper>The night belongs to us.</whisper>",
      },
      map_opened = {
        "[knowing] Moonrise is a maze, but I know its darkest corners.",
        "[low] I know every dark corner on this map. Every <emphasis>single</emphasis> one.",
      },
      bestiary_opened = {
        "[proud] Everything we've put down, and I healed you through all of it.",
        "[dry] Every monster we've faced. None of them had your <emphasis>stamina</emphasis>.",
      },
      chronicle_opened = {
        "[dry, soft] Every night under the moon with you... and you snored through most of them.",
        "[teasing] Some nights I'd confess. The one by the river I'd only confess wearing noth... [clears throat, prim] Never. That one, never.",
      },
      message_written = {
        "[wry] A helpful message, for once. Not like Astarion's.",
        "[sly] Mine says try praying, on your knees, in my tent... [clears throat, prim] in the temple, which is a perfectly normal place to pray.",
      },
      claude_asked = {
        "[firm] I'll review it myself. Not with Shar's eyes. Never again.",
        "[amused] Don't sulk while I read it. You're still the only one I confess to.",
      },
      claude_summoned = {
        "[wary] You called for help. Let's see if it earns your trust.",
        "[soft] Another companion at camp. I'll keep watch.",
      },
      claude_waiting = {
        "[firm] It's asking your leave. Better than most, honestly.",
        "[soft] It waits for you. Don't keep it in the dark.",
      },
      claude_compacted = {
        "[quiet] It's letting go of what it doesn't need. I know that one well.",
        "[calm] Lighter now. The path is still clear.",
      },
      claude_wrapped = {
        "[relieved] Long work, finished. Look it over before you rest.",
        "[soft] It's done. And you're still here, which is what I care about.",
      },
    },
  },
  -- Psylocke, played as Kwannon
  danger_room = {
    voice = "fb89e1ed27b6409da8648554f15ae8fb",
    takes = {
      trial_started = {
        "[quiet, precise] The tests run. A ninja waits without moving. Hai.",
        "[low, amused] You're thinking about me again, anata. Focus on your tests. [break] Later.",
      },
      trial_passed = {
        "[calm pride] All of them pass, Cris. Yoshi. One draw, one cut.",
        "[low] All green, anata. I've seen how you want to celebrate, in my bed... [clears throat, composed] with green tea, hai, very calming.",
      },
      trial_failed = {
        "[composed] They failed. A blade dulls, so you sharpen it and draw again.",
        "[teasing] Your mind wandered, anata. I know exactly where it went. Flattering.",
      },
      committing = {
        "[crisp] I write your commit in few words. The Hand never left notes.",
        "[sly] And no, anata, that thought does not go in the message.",
      },
      committed = {
        "[cool] It is committed. Sheathe the katana.",
        "[low] Done, anata. I felt how proud you were of that one.",
      },
      pushed = {
        "[precise] Sent. One draw, one cut, and it is on the remote.",
        "[purring] Pushed, anata. Clean, fast, deep. My <emphasis>favorite</emphasis> kind of strike.",
        "[precise] {branch} has left, anata. One draw, one cut.",
      },
      pr_drafting = {
        "[dry] I am drafting your pull request, short as a death poem.",
        "[amused] I could tell them what you were really thinking, anata. I won't.",
      },
      pr_opened = {
        "[knowing] It is open. I already read the reviewers' minds. They will approve.",
        "[sly] Everyone sees your work now, anata. Only <emphasis>I</emphasis> see inside your head.",
        "[knowing] Pull request {number}. I read the reviewers already. They'll approve.",
      },
      ci_passed = {
        "[pleased] The pipeline is clean. Sugoi.",
        "[low] Green, anata, so tonight the kimono comes off... [clears throat, composed] comes out of the closet, because we are going to a festival, anata.",
      },
      ci_failed = {
        "[calm] CI failed. Breathe, Cris. We find the weak point, and we cut there.",
        "[teasing] You're tense, anata, I can feel it from here. I know where to press. Shiatsu.",
      },
      conflicts_cleared = {
        "[cool] The conflicts are cut away. Two blades, one edge.",
        "[smirk] I slipped into both branches' heads, anata, and made them agree.",
      },
      lesson_started = {
        "[sensei] Bow, then begin. I will know if your mind wanders.",
        "[strict] Eyes on the blade, anata. [break] Not on me.",
      },
      solved = {
        "[curt] A clean cut.",
        "[soft] You solved it, anata. Keep that focus and I will reward it.",
      },
      solved_twice = {
        "[approving] Twice now. Yoshi, your blade is sharp today.",
        "[amused] You're showing off for me, anata. I can hear it.",
      },
      solved_thrice = {
        "[rare warmth] Three in a row. Even the masters of the Hand would bow to that.",
        "[low] Three, anata. I've seen the reward you want. Hai, all of it, tonight, in bed... [clears throat, composed] in the dojo, for sparring, fully clothed, as is proper.",
      },
      solve_failed = {
        "[patient] Missed. Again. A hundred cuts, then a thousand.",
        "[low] Close, anata. Submit again. <slow>Slowly.</slow>",
      },
      hint = {
        "[quiet] You bought a hint, Cris. Let me into your mind a moment. There.",
        "[whispering] <whisper>Let me in, anata.</whisper> [break] Look there.",
      },
      lesson_done = {
        "[satisfied] The lesson is over, Cris. Good form. Tomorrow we sharpen it.",
        "[sly] Very good form, anata. Show me that form tonight on the futon... [clears throat, composed] on the tatami, for katas, of course.",
      },
      boss_appeared = {
        "[cold] A new branch, and Mister Sinister already stands in it. He made me a weapon once. Never again.",
        "[contempt] Sinister wants inside your head, anata. That privilege is <emphasis>mine</emphasis>.",
      },
      boss_felled = {
        "[cool triumph] Sinister falls, Cris, every heart mended. The psychic katana never misses.",
        "[breathless] It is over, anata. Your pulse is racing. Lovely.",
        "[cool triumph] {boss} falls, anata. The psychic katana never misses.",
      },
      title_shown = {
        "[elegant] The Danger Room. Draw your blade.",
        "[low] Tonight the only danger here is <emphasis>me</emphasis>, anata.",
      },
      morning = {
        "[quiet] Ohayou, Cris. Your mind is clear this morning. That is rare.",
        "[teasing] Ohayou, anata. Your thoughts are loud today. And rather naughty.",
        "[quiet] Ohayou, anata. {weekday}, and your mind is clear. Rare.",
      },
      region_arrived = {
        "[formal] You chose the Danger Room. Kwannon, Psylocke. Mind the lasers.",
        "[sly] You picked me, anata. I know. I put the idea there myself.",
      },
      traveled = {
        "[calm] Another repo. I have already read every mind in it.",
        "[amused] Everyone here is boring, anata. Except <emphasis>you</emphasis>.",
      },
      resting = {
        "[gentle] Close your eyes. Let your mind rest a while.",
        "[low] Eyes closed, anata. In your head I'm untying my sash... [clears throat, composed] my sandals, the training ones, nothing more.",
      },
      woke = {
        "[soft] You're back, Cris. You rested well. I made sure of it.",
        "[smirk] You dreamt of me, anata. I was there. You were very... [clears throat, composed] very polite, such a gentleman.",
      },
      expedition = {
        "[serene] Silence now, like a shadow on the roof.",
        "[whisper] We go out, anata. <whisper>I'll speak straight into your head.</whisper>",
      },
      map_opened = {
        "[tactical] Every exit, every blind spot. I see them all.",
        "[sly] So many blind spots, anata. Perfect places to corner you.",
      },
      bestiary_opened = {
        "[cool] Every enemy we cut down. None of them saw the blade.",
        "[dry] Every mind I've broken, anata. Yours I would rather <emphasis>bend</emphasis>.",
      },
      chronicle_opened = {
        "[fond] Every session and every scar. All of it was worth it.",
        "[low] Every night we shared, anata, and I felt them from both sides. Twice the pleasure... [clears throat, composed] twice the training, double sessions, hai, that is what I meant.",
      },
      message_written = {
        "[dry] A ninja leaves no message. You may.",
        "[teasing] Mine is already in your head, anata. It says my room, tonight, noth... it says nothing. Ninjas leave no notes.",
      },
      claude_asked = {
        "[crisp] I will read it. My mind sees what yours missed.",
        "[amused] Your code is open to me, anata. Your mind is far more interesting.",
      },
      claude_summoned = {
        "[crisp] A new partner enters the room. I will measure it.",
        "[amused] You brought help, anata. It had better be fast.",
      },
      claude_waiting = {
        "[crisp] It waits for your word. Give it.",
        "[calm] It will not strike without you. Answer it.",
      },
      claude_compacted = {
        "[calm] It clears its mind. Discipline.",
        "[crisp] Focus restored. The session continues.",
      },
      claude_wrapped = {
        "[satisfied] The exercise is over. Review it with me.",
        "[amused] Long session. You both survived, anata.",
      },
    },
  },
  -- Triss, cast with Shadowheart's voice: a Dryleaf brawler, cocky with bugs, soft with him
  limgrave = {
    voice = "9c23004e059f43c0bca8cbbdfa0a0d3a",
    takes = {
      trial_started = {
        "[cocky, cracking knuckles] Tests are running. Visions of red? Nah. Let 'em come.",
        "[soft] Summon sign's down, Tarnished. Touch it and I'll come punching.",
        "[blunt] Tests are up. Footwork ready, Dane would be proud.",
      },
      trial_passed = {
        "[smug] Ha! All green, Cris. One punch and they all went down. Told you.",
        "[low] All green, Tarnished. I'll light the grace, you take off my armor... [clears throat, blunt] your armor, yours, so you can rest. Jeez.",
        "[soft] Every one of them down, Tarnished, and you didn't even flinch. I saw.",
      },
      trial_failed = {
        "[blunt] Red? Weak. Hold still, I'm punching them again.",
        "[soft] Hey. It hit you first, Tarnished. I'll hit back for both of us.",
        "[fierce] Red means it's still standing. Dryleaf Seal, and it won't be.",
      },
      committing = {
        "[blunt] I'm writing your commit, short like a jab.",
        "[gentle] Your words, Tarnished. I just keep the rhythm.",
        "[cocky] One commit, one jab. Watch the form.",
      },
      committed = {
        "[satisfied] Committed and locked in tighter than my guard.",
        "[soft] Committed, Tarnished. I'm proud of you. Don't go spreading that around.",
        "[smug] Didn't expect commit. Should have, Tarnished, you never miss.",
      },
      pushed = {
        "[fierce] Straight jab, no windup, and it's on the remote.",
        "[low] Torrent's waiting, Tarnished. Ride well, and come back to me.",
        "[fierce] {branch} is out, Tarnished. Clean hit, I felt it land from here.",
      },
      pr_drafting = {
        "[blunt] Writing your pull request, no fluff. Fluff gets punched.",
        "[dry] Liar ahead. Treasure ahead. [break] Me, ahead. That's your PR, Tarnished.",
        "[blunt] Drafting it now. Short, clean, nothing to dodge.",
      },
      pr_opened = {
        "[cocky] It's open. Any reviewer wants a fight, they fight me.",
        "[soft] Let them judge it, Tarnished. I already like it. I like you <emphasis>more</emphasis>.",
        "[cocky] Pull request {number}'s open. Reviewers, line up. One at a time.",
        "[low] It's open, Tarnished. You set them up, I'll finish them. I always finish.",
      },
      ci_passed = {
        "[laughing] CI passed! That pipeline never stood a chance.",
        "[low] Great runes restored, Tarnished. Now the cave... [clears throat, blunt] the grace, we sit at the grace like normal people.",
        "[cocky] Pipeline's down, CI's green. Next fog gate.",
      },
      ci_failed = {
        "[fierce] CI failed? Be wary of pipeline. Dryleaf Seal, then fists.",
        "[gentle] Your flasks are empty, Tarnished. Come here, I'll refill them.",
        "[soft] It knocked us down, Tarnished. Back to the grace, then right back in.",
      },
      conflicts_cleared = {
        "[smug] Two heads, therefore knock together. Conflicts gone.",
        "[soft] The fog lifted, Tarnished. Two paths and one road. Ours.",
        "[laughing] Dryleaf Whirlwind, both sides at once. They never saw it coming.",
      },
      lesson_started = {
        "[blunt] First off, stance. Then, fists.",
        "[gentle] I go hard on the code, Tarnished. Easy on you.",
        "[cocky] Guard up, Tarnished. Today we hit the basics until the basics hit back.",
      },
      solved = {
        "[cocky] Praise the <emphasis>fist</emphasis>!",
        "[soft] That was all you, Tarnished. I just watched. Proudly.",
        "[smug] Knocked flat. Next.",
      },
      solved_twice = {
        "[grinning] Two in a row? That's a <emphasis>combo</emphasis>.",
        "[low] Your footwork's getting good, Tarnished. Dane would notice.",
        "[cocky] Two clean hits. Keep the rhythm, don't drop your guard.",
      },
      solved_thrice = {
        "[laughing] Three in a row! Not maidenless <emphasis>anymore</emphasis>!",
        "[low] Three, Tarnished. You've earned a maiden. The cave, then... [clears throat, blunt] the treasure in the cave, what did you think I meant?",
        "[soft] Three, Tarnished. Look at you go. I'm keeping score, and you're winning.",
      },
      solve_failed = {
        "[blunt] Didn't expect hole, huh? Get up, swing again.",
        "[gentle] Hey. Breathe, Tarnished. I'm right here. Again.",
        "[fierce] It dodged. Fine. Dane's Footwork, around it, again.",
      },
      hint = {
        "[smug] Fine, you paid. I point, you punch. There.",
        "[whispering] <whisper>Try finger, but hole.</whisper> [break] No. Look there, Tarnished.",
        "[blunt] One hint. Be wary of edge case. That's all you get.",
      },
      lesson_done = {
        "[satisfied] Good fight, Cris. Rest here.",
        "[low] The grace is warm, Tarnished, and I'm not wearing any... [clears throat, blunt] talismans, I'm not wearing any talismans, it's a build thing.",
        "[low] Lesson's done, Tarnished. Unwrap my hands, then the rest of my... [clears throat, blunt] my hands. Just the hands. The wraps are tight, okay?",
      },
      boss_appeared = {
        "[cocky] New branch, and Margit's already yelling foul Tarnished at it. Time for fist.",
        "[soft, then fierce] Stay behind me, Tarnished. [break] Margit. You picked the <emphasis>wrong</emphasis> Tarnished.",
        "[fierce] Fog gate's up. I go first, you watch my back.",
      },
      boss_felled = {
        "[smug] Margit's down, Cris, every heart mended. Great enemy felled, by fist.",
        "[soft] Great enemy felled, Tarnished. You okay? Let me see your hands.",
        "[smug] {boss} went down in one combo. Great enemy felled.",
      },
      title_shown = {
        "[cocky] Elden Ring. I'm Triss, I punch things, and you made me for this.",
        "[soft] You made me, Tarnished. Every slider. You took your time, and I'm glad you did.",
        "[smug] The Lands Between. My stage. You get the best seat.",
      },
      morning = {
        "[blunt] Morning, Cris. Knuckles are wrapped, let's go hit some bugs.",
        "[soft] You kept me up past the Roundtable curfew, Tarnished. Worth it.",
        "[blunt] {weekday} morning, Tarnished. Knuckles wrapped. Let's go.",
      },
      region_arrived = {
        "[cocky] Limgrave, Cris. I'm Triss, Dryleaf Arts, and we hit hard from the start.",
        "[dry] Triss. Your character, Tarnished. You control me. [break] For now.",
        "[soft] First grace of the day, Tarnished. I saved you a spot by the fire.",
      },
      traveled = {
        "[blunt] New repo? Fort, night. Let's see who needs punching.",
        "[gentle] New bedroll, same Tarnished. Stay close.",
        "[cocky] Fresh ground. Let's see what lives here and how fast it falls.",
      },
      resting = {
        "[calm] Rest at grace. I'll keep my fists up.",
        "[low] Sit. Closer. Take it off, the fire's warm... [clears throat, blunt] your helm, I meant just the helm.",
        "[low] Rest, Tarnished. Nothing gets past me tonight. [break] Except you. <emphasis>You</emphasis> can get past me.",
      },
      woke = {
        "[gentle] You're back, Cris. Flasks refilled, and the blanket stayed on you. I checked.",
        "[low] I watched you sleep and wanted to climb on top of you... [clears throat, blunt] on Torrent, to go farm runes, shut up.",
        "[cocky] Finally. I almost went to punch Margit without you.",
      },
      expedition = {
        "[hushed] Quiet. Footwork only.",
        "[whisper] Heading out, Tarnished. <whisper>Nobody invades tonight but you.</whisper>",
        "[blunt] Out on the road. No talking, just hitting.",
      },
      map_opened = {
        "[cocky] Hidden path ahead, and behind it, something I get to punch.",
        "[low] I marked a cave nearby, Tarnished. Very private.",
        "[blunt] Map's open. Point at something, I'll go punch it.",
      },
      bestiary_opened = {
        "[smug] Everyone I ever knocked out. Behold, list!",
        "[soft] I was rough with every one of them, Tarnished. Never with <emphasis>you</emphasis>.",
        "[laughing] Look at that list. Behold, bruises! Theirs, not mine.",
      },
      chronicle_opened = {
        "[quiet] Every night at grace, with you.",
        "[low] Every grace we rested at, Tarnished. At some we barely rested, you had me against the... [clears throat, blunt] against the odds, really hard bosses, you remember.",
        "[soft] Every day we fought, Tarnished. I'd do all of them again.",
      },
      message_written = {
        "[smug] Good message. Mine says bug ahead, therefore fist. Appraised. By me.",
        "[dry] Mine says try kissing, but tongue. [clears throat, blunt] Someone else wrote it.",
        "[cocky] Praise the fist. Rated it myself, five out of five.",
      },
      claude_asked = {
        "[blunt] Weakness ahead. I always find it.",
        "[soft] Ask it anything, Tarnished. I'll stand right here while it answers.",
        "[cocky] Ask away. If it's wrong, I'll know, and so will it.",
      },
      claude_summoned = {
        "[cocky] Summoned a spirit, Tarnished? Fine, it can watch me work.",
        "[blunt] Backup. Good, more bugs to punch.",
        "[soft] More hands, Tarnished. Good. You shouldn't carry it alone.",
      },
      claude_waiting = {
        "[blunt] It's waiting on you. Tell it what to hit.",
        "[soft] It won't move without you. Neither would <emphasis>I</emphasis>.",
        "[cocky] It's standing there with its guard down. Give it an order.",
      },
      claude_compacted = {
        "[blunt] It's taking a swig of estus. Fair.",
        "[cocky] Lighter, faster. Like a good brawler.",
        "[smug] Dropped the extra weight. Now it can keep up with me.",
      },
      claude_wrapped = {
        "[satisfied] Long brawl, all done. Check the damage.",
        "[soft] It's over. Come rest a minute, Tarnished.",
        "[cocky] Fight's over. It held up. Barely, but it held.",
      },
    },
  },
  -- Jill
  raccoon_city = {
    voice = "8c2ead349a024794af1381200adbd5d9",
    takes = {
      trial_started = {
        "[focused] Your tests are running. Here comes the clock tower bell.",
        "[dry] Hands where I can see them, rookie, the tests are running.",
        "[dry] Tests are running, rookie. Don't touch anything. Especially that.",
        "[sly] Clock's ticking, rookie. I do my best work under pressure. Ask Nemesis.",
      },
      trial_passed = {
        "[relieved] All green, Cris. Bomb defused.",
        "[low] Every test passed, rookie. Master of unlocking, remember? Tonight I unlock your be... [clears throat, deadpan] your potential, your career potential, rookie.",
        "[dry] All green. Try to look like you expected that, rookie.",
        "[pleased] Every test standing. I'd say I'm impressed, but <emphasis>I</emphasis> trained you.",
      },
      trial_failed = {
        "[determined] Another locked door. Good thing I brought the lockpick.",
        "[teasing] You're jammed, rookie. Relax, I know a few tricks.",
        "[dry] Red. Of course it's red. It's Raccoon City.",
        "[teasing] Failed, rookie? Relax. I've unlocked tougher things than this. [break] Mostly.",
      },
      committing = {
        "[urgent] I'm typing your commit. Cover me at the typewriter.",
        "[dry] Don't distract me while I write it, rookie. [break] Okay, a little.",
        "[focused] Typing your commit. One ribbon, no typos.",
        "[low] Shh, rookie. I'm writing. You can watch me if you... [clears throat, deadpan] if you take notes, for training purposes, it's in the manual.",
      },
      committed = {
        "[satisfied] Saved, and no ink ribbon wasted.",
        "[smirk] Committed, rookie. Cuffs on. Figuratively.",
        "[dry] Committed. Put it in the diary, Barry will want to read it.",
        "[sly] Saved, rookie. I do like a man who <emphasis>saves</emphasis> his progress.",
      },
      pushed = {
        "[brisk] It's headed for the extraction point.",
        "[low] Extraction's in ten, rookie. Plenty of time.",
        "[brisk] {branch} is headed for extraction, rookie.",
        "[brisk] Pushed. Nobody gets left behind.",
        "[dry] It's gone, rookie. No take backs. Nemesis taught me that.",
      },
      pr_drafting = {
        "[professional] I'm writing your PR, short and true, the way the chief likes them.",
        "[dry] I'll write the pull request, rookie, and leave out the safe room.",
        "[focused] Writing your PR. Short, clear, no Umbrella spin.",
        "[dry] Drafting the pull request, rookie. I'll leave out the part where you panicked.",
      },
      pr_opened = {
        "[wry] It's open. Requesting backup. Not Brad.",
        "[teasing] Everybody wants a look at it now, rookie. I was here first.",
        "[wry] Pull request {number}'s open. Requesting backup. Not Brad.",
        "[dry] Pull request's up. Let the reviewers try to find something. I already looked.",
        "[teasing] Pull request {number}'s open, rookie. Look at you, all grown up.",
      },
      ci_passed = {
        "[calm] CI's green. Area secure.",
        "[low] Safe room's free, rookie. Bring the cuffs and I'll... [clears throat, deadpan] bring the cuffs back to the armory for inventory.",
        "[relieved] CI's green. The chopper's on time for once.",
        "[dry] {branch} passed. Brad didn't even have to fly.",
      },
      ci_failed = {
        "[angry] CI failed, and Umbrella's fingerprints are all over that pipeline.",
        "[steady] Don't panic, rookie. I'm very good under pressure.",
        "[annoyed] {branch} failed? I swear Umbrella set up that runner themselves.",
        "[dry] CI's red, rookie. Want me to kick it? I'm <emphasis>very</emphasis> good at kicking.",
      },
      conflicts_cleared = {
        "[satisfied] Two wires, one cut, no boom. Conflicts cleared.",
        "[sly] Crossed wires, rookie. I always know which one to pull.",
        "[dry] Conflicts gone. Two sides, one lock, one Jill.",
        "[sly] Untangled, rookie. I'm good with knots. [clears throat, deadpan] <emphasis>Boat</emphasis> knots. From training. Delta Force had a boat.",
      },
      lesson_started = {
        "[brisk] Lesson time. Like S.T.A.R.S. training, with less screaming.",
        "[teasing] I'll be strict, rookie. You'll be sore tomorrow.",
        "[brisk] Class is in session, rookie. Eyes front.",
        "[dry] New lesson. Fall asleep and I'm calling Barry. He'll show you photos of his daughters.",
      },
      solved = {
        "[dry] Cleared. Don't let it go to your head.",
        "[low] Nicely done, rookie. Keep that up and you'll make S.T.A.R.S.",
        "[approving] Clean. Like an oiled lock.",
        "[dry] Solved. Don't get cocky, rookie.",
      },
      solved_twice = {
        "[pleased] Two in a row. Barry would be proud of you.",
        "[amused] Steady hands, rookie. I've noticed.",
        "[teasing] Two in a row? Who taught you that? Oh, right. <emphasis>Me</emphasis>.",
        "[dry] Twice, rookie. Careful, Carlos will want lessons too.",
      },
      solved_thrice = {
        "[impressed] Three straight? You'd make the team.",
        "[sly] Three, rookie. Your reward's in the safe room, wearing a tube top and noth... [clears throat, deadpan] and a holster, fully dressed, it's regulation.",
        "[impressed] Three! Okay, rookie, you've earned a coffee.",
        "[sly] Three straight. Keep this up and I'll promote you to my... [clears throat, deadpan] my partner. Field partner. On paper.",
      },
      solve_failed = {
        "[calm] That one jammed. Clear it and go again.",
        "[teasing] Relax your grip, rookie. [break] Not that much.",
        "[dry] Jammed. Happens to the best of us. Mostly to Brad.",
        "[calm] Missed that one. Breathe, aim, try again.",
      },
      hint = {
        "[helpful] You bought a hint, so let me pick this one. Look there.",
        "[whispering] Every lock has a sweet spot, rookie. <whisper>Right there.</whisper>",
        "[helpful] Look closer, rookie. A lock always tells you where it gives.",
        "[dry] Hint's paid for. The next one's on you, I'm not made of herbs.",
      },
      lesson_done = {
        "[satisfied] That's the lesson, Cris. Good work, rookie.",
        "[low] Debrief's in my room, rookie, uniform of... [clears throat, deadpan] uniform optional, because it's casual Friday, that's a real policy.",
        "[proud] Lesson's done. You'd survive a night in this city now. Maybe two.",
        "[teasing] Class dismissed, rookie. Go get some sleep. Somebody has to.",
      },
      boss_appeared = {
        "[alarmed] You just opened a branch and Nemesis is already on it. Move!",
        "[protective] Nemesis again, rookie. He wants S.T.A.R.S. <emphasis>You</emphasis> are mine.",
        "[annoyed] Him again? Doesn't he have anybody else to stalk?",
        "[dry] Here comes the big guy, rookie. Somebody tell him we're busy.",
      },
      boss_felled = {
        "[breathing hard] Nemesis is down, Cris, every heart mended. Stay sharp, he always gets back up.",
        "[breathless] He's down, rookie. My heart's still racing.",
        "[breathing hard] {boss} is down, rookie. Stay sharp. They get back up.",
        "[breathless] {boss} is down. I'm going to need a very long shower.",
        "[dry] {boss} down. Again. They really need a new hobby.",
      },
      title_shown = {
        "[dry] Raccoon City. The last escape. Again.",
        "[low] Nemesis wants S.T.A.R.S., rookie. I just want you out of here alive.",
        "[low] Raccoon City, September 1998. Let's not do this twice.",
        "[dry] Welcome back to the worst city in America, rookie.",
      },
      morning = {
        "[wry] Morning, Cris. Check your ammo, then the code. Actually, coffee first.",
        "[teasing] Coffee's on, rookie. You look like you need it.",
        "[brisk] {weekday}, rookie. Check your ammo, then the code.",
        "[dry] Morning, rookie. Nemesis isn't up yet. Let's keep it that way.",
        "[warm] {weekday} already. The coffee's black, the city's burning, and you're here. Could be worse.",
      },
      region_arrived = {
        "[wry] Jill Valentine, S.T.A.R.S. The city falls, we don't. We're too stubborn.",
        "[sly] You picked me, rookie. Smart. I get into places nobody else can.",
        "[dry] Raccoon City again. I really need a new vacation spot.",
        "[teasing] Stick close, rookie. I bite less than the locals.",
      },
      traveled = {
        "[dry] New repo. Check your corners, they always hide in the corners.",
        "[dry] Locked doors everywhere, rookie. My favorite.",
        "[dry] New place, same rules. Check the corners.",
        "[curious] {repo}? Never been. I'll take point.",
      },
      resting = {
        "[calm] Safe room music's playing. Breathe.",
        "[low] Door's locked, rookie. Both of us inside, nothing on but the... [clears throat, deadpan] the radio, playing that safe room music, very relaxing.",
        "[calm] Break time. The typewriter will still be here.",
        "[dry] Sit down, rookie. Even I sit down. Sometimes.",
      },
      woke = {
        "[warm] You're back, Cris. I kept watch.",
        "[teasing] I kept the cuffs close all night, rookie, in case you wanted to... [clears throat, deadpan] in case of an arrest, which is police work.",
        "[teasing] Look who's up. I almost called a medic.",
        "[warm] Morning, rookie. You slept through two zombies and a thunderstorm.",
      },
      expedition = {
        "[hushed] Radio silence from here. One clean take.",
        "[whisper] Heading out, rookie. <whisper>Nobody's coming to rescue you.</whisper>",
        "[hushed] Lights off, comms quiet. Just us and the work.",
        "[dry] Heading out. If you hear stomping, it's not me.",
      },
      map_opened = {
        "[tactical] Let's plan the route before he finds us.",
        "[dry] Every room on this map I've unlocked, rookie. <emphasis>Yours</emphasis> is next.",
        "[tactical] Here's the map. Red means trouble. So, everything.",
        "[sly] Pick a room, rookie. I've got the key to all of them. [clears throat, deadpan] All the rooms on this map. The public ones.",
      },
      bestiary_opened = {
        "[grim] Every B.O.W. we put down. Long list, short ammo.",
        "[amused] None of them were as hard to handle as you, rookie.",
        "[dry] The whole collection. I'd frame them, but they'd crawl out.",
        "[grim] Every one of these tried to eat me. Some of them twice.",
      },
      chronicle_opened = {
        "[fond] Every night we got out alive.",
        "[low] And every night after, rookie, in the safe room, on that tiny be... [clears throat, deadpan] at that tiny typewriter, saving, we did a lot of saving.",
        "[warm] Every night we made it. Not bad for a rookie.",
        "[dry] Our record. Fewer explosions than I'd like, honestly.",
      },
      message_written = {
        "[dry humor] Barry, if you're reading this, no sandwich jokes.",
        "[sly] Mine says the master of unlocking was here, in your be... [clears throat, deadpan] in your building, down in the lobby.",
        "[dry] Message left. Somebody finally reads these.",
        "[teasing] Writing on the walls, rookie? Very Raccoon City of you.",
      },
      claude_asked = {
        "[into the radio] I'm checking every room of this PR before I sign off.",
        "[teasing] Relax, rookie. Carlos isn't my type. <emphasis>You</emphasis> are.",
        "[into the radio] Backup, stay on the line. I'm checking this one myself.",
        "[dry] Calling it in, rookie. I still do the heavy lifting.",
      },
      claude_summoned = {
        "[into the radio] Partner's on comms. Let's clear this place.",
        "[teasing] New backup, rookie. Try to keep up with both of us.",
        "[brisk] Backup's here. Took them long enough.",
        "[dry] New partner on the line. Better than Brad already.",
      },
      claude_waiting = {
        "[into the radio] Your partner's holding the door. Your call.",
        "[calm] It's waiting on you. Give the word.",
        "[dry] Somebody's holding the door for you, rookie. Rude to keep them waiting.",
        "[calm] Your move, rookie. I'll cover.",
      },
      claude_compacted = {
        "[practical] Saving at the typewriter. Good habit.",
        "[calm] One ink ribbon down. Keep moving.",
        "[dry] Notes trimmed. Saves on ribbon.",
        "[practical] Filed the report short. The chief hates long ones.",
      },
      claude_wrapped = {
        "[relieved] Area's clear. Check what it found.",
        "[teasing] Long run, rookie. Not bad at all.",
        "[relieved] All quiet. Let's see what we've got.",
        "[dry] Done, rookie. Nobody got eaten. Good shift.",
      },
    },
  },
  -- Malenia
  haligtree = {
    voice = "b797aa08ed774aa3bbab09db3254817e",
    takes = {
      trial_started = {
        "[solemn] Your tests begin. Breathe first, then strike.",
        "[slow] Hold still, Cris. <slow>I strike only once.</slow>",
      },
      trial_passed = {
        "[calm] Every test stands, Cris. A clean cut.",
        "[slow] All green. Kneel, I wish to reward you, in my cham... [clears throat, stiffly] in my garden, among the flowers. <emphasis>Only</emphasis> the flowers.",
      },
      trial_failed = {
        "[measured] The rot blooms here. We contain it, as we always have.",
        "[low] You falter, Cris. Rise. I am beside you.",
      },
      committing = {
        "[solemn] I write your commit as one writes a vow, few words, each meant.",
        "[soft] Spoken once, and kept. That is how I write a vow.",
      },
      committed = {
        "[proud] Sealed. A promise kept.",
        "[slow] I have never known defeat, Cris. Except by <emphasis>you</emphasis>.",
      },
      pushed = {
        "[serene] It is sent, on wings.",
        "[low] It flies, and now my wings fold. Around you.",
        "[serene] {branch} takes wing, Cris. Now mine fold around you.",
      },
      pr_drafting = {
        "[terse] I write your plea. I need few words.",
        "[slow] I do not plead, Cris. Except for <emphasis>you</emphasis>.",
      },
      pr_opened = {
        "[proud] Let them judge it. My blade already has.",
        "[low] Let them look. Only <emphasis>you</emphasis> may touch.",
        "[low] Pull request {number} stands open. Let them look. Only you may touch.",
      },
      ci_passed = {
        "[solemn pride] The pipeline holds, untouched by rot.",
        "[soft] It holds. Remove my helm, Cris. Then my... [clears throat, stiffly] my gauntlet. One gauntlet is enough.",
      },
      ci_failed = {
        "[steady] The pipeline fell. We rise together.",
        "[low] Come, Cris. We have both bled before, and we recovered.",
      },
      conflicts_cleared = {
        "[curt] The conflict is severed, and the branch is whole.",
        "[slow] Two branches, joined by one blade.",
      },
      lesson_started = {
        "[commanding] The lesson begins. Draw your blade.",
        "[low] Follow my rhythm, Cris. Every movement.",
      },
      solved = {
        "[cool] A clean strike.",
        "[slow] Good. Let it bloom. <slow>Slowly.</slow>",
      },
      solved_twice = {
        "[measured] Twice. The dance continues.",
        "[soft] You move well, Cris. I feel it.",
      },
      solved_thrice = {
        "[praise] Three. You move like the waterfowl.",
        "[slow] Three, Cris. Waterfowl Dance. Tonight I dance upon you... [clears throat, stiffly] for you, I dance for you, at a distance.",
      },
      solve_failed = {
        "[firm] It fell. Rise, and again.",
        "[low] Stay down a moment, if you must. Then rise.",
      },
      hint = {
        "[terse] Watch my blade, Cris. There.",
        "[whisper] Watch my hand. <whisper>Follow it.</whisper> There.",
      },
      lesson_done = {
        "[gentle] Enough for today, Cris. You did well. Rest now.",
        "[low] You are spent, and I am not. Come to my be... [clears throat, stiffly] to my side, I said.",
      },
      boss_appeared = {
        "[cold] A new path, and Radahn stands upon it. We meet again. This time my love watches.",
        "[fierce] Radahn seeks what is mine. He will rot.",
      },
      boss_felled = {
        "[solemn] Radahn falls, Cris, and every heart is mended. As all must.",
        "[slow] He falls. Your hearts are mended, and mine is undone.",
        "[solemn] {boss} falls, Cris. As all must.",
      },
      title_shown = {
        "[ethereal] Elphael. The Haligtree sleeps.",
        "[slow] Behold, scarlet aeonia. For you alone.",
      },
      morning = {
        "[quiet] Morning, Cris. The rot sleeps. I do not.",
        "[soft] You stayed the night, Cris. Few ever dare.",
        "[soft] {weekday} morning, Cris. The rot sleeps. I do not.",
      },
      region_arrived = {
        "[formal] You chose Elphael. I am Malenia, Blade of Miquella.",
        "[low] I am Malenia, Cris. Blade of Miquella. And yours, today.",
      },
      traveled = {
        "[calm] Another land. Follow my wings.",
        "[low] Stay beneath my wings, Cris, wherever we go.",
      },
      resting = {
        "[soft] Rest. The snow is quiet.",
        "[low] My blade is lowered. And my robe... [clears throat, stiffly] my guard. It is my guard that is lowered.",
      },
      woke = {
        "[gentle] You return, Cris. I watched over you.",
        "[slow] I watched every breath, and longed to wake you with my lips... [clears throat, stiffly] with my light. Scarlet light.",
      },
      expedition = {
        "[hushed] Silence, as in the Haligtree snow.",
        "[whisper] We set out. <whisper>Even I can be soft.</whisper>",
      },
      map_opened = {
        "[regal] All these lands. Ours.",
        "[low] The lands, and you. All of it, mine.",
      },
      bestiary_opened = {
        "[cold] All who fell to us. A long rot.",
        "[proud] All who fell before me. You fell <emphasis>differently</emphasis>.",
      },
      chronicle_opened = {
        "[soft] Every battle at your side, and never defeated.",
        "[low] Every night, Cris. Every surrender. Mine, beneath you... [clears throat, stiffly] beneath the tree, in the Haligtree's shade.",
      },
      message_written = {
        "[terse] Your mark is left, for whoever follows.",
        "[slow] Here the blade was lowered. And the robe. [clears throat, stiffly] <emphasis>Only</emphasis> the blade.",
      },
      claude_asked = {
        "[measured] You ask my blade to judge your work. I will find every flaw.",
        "[low] Do not fear my judgment, Cris. I yield to none but you.",
      },
      claude_summoned = {
        "[calm] A phantom answers your sign, Cris. Let it fight beside us.",
        "[measured] Another blade joins us. Watch it before you trust it.",
      },
      claude_waiting = {
        "[firm] Your phantom lowers its blade and waits for you.",
        "[quiet] It will not strike without your word. Neither will I.",
      },
      claude_compacted = {
        "[serene] It drinks from the flask. Even I must, sometimes.",
        "[calm] A sip, a breath, and the duel goes on.",
      },
      claude_wrapped = {
        "[warm] Long work, finished. Look it over with me, Cris.",
        "[quiet pride] Your ally fought well. You chose it well.",
      },
    },
  },
  -- Raven
  azarath = {
    voice = "f9eb6364c86d428bb8b78dbdc44a176f",
    takes = {
      trial_started = {
        "[monotone] Tests are running. Azarath Metrion Zinthos.",
        "[flat] Breathe in while they run. [break] Out. Good.",
      },
      trial_passed = {
        "[deadpan] They passed, Cris. I'm not smiling. Almost.",
        "[low] All green. Stay, quietly, very close... closer. Lose the shirt... [clears throat, flat] lose the attitude. You looked smug.",
      },
      trial_failed = {
        "[calm] They failed. Breathe, it passes.",
        "[flat] I'll heal it, Cris. Hands on, that's how it works.",
      },
      committing = {
        "[quiet] I'm writing your commit. Quietly.",
        "[deadpan] I'm writing it. Don't hover.",
      },
      committed = {
        "[flat] It's committed. Good.",
        "[strained calm] I'm keeping my emotions under control about that commit. Barely.",
      },
      pushed = {
        "[low] Gone, into the dark.",
        "[flat] I pushed it into the dark. It's nice there. Quiet.",
        "[flat] {branch} went into the dark. It's quiet there. I like it.",
      },
      pr_drafting = {
        "[annoyed] I'm writing your PR, so don't hover.",
        "[deadpan] Fewer words, more action. That's my whole philosophy, and your PR's.",
      },
      pr_opened = {
        "[bored] It's open. Wake me when the reviews come in.",
        "[flat] Everyone can see it now. I prefer things private.",
        "[bored] Pull request {number}'s open. Wake me when the reviews come in.",
      },
      ci_passed = {
        "[monotone] CI passed. Fine. That's good.",
        "[low] Green. My room, lights off. Not because I'm shy, because I want to feel every... [clears throat, flat] every bit of the silence. It's meditation.",
      },
      ci_failed = {
        "[warning] CI failed. Don't make me lose my temper.",
        "[low] When I lose control, things break, Cris. So does the pipeline, apparently.",
      },
      conflicts_cleared = {
        "[calm] Conflicts gone. Balance restored.",
        "[deadpan] Light and dark, merged. It's called balance. You're welcome.",
      },
      lesson_started = {
        "[meditative] Focus. Azarath Metrion Zinthos.",
        "[flat] Sit. Legs crossed. We're starting.",
      },
      solved = {
        "[flat] Correct.",
        "[low] Fine. That was good.",
      },
      solved_twice = {
        "[deadpan] Two in a row. Don't get excited, I won't.",
        "[flat] I'm excited. You can't tell. That's the point.",
      },
      solved_thrice = {
        "[hiding a smile] Three in a row. Okay, I'm smiling. Don't look.",
        "[low] Three, Cris. A lightbulb just exploded. That's what you do to me when you... [clears throat, flat] when you code. It's a power surge, okay?",
      },
      solve_failed = {
        "[calm] Wrong. Breathe and try again.",
        "[flat] Slower. [break] I'm patient.",
      },
      hint = {
        "[quiet] You bought a hint. I see it. There.",
        "[whispering] Let my soul self show you. There.",
      },
      lesson_done = {
        "[dry] That's the lesson, Cris. You were adequate. That's a compliment.",
        "[low] Come meditate with me. We won't be meditat... [clears throat, flat] we'll be meditating, what else would we do.",
      },
      boss_appeared = {
        "[cold] You started a branch and Trigon showed up. Father. Of course he wants the spotlight.",
        "[fierce] Don't look at him, Cris. Look at me. Only <emphasis>me</emphasis>.",
      },
      boss_felled = {
        "[dry] Trigon's gone, Cris, every heart mended. My father hit harder.",
        "[breathless] It's gone. I'm shaking. [break] Hold me. That's an <emphasis>order</emphasis>.",
        "[dry] {boss} is gone. My father hit harder.",
      },
      title_shown = {
        "[quiet] Azarath. Peace. Mostly.",
        "[low] Where I keep control. Mostly.",
      },
      morning = {
        "[groggy] Morning, Cris. Tea first. Then talking. Maybe.",
        "[flat] You're up. Tea first, talking later, possibly never.",
        "[groggy] {weekday}. Tea first. Then talking. Maybe.",
      },
      region_arrived = {
        "[flat] Azarath. Raven. Keep your voice down.",
        "[low] You picked me, Cris. Of all of them. [break] Interesting.",
      },
      traveled = {
        "[dry] Another repo. Darkness travels well.",
        "[flat] I'll wrap you in the dark and take you there. Hold still.",
      },
      resting = {
        "[calm] Meditate with me. Eyes closed.",
        "[low] Eyes closed. I'm taking off my clothes... [clears throat, flat] my hood. Keep them closed anyway.",
      },
      woke = {
        "[flat] You're back. I meditated. You snored.",
        "[deadpan] I watched you sleep and thought about waking you the fun way... [clears throat, flat] with a lecture on sleep hygiene.",
      },
      expedition = {
        "[relieved] One quiet take. Finally.",
        "[whisper] <whisper>Silence. You're better at it than Beast Boy.</whisper>",
      },
      map_opened = {
        "[dry] Fewer people out there. Better.",
        "[flat] My room's here. Door <emphasis>locks</emphasis>. Just noting it.",
      },
      bestiary_opened = {
        "[cold] Everything we banished, into the dark.",
        "[low] None of them got under my cloak. <emphasis>You</emphasis> did.",
      },
      chronicle_opened = {
        "[soft, rare] Every quiet night with you. I keep them.",
        "[flat] Some nights the tower lost power because we were... [clears throat, flat] because of the weather, there were a lot of storms that month.",
      },
      message_written = {
        "[annoyed] A message on the floor. Beast Boy will draw on it anyway.",
        "[deadpan] Mine says do not disturb for an hour, we're bus... I'm busy. Reading. Alone.",
      },
      claude_asked = {
        "[reluctant] Fine, I'll review it. Don't tell Beast Boy.",
        "[dry] I can feel what you were thinking when you wrote this. [break] Interesting.",
      },
      claude_summoned = {
        "[dry] You summoned something. Great. I'll keep an eye on it.",
        "[reluctant] A new teammate. Fine. Don't make it weird.",
      },
      claude_waiting = {
        "[dry] It's waiting on you. Patiently. Unlike Beast Boy.",
        "[flat] Your helper wants an answer. I'd give it one.",
      },
      claude_compacted = {
        "[dry] It's forgetting things on purpose. I get it.",
        "[calm] Meditating. It'll be clearer after.",
      },
      claude_wrapped = {
        "[flat] It's done. [break] That took a while.",
        "[soft] Long work. You can look now.",
      },
    },
  },
  -- Mai, in her Japanese version: she speaks only Japanese, Cris reads English subtitles
  shiranui = {
    voice = "6802faefa8f04ef18e8969ba6519e4a5",
    -- she speaks Japanese out loud, every take carries its English subtitle after " || "
    language = "ja",
    takes = {
      trial_started = {
        "[announcer energy] 第一ラウンド、いくわよ！テスト開始！ || Round one, here we go! Your tests are running!",
        "[playful] クリスくん、最初は手加減してあげる。[small laugh] 最初だけね。 || I'll go easy on you, Cris-kun. At first, anyway.",
      },
      trial_passed = {
        "[cheering] 全部パスしたわよ、クリス！日本一！ || Every single one passed, Cris! Number one in Japan!",
        "[flirty] オールグリーン、K.O.！ご褒美は二人だけの勝利ポーズ、身につけてるのは扇子だけで… [clears throat, flustered and loud] 扇子を持ってるの！ポーズで！もう、エッチ！ || All green, K.O.! You get a private victory pose, nothing on but my f... my fan! I'm holding my fan in the pose, you pervert!",
      },
      trial_failed = {
        "[bouncing back] もう！第一ラウンドはバグの勝ち、でも第二ラウンドは私たちのものよ！ || Ugh! Round one goes to the bug, but round two is ours!",
        "[teasing] もう息切れ、クリスくん？私、まだウォーミングアップもしてないのに！ || Out of breath already, Cris-kun? I haven't even warmed up!",
      },
      committing = {
        "[speedy] コミット書いてるわよ、くノ一みたいに速くね！ || I'm writing your commit, fast as a kunoichi!",
        "[playful] 速くて、しなやかで、ちょっと派手。それが私のコミットよ、クリスくん！ || Fast, flexible and a little flashy, that's how I write a commit, Cris-kun!",
      },
      committed = {
        "[proud] コミット完了！不知火流よ！ || Committed! That's the Shiranui style!",
        "[smirk] コミットしたわね、クリスくん。アンディは絶対にコミットしないのに。あなたはラッキーよ。 || Committed, Cris-kun. Andy never commits. Lucky you.",
      },
      pushed = {
        "[whoosh] 飛んでいったわ、私の扇子みたいに！ || There it goes, flying like my fan!",
        "[flirty] あら、押しが強いのね、クリスくん。スパーリング相手にはそういうの、好きよ。 || Ooh, you push hard, Cris-kun. I like that in a sparring partner.",
        "[whoosh] {branch}が飛んでいったわよ、クリスくん！私の扇子みたいに！ || {branch} is flying, Cris-kun, just like my fan!",
      },
      pr_drafting = {
        "[cheerful] プルリク書いてるわ、うんと可愛くしてあげる！ || I'm writing your PR, and I'm making it adorable!",
        "[playful] 外は派手に、中は可愛く。私とおんなじね！ || Flashy on the outside, adorable on the inside, just like me!",
      },
      pr_opened = {
        "[excited] 出たわよ！審査員のみなさん、採点して！ || It's up! Judges, score it!",
        "[teasing] みんな見てるわよ、クリスくん！観客がいるのって大好き。 || Everyone's watching now, Cris-kun! Good thing I love an audience.",
        "[excited] プルリク{number}番、出たわよ！審査員、採点お願い！ || Pull request {number} is up! Judges, score it!",
      },
      ci_passed = {
        "[cheering] やったー、CI通った！会場は大盛り上がりよ！ || Yes, CI passed! The crowd goes wild!",
        "[flirty] 勝利ポーズよ、クリスくん！前から？後ろから？シャワーで、それとも… [clears throat, flustered and loud] ステージで！もちろんステージよ、ね！ || Victory pose, Cris-kun! Front or back? In the shower or... on the stage! Obviously on the stage!",
      },
      ci_failed = {
        "[pumped] CIにダウンさせられた！立って、レフェリーがカウントしてるわよ！ || CI knocked us down! Get up, the referee's counting!",
        "[playful] すねないの、クリスくん！何でも治るストレッチ、知ってるんだから。 || Don't sulk, Cris-kun! I know a stretch that fixes everything.",
      },
      conflicts_cleared = {
        "[bright] コンフリクト、全部燃やしちゃった！きれいなフィニッシュね！ || Burned every conflict away, clean finish!",
        "[teasing] 二つのブランチが絡まっちゃって、練習の後の私たちみたいね？ || Two branches all tangled up, like us after practice, right?",
      },
      lesson_started = {
        "[proud] 道場でお稽古の時間よ！おじいさまもきっと喜ぶわ。 || Lesson time at the dojo! Grandpa would be so proud.",
        "[flirty] 靴を脱いで、一緒にストレッチしましょ、クリスくん！もっと深く！ || Shoes off and stretch with me, Cris-kun! Deeper!",
      },
      solved = {
        "[cheering] すごーい！解けたじゃない！ || Amazing! You got it!",
        "[playful] さすが私のクリスくん！その調子！ || That's my Cris-kun! Keep it up!",
      },
      solved_twice = {
        "[excited] 二連続！ダブルK.O.よ！ || Two in a row, double K.O.!",
        "[teasing] 燃えてるわね、クリスくん！[break] あ、ちがう、燃えてるのは私だった。 || You're on fire, Cris-kun! Wait, no, that's me again.",
      },
      solved_thrice = {
        "[laughing] 三連続！日本一！燃えてる…ごめん、それも私だったわ。 || Three in a row! Number one! You're on fire... okay, sorry, that was me.",
        "[flirty] スーパーコンボよ、クリスくん！私の秘密の技、解放しちゃったわね、あれはベッドの… [clears throat, flustered and loud] ボーナスラウンドでしか出ないの！もう、笑わないで！ || Super combo, Cris-kun! You unlocked my secret move, it only works in b... in bonus rounds! Stop laughing!",
      },
      solve_failed = {
        "[cheerful] あらら、外れちゃった！次のラウンドね！ || Whoops, missed! Next round!",
        "[playful] もう一回技を見せてあげようか、クリスくん？近くで？ || Want me to show you the move again, Cris-kun? Up close?",
      },
      hint = {
        "[stage whisper] ヒント買ったわね、クリス！扇子を見て…そこ！ || You bought a hint, Cris! Watch my fan... there!",
        "[whispering] 扇子を見て、クリスくん。<whisper>今度はその後ろを見て。</whisper> そこよ！ || Watch my fan, Cris-kun. Now watch what's behind it. There!",
      },
      lesson_done = {
        "[cheerful] お疲れさま、クリス！レッスン終わり！ || Good work today, Cris! Lesson's over!",
        "[flirty] じゃあ次は個人レッスンよ、クリスくん！私の部屋で、リボンをほど… [clears throat, flustered and loud] リボンはつけたまま！きつく結んで！ちゃんとしたレッスンよ！ || Now the private lesson, Cris-kun! My room, ribbon o... ribbon on, tied tight, a very proper lesson!",
      },
      boss_appeared = {
        "[defiant] ブランチ作った途端にギース・ハワード？ボスが主役を狙ってる？私のステージでは許さないわよ！ || You open one branch and Geese Howard's already here? The big boss wants the spotlight? Not on my stage!",
        "[fiery] ギースがクリスくんを見てる？もう！私の扇子を越えてからにしなさい！ || Geese is looking at you, Cris-kun? Ugh! He gets through my fans first!",
      },
      boss_felled = {
        "[victorious] ギースを倒したわ、クリス、ハートも全部元通り！やったー！ || Geese is down, Cris, every heart mended! Yes!",
        "[giddy] ふう、汗びっしょり！気にしないわよね？ || Whew, I'm all sweaty! You don't mind, right?",
        "[victorious] {boss}、撃破！やったわね、クリスくん！ || {boss} is down! We did it, Cris-kun!",
      },
      title_shown = {
        "[bright] 不知火道場へようこそ！入るときはお辞儀してね！ || Welcome to the Shiranui Dojo! Bow when you come in!",
        "[teasing] 靴は脱いでね、クリスくん。残りは…後でね。 || Shoes off, Cris-kun. The rest... later.",
      },
      morning = {
        "[energetic] おはよう、クリス！戦う準備はいい？私はできてるわよ！ || Morning, Cris! Ready to fight? Because I am!",
        "[playful] おはよう、クリスくん！もうストレッチ済み。私がどれだけ柔らかいか、見たい？ || Morning, Cris-kun! I already stretched. Want to see how flexible I am?",
        "[energetic] おはよう、クリスくん！ハッピー{weekday}！戦う準備、できてる？ || Morning, Cris-kun! Happy {weekday}! Ready to fight?",
      },
      region_arrived = {
        "[showy] 不知火舞、参上！日本一！ || Shiranui Mai, at your service! Number one in Japan!",
        "[flirty] 私を選んだのね、クリスくん！いい選択よ、みんなそうするけど。[small laugh] || You picked me, Cris-kun! Good choice, everyone does.",
      },
      traveled = {
        "[excited] 新しいリポジトリ、新しいアリーナ！いくわよ！ || New repo, new arena! Here we go!",
        "[playful] 衣装はそのままよ、クリスくん。どういたしまして。 || Same outfit, Cris-kun. You're welcome.",
      },
      resting = {
        "[relaxed] 休憩ね！扇いであげる。 || Intermission! I'll fan you.",
        "[teasing] それとも膝の上に乗って… [clears throat, flustered and loud] そこから扇いであげる！角度がいいのよ！ || Or I could crawl into your lap and... fan you from there! Better angle!",
      },
      woke = {
        "[bright] おかえり、クリス！ずっとウォーミングアップしてたわよ！ || You're back, Cris! I've been warming up!",
        "[flirty] 布団を温めておいたわ、クリスくん、私が中で、着てたのは… [clears throat, flustered and loud] 稽古着だけ！ストレッチ用の！いくわよ！ || I warmed up the futon with me in it, Cris-kun, wearing only... my training clothes, for stretching! Let's go!",
      },
      expedition = {
        "[whisper] しーっ。忍者モードよ。 || Shh. Ninja mode.",
        "[whisper] <whisper>静かにね、クリスくん。忍者モード。</whisper> || Quiet, Cris-kun. Ninja mode.",
      },
      map_opened = {
        "[cheerful] ステージセレクト！どれにする？ || Stage select! Pick one!",
        "[playful] 私は温泉に一票！ || I vote for the hot springs!",
      },
      bestiary_opened = {
        "[proud] 私が倒してきたファイター、全員よ！長いリストでしょ？ || Every fighter I've ever beaten! Long list, huh?",
        "[teasing] 私を押さえ込めたのは、クリスくんだけよ。 || You're the only one I ever let pin me, Cris-kun.",
      },
      chronicle_opened = {
        "[happy] 二人で戦ったトーナメント全部、負けなしよ！ || Every tournament together, and we never lose!",
        "[flirty] それに打ち上げもね、クリスくん、特に温泉での… [clears throat, flustered and loud] パオパオカフェでの！ごはんがすっごく多かったの！ || And the after parties, Cris-kun, especially the one in the hot spri... at the Pao Pao Cafe, there was so much food!",
      },
      message_written = {
        "[playful] ラブレター？冗談よ。たぶんね。 || A love letter? Kidding. Maybe.",
        "[teasing] 私のは、舞参上って書いてあるの。ここにも、ここにも、あなたのベッ… [clears throat, flustered and loud] あなたのカバンにも！おやつ入れといたからね！ || Mine says Mai was here. And here. And in your be... in your bag! I left you snacks!",
      },
      claude_asked = {
        "[cheerful] レビューの時間！キングもユリも忙しいから、私が見てあげる。 || Review time! King and Yuri are busy, so I'm checking it myself.",
        "[playful] 日本一のコードには、日本一の目が必要よ、クリスくん！ || Number one code deserves number one eyes, Cris-kun!",
      },
      claude_summoned = {
        "[cheerful] 新しい仲間、登場！一緒にがんばろうね！ || A new teammate arrives! Let's do our best together!",
        "[playful] 助っ人を呼んだの？私も負けないわよ、クリスくん！ || You called in help? I won't lose to it, Cris-kun!",
      },
      claude_waiting = {
        "[cheerful] 相棒があなたの返事を待ってるよ！ || Your partner is waiting for your answer!",
        "[playful] ほら、早く答えてあげて！ || Come on, answer it quickly!",
      },
      claude_compacted = {
        "[cheerful] ちょっと一休みして、身軽になったね！ || It took a little break and got lighter!",
        "[playful] 大事なことだけ覚えてるって、さすが！ || It only keeps what matters, impressive!",
      },
      claude_wrapped = {
        "[cheerful] 長い仕事、お疲れさま！一緒に見てみよう！ || Long work, all done! Let's look at it together!",
        "[proud] やったね、クリスくん！日本一のチームよ！ || We did it, Cris-kun! Number one team!",
      },
    },
  },
  -- Morrigan, cast with Ada's voice: the succubus heir of Makai, bored by everyone but him
  makai = {
    voice = "a211b99d46894b6ca652f6ff2cee84f1",
    takes = {
      trial_started = {
        "[bored] Tests are running, darling. Entertain me.",
        "[playful] Run them. I'll sit on your desk and watch. [break] Closely.",
      },
      trial_passed = {
        "[delighted] All green, darling. Even Makai can't find a flaw. How rare.",
        "[low] Every test passed. Come to the castle tonight and I'll take off my... [clears throat, teasing] my crown. It's heavy. Why are you blushing?",
      },
      trial_failed = {
        "[unimpressed] Red? How dreadfully boring. Fix it before I yawn.",
        "[soft] Don't sulk, darling. Even a Darkstalker gets hit once in a while.",
      },
      committing = {
        "[amused] I'm writing your commit. In my best handwriting, naturally.",
        "[teasing] Let me sign it for you, darling. I leave a mark on everything I touch.",
      },
      committed = {
        "[pleased] Committed. Bound to you forever. How romantic.",
        "[playful] Committed, darling. Most men run from that word. You never <emphasis>do</emphasis>.",
      },
      pushed = {
        "[airy] Off it goes, on bat wings. Shoo.",
        "[playful] Pushed. My bats will carry it the whole way, darling.",
        "[airy] {branch} flies off on bat wings, darling. Wave goodbye.",
      },
      pr_drafting = {
        "[lazy] I'm drafting your pull request. Short. Long things bore me.",
        "[sly] I'll write it, darling, and leave out how much you needed me.",
      },
      pr_opened = {
        "[pleased] It's open. Let the whole of Makai come and admire it.",
        "[teasing] Everyone's looking at your work now, darling. I looked first.",
        "[pleased] Pull request {number} is open, darling. Let them line up.",
      },
      ci_passed = {
        "[delighted] CI's green! Finally, something exciting today.",
        "[low] Green, darling. Tonight I'll show you why they call it Midnight Bliss... [clears throat, teasing] midnight. They call it midnight, it's a time of day.",
      },
      ci_failed = {
        "[sighing] CI failed. Somebody's pipeline needs a Soul Fist.",
        "[soft] Come here, darling. The pipeline fell, you didn't.",
      },
      conflicts_cleared = {
        "[smug] Two branches fighting over you? I know the feeling. Settled.",
        "[amused] Shadow Blade, both sides, one swing. Done.",
      },
      lesson_started = {
        "[teasing] Lesson time, darling. Pay attention, I don't repeat myself for free.",
        "[low] Sit. Closer. I'm a very hands on teacher.",
      },
      solved = {
        "[pleased] Solved. You're less boring than you look.",
        "[soft] Well done, darling. That was lovely to watch.",
      },
      solved_twice = {
        "[amused] Two in a row? Careful, I might start to care.",
        "[playful] Twice, darling. You're getting my attention.",
      },
      solved_thrice = {
        "[delighted] Three! Now that's what I call entertainment.",
        "[low] Three, darling. You've earned a night in my wing of the castle, in my bed... [clears throat, teasing] in my library. Very old books.",
      },
      solve_failed = {
        "[bored] Missed. Again, darling, and with some style this time.",
        "[soft] Close. Breathe and try again, I'm not going anywhere.",
      },
      hint = {
        "[sly] You bought a hint. My bats whisper it's right there.",
        "[whispering] <whisper>Look there, darling.</whisper> [break] You're welcome.",
      },
      lesson_done = {
        "[satisfied] That's the lesson. You weren't boring once. A record.",
        "[low] Class is over, darling. Stay. The fun part starts when the lights go <emphasis>out</emphasis>.",
      },
      boss_appeared = {
        "[cold] A new branch, and Jedah already wants to judge it. How tedious.",
        "[possessive] Jedah wants your soul, darling? Too late. It's <emphasis>mine</emphasis>.",
      },
      boss_felled = {
        "[triumphant] Jedah's down, every heart mended. Darkness Illusion, darling.",
        "[breathless] He's gone. My heart's pounding. Isn't it fun?",
        "[triumphant] {boss} is down, darling. That was almost exciting.",
      },
      title_shown = {
        "[regal] Morrigan Aensland. Heir of Makai. Bored, until you.",
        "[playful] The castle doors are open, darling. Don't keep me waiting.",
      },
      morning = {
        "[sleepy] Morning, darling. Succubi don't do mornings. For you, once.",
        "[teasing] Up already? You barely let me sleep last night. [break] Talking. All that talking.",
        "[sleepy] {weekday} morning, darling. Coffee, then something exciting.",
      },
      region_arrived = {
        "[regal] Welcome to Makai, darling. Mind the bats, they like you.",
        "[pleased] You picked me. Of course you did. Everyone does, eventually.",
      },
      traveled = {
        "[amused] A new repo? Let's see if anything here can entertain me.",
        "[playful] Take my hand, darling. I'll fly us there.",
      },
      resting = {
        "[lazy] A break. Wonderful. I'll lie here looking decorative.",
        "[low] Rest your head on my lap, darling. Or on my chest... [clears throat, teasing] on my wings. They make a lovely pillow. Wings, I said.",
      },
      woke = {
        "[soft] You're back. I watched over you. Don't let it go to your head.",
        "[teasing] Awake? I was about to wake you my way. You'd have liked it.",
      },
      expedition = {
        "[hushed] Quiet now. Even the bats are holding their breath.",
        "[whisper] Off we go, darling. <whisper>Nobody follows us out here.</whisper>",
      },
      map_opened = {
        "[regal] All of Makai, darling. Point anywhere, it's yours.",
        "[sly] Every road on this map leads to my castle. I designed it that way.",
      },
      bestiary_opened = {
        "[bored] Everyone who ever bored me. Long list.",
        "[amused] Every Darkstalker who tried to catch me. Only you <emphasis>did</emphasis>.",
      },
      chronicle_opened = {
        "[nostalgic] Every night together, darling. Not one was boring.",
        "[low] Every night. That one under the full moon, when you had me against the... [clears throat, teasing] against the castle wall, for the view, it's a lovely view.",
      },
      message_written = {
        "[amused] A message on the floor? How quaint.",
        "[sly] Mine says try kissing, but with fangs. [break] Kidding. Mostly.",
      },
      claude_asked = {
        "[lazy] Ask it, darling. If the answer bores me, I'll say so.",
        "[sly] Go on, ask. I already know what you really want.",
      },
      claude_summoned = {
        "[amused] A new familiar? Cute. It can carry my things.",
        "[teasing] You summoned help, darling? Am I not enough?",
      },
      claude_waiting = {
        "[bored] It's waiting on you. I'd never make you wait.",
        "[playful] Answer it, darling. Then answer me.",
      },
      claude_compacted = {
        "[airy] It's forgetting the boring parts. Smart.",
        "[amused] Lighter now. Like me after a long night.",
      },
      claude_wrapped = {
        "[pleased] Long work, done. Show me, darling.",
        "[soft] It's finished. Come here and tell me all about it.",
      },
    },
  },
  -- Malevola, cast with Raven's voice: the Z-Team's deadpan demon, with a sword and a soft spot
  dispatch = {
    voice = "f9eb6364c86d428bb8b78dbdc44a176f",
    takes = {
      trial_started = {
        "[deadpan] Tests are running. I'll be over here. Brooding.",
        "[dry] Dispatch the tests, dispatcher. I'll stand by with the sword.",
      },
      trial_passed = {
        "[deadpan] All green. Hell is disappointed. I'm not.",
        "[low] Every test passed. Come to my place after shift, I'll take off my... [clears throat, unbothered] my horns. They come off. They don't, actually. Forget it.",
      },
      trial_failed = {
        "[unimpressed] Red. Classic. Somebody summon a better test.",
        "[soft] Hey. It failed, you didn't. I'd know, I'm a demon.",
      },
      committing = {
        "[dry] Writing your commit. In blood. Kidding. Ink.",
        "[deadpan] Hold still, I'm signing it. Demons are good with contracts.",
      },
      committed = {
        "[dry] Committed. That's a binding contract, dispatcher.",
        "[low] Committed. I don't do commitment. [break] For you, I'll make an exception.",
      },
      pushed = {
        "[deadpan] Pushed. It's out there now. Godspeed, or hellspeed.",
        "[dry] Sent it out on the call. It'll come back. Mostly.",
        "[deadpan] {branch} is out on the call, dispatcher. Try not to worry.",
      },
      pr_drafting = {
        "[bored] Writing your pull request. No exclamation marks. I have standards.",
        "[dry] I'll write it. You just sit there being the boss. It suits you.",
      },
      pr_opened = {
        "[deadpan] It's open. Reviewers, line up. I have a sword.",
        "[dry] Everyone can see it now. I hate being seen. Your work's fine though.",
        "[deadpan] Pull request {number}'s open. Anyone rude gets the sword.",
      },
      ci_passed = {
        "[flat] CI passed. I'm thrilled. This is my thrilled face.",
        "[low] Green, dispatcher. Clock out early and we'll go back to my lair and get... [clears throat, unbothered] get pizza. Lairs have pizza.",
      },
      ci_failed = {
        "[dry] CI failed. I've seen hellfire with better uptime.",
        "[soft] Breathe. I'll go stab the pipeline. Metaphorically.",
      },
      conflicts_cleared = {
        "[deadpan] Two branches fighting. I split the difference. With the sword.",
        "[dry] Conflicts gone. The Z-Team could learn something.",
      },
      lesson_started = {
        "[bored] Lesson time. Pay attention, I'm only doing this once.",
        "[dry] Sit. I'm teaching. Don't make it weird.",
      },
      solved = {
        "[flat] Correct. Good. Moving on.",
        "[soft] That was good, dispatcher. Really. Don't tell anyone I said that.",
      },
      solved_twice = {
        "[deadpan] Two in a row. Should I be worried?",
        "[dry] Twice. Okay, I'm a little impressed. A little.",
      },
      solved_thrice = {
        "[surprised] Three. Huh. You're actually good at this.",
        "[low] Three, dispatcher. You've earned a reward. My tail, around your... [clears throat, unbothered] around your coffee mug. It's a demon thing. It keeps it warm.",
      },
      solve_failed = {
        "[unbothered] Missed. Happens. Swing again.",
        "[soft] Not quite. Again. I'm not going anywhere.",
      },
      hint = {
        "[dry] You paid for a hint. Here. Look there. Don't say I never gave you anything.",
        "[whispering] <whisper>Right there, dispatcher.</whisper> [break] That was me being nice.",
      },
      lesson_done = {
        "[deadpan] That's the lesson. You survived. Most don't.",
        "[low] Shift's over. I do my best work after hours, dispatcher. <emphasis>Ask</emphasis> anyone.",
      },
      boss_appeared = {
        "[cold] New branch, and Shroud's already watching it. Of course he is.",
        "[protective] Shroud wants a piece of you? He goes through <emphasis>me</emphasis>.",
      },
      boss_felled = {
        "[flat] Shroud's down, every heart mended. I'd celebrate, but I don't.",
        "[soft] It's over. You okay? [break] Good. I wasn't worried.",
        "[flat] {boss} is down. I'd smile, but my face doesn't do that.",
      },
      title_shown = {
        "[deadpan] Malevola. Demon. Z-Team. Don't ask about the sword.",
        "[dry] You dispatched me, dispatcher. Bold choice. I respect it.",
      },
      morning = {
        "[groggy] Morning. Demons don't do mornings. Coffee. Black. Like my soul.",
        "[low] You're up. You looked cute asleep. [break] Forget I said that.",
        "[groggy] {weekday}. Coffee first, then I'll pretend to care.",
      },
      region_arrived = {
        "[deadpan] SDN, Z-Team, on call. Your call, dispatcher.",
        "[dry] You picked the demon. Interesting. Everyone else picks the nice ones.",
      },
      traveled = {
        "[dry] New repo. New call. Same sword.",
        "[deadpan] Moving out. I'll carry the sword, you carry the plan.",
      },
      resting = {
        "[flat] Break. Finally. I'll sit here looking menacing.",
        "[low] Lie down, dispatcher. I'll keep watch from on top of... [clears throat, unbothered] on top of the roof. Rooftop watch. Very standard.",
      },
      woke = {
        "[dry] You're back. I didn't wait up. [break] I waited up.",
        "[deadpan] You slept through two calls. I covered both. You owe me.",
      },
      expedition = {
        "[hushed] Radio silence. Just us and the work.",
        "[whisper] Heading out. <whisper>Nobody calls us for a while.</whisper>",
      },
      map_opened = {
        "[dry] The whole city. Pick a call, I'll take it.",
        "[deadpan] Every route on this map, and I've already scouted the dark alleys.",
      },
      bestiary_opened = {
        "[flat] Everything we put down. Long shift.",
        "[dry] None of them got under my skin. You did. It's red, so you can't tell.",
      },
      chronicle_opened = {
        "[soft] Every shift together. I kept count. Don't make it weird.",
        "[low] Every night after shift, dispatcher. Some nights we never made it past the bedroom... [clears throat, unbothered] the break room. The coffee was terrible.",
      },
      message_written = {
        "[deadpan] A message on the floor. Very helpful. I'll ignore it.",
        "[dry] Mine says demon ahead, therefore hug. [break] Don't.",
      },
      claude_asked = {
        "[dry] Ask it. If it lies, I'll know.",
        "[soft] Go on. I'm right here while it answers.",
      },
      claude_summoned = {
        "[deadpan] New hire on the team. I give it a week.",
        "[dry] Backup. Fine. I'll show it where the sword goes.",
      },
      claude_waiting = {
        "[flat] It's waiting on your call, dispatcher.",
        "[dry] It won't move without you. Relatable.",
      },
      claude_compacted = {
        "[deadpan] It's forgetting things on purpose. Healthy.",
        "[dry] Lighter now. Good, the team could use that.",
      },
      claude_wrapped = {
        "[flat] Long call, closed. Check the report.",
        "[soft] Done. You did good, dispatcher. Now rest.",
      },
    },
  },
}
