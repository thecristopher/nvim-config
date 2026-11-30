-- The takes Elizabeth in each role performs out loud through Fish Audio (core/voice/studio), two per moment,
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
        "[bored, leaning on her sword] Your tests are running. Let's see what crawls out of Limbo.",
        "[amused] Tests are running, malysh. Stand beside my throne. Close. I like you close.",
      },
      trial_passed = {
        "[cold, pleased] Every test passed, Cris. Limbo is disappointed. I am not.",
        "[pleased] All green, malysh. Tonight I keep you in my bed until... [clears throat] Until the next test run. Da. That.",
      },
      trial_failed = {
        "[flat] The tests failed. Nyet. That's not how we do things in my realm.",
        "[firm, fond] Red, malysh. Up. Fix it. I'll be watching, and I'm a harsh judge.",
      },
      committing = {
        "[dry] I'm writing your commit. In ink, not blood. This time.",
        "[smug] Drafting your commit, malysh. Hold still. I'm binding you to it. Figuratively.",
      },
      committed = {
        "[satisfied] Commit saved. In Limbo we call that a blood oath.",
        "[teasing] Committed, malysh. I do like a man who <emphasis>commits</emphasis>.",
      },
      pushed = {
        "[effortless] Your push went through the Stepping Disc. Don't wave. It's gone.",
        "[smirk] Pushed, malysh. One clean cut. That's all it ever takes with me.",
        "[smirk] {branch} went through the Stepping Disc, malysh. Clean cut.",
      },
      pr_drafting = {
        "[impatient] I'm drafting your pull request. Short. We don't explain ourselves.",
        "[low] Writing your PR, malysh. I'll tell them how hard you worked. They don't need the rest.",
      },
      pr_opened = {
        "[sardonic] Your PR is open. Like a portal, with fewer screaming demons. Probably.",
        "[sardonic] Pull request open, malysh. Let them come. I'll stand at the door with my sword.",
        "[sardonic] Pull request {number}, malysh. I'll guard the door with my sword.",
      },
      ci_passed = {
        "[dry] CI passed. Piotr would cry. He cries at everything.",
        "[possessive] Pipeline's green, malysh. Tonight I open a disc straight to my bedr... [clears throat] To the next battle. Obviously.",
      },
      ci_failed = {
        "[irritated] CI failed. Someone summoned demons into the pipeline.",
        "[stern] The pipeline fell, malysh. I don't like disappointment. Fix it, and I'll forgive you.",
      },
      conflicts_cleared = {
        "[dismissive] Merge conflicts banished. Back to Limbo, all of them.",
        "[smirk] Two branches fighting over one throne, malysh. I settled it. I always do.",
      },
      lesson_started = {
        "[stern] Lesson time. Sit. Limbo was a patient teacher. I am not.",
        "[wicked] Today's lesson is with me, malysh. Kitty went easy on you. <whisper>I won't.</whisper>",
      },
      solved = {
        "[curt] Exercise solved. Clean cut. Next demon.",
        "[warm, for once] You solved it, malysh. Good. I may even smile.",
      },
      solved_twice = {
        "[approving] Two exercises in a row. Da. Keep going.",
        "[approving] Twice, malysh. Don't get cocky. [break] All right. A little.",
      },
      solved_thrice = {
        "[hiding being impressed] Three in a row. Even Belasco never got that far with me.",
        "[impressed] Three, malysh. Kneel, I want to rewa... [clears throat] I'll knight you. With the sword. The sword, Cris.",
      },
      solve_failed = {
        "[cold] That submit failed. Nyet. Back to Limbo. Again.",
        "[dry] Wrong answer, malysh. That's a mark against you. I keep a list.",
      },
      hint = {
        "[grudging] You bought a hint, Cris. Fine. I'll peek through a disc. Look there.",
        "[close to his ear] A hint, malysh? Then <emphasis>ask</emphasis> nicely. [break] Better. Look there.",
      },
      lesson_done = {
        "[dry] Lesson's over, Cris. You survived. Most of my students don't.",
        "[possessive] Class dismissed, malysh. Except you. You stay after and take off your... [clears throat] Your coat. It's warm in Limbo.",
      },
      boss_appeared = {
        "[icy, drawing the Soulsword] Belasco is here. He wants my throne. He gets neither.",
        "[contempt] Belasco again, malysh. He thinks he owns me. Only one man comes close.",
      },
      boss_felled = {
        "[cold triumph] Belasco is down, Cris. Every heart mended. He met the Darkchild.",
        "[dark smile] The boss is on the floor, malysh. Where he belongs.",
        "[cold triumph] {boss} met the Darkchild. He won't get up.",
      },
      title_shown = {
        "[ominous] Limbo. Abandon hope. Or don't. I like it when they hope.",
        "[regal] My realm, malysh. My rules, my sword. You're my guest. Behave. Mostly.",
      },
      morning = {
        "[groggy, dry] Morning, Cris. First time in the editor. The demons are asleep. Unlike me.",
        "[smirk] You opened Neovim, malysh. You look rested, Cris. I'll fix that. With work. Lots of it.",
        "[groggy, dry] {weekday} morning, malysh. The demons sleep in. I don't get to.",
      },
      region_arrived = {
        "[regal] You chose Limbo, Cris. I am Magik, Sorceress Supreme. Wipe your feet.",
        "[playful danger] Welcome to my realm, malysh. The demons bite, Cris. I bite <emphasis>harder.</emphasis>",
      },
      traveled = {
        "[brisk] New repo. Through the disc. Don't let go of my hand.",
        "[amused] Switching repos, malysh? Wherever my disc opens, you come with me.",
      },
      resting = {
        "[lazy] The editor is idle. Even Limbo needs a minute of silence.",
        "[low] Taking a break, malysh? I'll open a disc somewhere with a big soft be... [clears throat] A big soft chair. For reading.",
      },
      woke = {
        "[dry] You're back, Cris. Time runs strange in Limbo. You were gone a minute. Or a year.",
        "[satisfied] Back, malysh. I watched you sleep. I almost woke you up the fun wa... [clears throat] With coffee. Coffee, Cris.",
      },
      expedition = {
        "[hushed] Expedition starting. Even the demons hold their breath.",
        "[whisper] We're heading out, malysh. <whisper>Not a sound.</whisper>",
      },
      map_opened = {
        "[proud] The map. Every corner of Limbo belongs to me.",
        "[purring] Every corner of this map is mine, malysh. You included.",
      },
      bestiary_opened = {
        "[cold amusement] The bestiary. Every demon I sent home. Belasco would be jealous.",
        "[smug] Every creature that tried to tame me, malysh. Only you got close.",
      },
      chronicle_opened = {
        "[rare softness] Our chronicle. Every night in my realm. Don't tell Piotr I kept count.",
        "[rare softness] Our chronicle, malysh. Every night together. Especially the one when you tied... [clears throat] Don't tell Piotr I kept count.",
      },
      message_written = {
        "[dry] A message on the floor. For whoever is stupid enough to follow.",
        "[wicked] You left a message, malysh. Mine says, tonight, my room, wear noth... [clears throat] Wear something nice. Formal.",
      },
      claude_asked = {
        "[reluctant] Fine, I'll review it. Belasco taught me to find every weak spot.",
        "[amused] Reviewing your PR, malysh. Don't worry. I'm gentler with code than with demons.",
      },
    },
  },
  -- Scarlet Witch, as Marvel Rivals plays her: chaos magic holding a broken timestream together
  westview = {
    voice = "0dc74c8ebf83432290d6f454ff4e0db9",
    takes = {
      trial_started = {
        "[focused] Your tests are running. Chaos Control, steady. Let's see what reality makes of them.",
        "[sultry] Running the tests, love. I'll float right here and watch you work.",
      },
      trial_passed = {
        "[proud] Every test passed, Cris. Reality holds. That's my chaos keeping it together.",
        "[playful] All green, love. MVP screen, and you're on it. Tonight the victory pose is in my be... [clears throat] In my lobby. My lobby, Cris.",
      },
      trial_failed = {
        "[steady] The tests failed. The timestream wobbles. I've held worse together.",
        "[teasing] Red, love. Even I miss a Chthonian Burst. Run it back with me.",
      },
      committing = {
        "[focused] I'm writing your commit. Every word sealed, like a Dark Seal.",
        "[smiling] Writing your commit, love. I'll sign it in scarlet. Our little secret.",
      },
      committed = {
        "[tender] Commit saved. One more anchor holding this reality in place.",
        "[intimate] Committed, love. No erasing that. I wouldn't change a thing.",
      },
      pushed = {
        "[confident] Your push is out. Sent through the timestream, straight to the remote.",
        "[amused] Pushed, love. Out there they call it a payload. [small laugh] In here we call it date night.",
        "[confident] {branch} is through the timestream, love. Nothing Doom can do about it.",
      },
      pr_drafting = {
        "[measured] I'm drafting your pull request. Clear words. Chaos stays out of this one.",
        "[sly] Writing the PR, love. I'll leave out the part where you needed me.",
      },
      pr_opened = {
        "[proud] Your pull request is open. Let the whole team see the play.",
        "[playful] PR's open, love. Everyone's spectating. [small laugh] I like an audience. Sometimes.",
        "[proud] Pull request {number} is open, love. Queue's popped. Let them review.",
      },
      ci_passed = {
        "[delighted] CI passed. Victory. Clean match, no respawns.",
        "[suggestive] The pipeline's green, love. Dinner first, then I put on the red lingeri... [clears throat] The red cape. The new skin. For the match.",
      },
      ci_failed = {
        "[steady] CI failed. The pipeline broke, not you. Regroup, then we push again.",
        "[soothing] The pipeline broke, love. Come here, Cris. Tea, a blanket, and me. Then we run it back.",
      },
      conflicts_cleared = {
        "[relieved] Merge conflicts gone. Two timelines, one reality again.",
        "[satisfied] Two branches fighting over one file, love. I bent them back together. Chaotic Bond.",
      },
      lesson_started = {
        "[gentle mentor] Today's lesson. Even chaos magic starts with the basics. Watch closely.",
        "[sultry] Training room, love. You do <emphasis>exactly</emphasis> what I say. Mostly.",
      },
      solved = {
        "[soft laugh] You solved it. No chaos needed. Just you.",
        "[approving] Exercise solved, love. Good boy. [small laugh] Sorry. Good job.",
      },
      solved_twice = {
        "[impressed] Two in a row. Double kill. I didn't even touch it.",
        "[teasing] Two clean takedowns, love. You're very good with your hands today.",
      },
      solved_thrice = {
        "[guilty smile] Three in a row. Okay, maybe I bent reality. Just a little.",
        "[breathless] Triple, love! Tonight's victory lap has no rules, no cloth... [clears throat] No cooldowns. No cooldowns, Cris.",
      },
      solve_failed = {
        "[patient] That submit missed. Every Burst misses sometimes. Again.",
        "[warm, slow] Wrong answer, love. Again, slower. [break] I'll guide your hands.",
      },
      hint = {
        "[conspiratorial] You bought a hint, Cris. A whisper from the Darkhold. Right there.",
        "[low] Here's your hint, love. <whisper>A little lower.</whisper> There.",
      },
      lesson_done = {
        "[content] Lesson's done, Cris. Good match. Same time tomorrow.",
        "[sultry] That's the lesson, love. The after party is in our bedroo... [clears throat] In the lobby. Custom match. Behave.",
      },
      boss_appeared = {
        "[tense] Doom 2099. He wants the timestream. He'll have to go through my chaos first.",
        "[jealous] Doom's eyeing you, love. [break] Nobody puts a hex on you but <emphasis>me</emphasis>.",
      },
      boss_felled = {
        "[fierce, then calm] Doom's down, Cris. Every heart mended. Pure chaos.",
        "[breathless] The perfect hex, love. Your hearts are full. Mine's still racing.",
        "[fierce, then calm] {boss} is down, Cris. Pure chaos. Nobody touches what's ours.",
      },
      title_shown = {
        "[commanding] The timestream is cracking. Chaos magic holds it together. Today, that's me.",
        "[intimate] My stage tonight, love. One viewer only, and a very red costume.",
      },
      morning = {
        "[sunny] Good morning, Cris. First time in the editor today. Coffee first, then we queue up.",
        "[sleepy, flirty] You opened Neovim, love. You look good in my sheets, Cris. Coffee, or five more minutes?",
        "[sunny] Happy {weekday}, love. Coffee's on. Then we queue up.",
      },
      region_arrived = {
        "[confident] You picked the Scarlet Witch, Cris. Chaos magic, at your command. Today.",
        "[playful] You chose me, love. Wanda Maximoff, main pick. [break] Don't you dare swap me out.",
      },
      traveled = {
        "[gentle] New repo. New map. Yggsgard, Tokyo 2099, it doesn't matter. Hold my hand.",
        "[amused] Switching repos, love? New map, new skin. You'll like this one.",
      },
      resting = {
        "[soft] The editor's resting. Between matches. I'll float here a while.",
        "[low] Taking a break, love? A long one. Long enough to take you upsta... [clears throat] To take a walk. Outside. Fresh air.",
      },
      woke = {
        "[tender] You're back, Cris. I held the timestream still for you.",
        "[teasing] Back at the keyboard, love. I watched you sleep and had very unholy thou... [clears throat] Thoughts about lunch. Lunch, Cris.",
      },
      expedition = {
        "[hushed] Expedition starting. Mystic Projection. Nobody sees us, nobody hears us.",
        "[whisper] Quiet, love. <whisper>Just you and me, and no spectators.</whisper>",
      },
      map_opened = {
        "[focused] The map. Every point, every flank. I know where they'll come from.",
        "[sly] The map, love. Every route ends at the same place. My room. I like that one best.",
      },
      bestiary_opened = {
        "[proud] The bestiary. Everyone Doom sent through the timestream. All erased.",
        "[possessive] Every villain who wanted you, love. Reality Erasure. All of them.",
      },
      chronicle_opened = {
        "[nostalgic] Our chronicle. Every match we've won together. I'd replay them all.",
        "[smiling] Every night, love. Even the ones nobody could stream, like the one on the kitchen coun... [clears throat] The cooking stream. Lovely stream.",
      },
      message_written = {
        "[sweet] A message on the floor. Like a ping for the team.",
        "[playful] You left a note, love. Mine says, come upstairs, I'm not wearing any... [clears throat] Any shoes. The floor's cold. That's all.",
      },
      claude_asked = {
        "[focused] I'll review your PR myself. Chaos reads everything. Nothing slips past me.",
        "[amused] Reviewing your PR, love. I want this play to hit <emphasis>just</emphasis> right.",
      },
    },
  },
  -- Ada
  separate_ways = {
    voice = "a211b99d46894b6ca652f6ff2cee84f1",
    takes = {
      trial_started = {
        "[cool] Your tests are running. Let's see who's been lying to us.",
        "[teasing] Running the tests, handsome. Don't hold your breath.",
      },
      trial_passed = {
        "[dry] Every test passed, Cris. I told Luis you'd manage. He owes me ten pesetas.",
        "[flirting] Clean run, handsome. Maybe I'll stay the night and let you unzip this dre... [clears throat] Let you buy me dinner. Somewhere nice.",
      },
      trial_failed = {
        "[unbothered] The tests failed. Lucky for you, I always have a plan B.",
        "[mock pout] Failing already, handsome? I expected more from you, Cris.",
      },
      committing = {
        "[low] I'm writing your commit. Watch the door. I don't like witnesses.",
        "[sly] Drafting the commit, handsome. Hold still. I like my signatures clean.",
      },
      committed = {
        "[crisp] Commit's in. In and out. No witnesses.",
        "[satisfied] Committed, handsome. Now I've got something on you. I'll collect.",
      },
      pushed = {
        "[vanishing] Your push is out. And I was never here.",
        "[playful] Pushed, handsome. Smooth exit. I'm good at those.",
        "[playful] {branch} slipped out clean, handsome. I taught you that.",
      },
      pr_drafting = {
        "[businesslike] I'm drafting your PR. Wesker likes them short. So do I.",
        "[smirk] Writing the pull request, handsome. Leaving out the part where you begged.",
      },
      pr_opened = {
        "[cool] Your pull request is open. Let's see who bites first.",
        "[sultry] PR's open, handsome. Let them stare. I already know how it ends.",
        "[cool] Pull request {number}. Let's see who bites first.",
      },
      ci_passed = {
        "[pleased] CI passed. Smooth. Almost as smooth as me.",
        "[low] Pipeline's green, handsome. Business first. Then you, me, and that hotel be... [clears throat] That hotel bar. Martinis. Professional.",
      },
      ci_failed = {
        "[sharp] CI caught it. Sloppy. That's not like you.",
        "[teasing] CI caught you, handsome. I never get caught, Cris. Unless I want to.",
      },
      conflicts_cleared = {
        "[dismissive] Merge conflicts cleared. Nobody plays my part but me.",
        "[cool] Two branches, one exit, handsome. I took the better one.",
      },
      lesson_started = {
        "[crisp] Today's lesson. Pay attention. I don't repeat myself.",
        "[commanding] Lesson starts now, handsome. Hands where I can see them.",
      },
      solved = {
        "[dry praise] Exercise solved. Leon takes three tries for that one.",
        "[low] You solved it, handsome. Keep that up and I might let you catch me.",
      },
      solved_twice = {
        "[mild surprise] Two in a row. You're full of surprises.",
        "[amused] Two, handsome. I like you confident. [break] And a little nervous.",
      },
      solved_thrice = {
        "[warning smile] Three in a row. Careful. I could get used to this.",
        "[slow] Three, handsome. You win a prize. It's red, and it unzips in the ba... [clears throat] It's a red envelope. With intel. Don't get ideas.",
      },
      solve_failed = {
        "[light] That submit missed. Happens to the best. Don't make it a habit.",
        "[teasing] Wrong answer, handsome. Try harder. I don't come cheap.",
      },
      hint = {
        "[conspiratorial] You bought a hint, Cris. You owe me one. Look behind the obvious.",
        "[whispering] Here's your hint, handsome. <whisper>Follow the grappling line.</whisper> It ends where I am.",
      },
      lesson_done = {
        "[detached] Lesson's done, Cris. Same time tomorrow. If I feel like it.",
        "[leaving] Class is over, handsome. Next lesson's private. Bring nothing. Wear noth... [clears throat] Wear something dark. It's a night mission.",
      },
      boss_appeared = {
        "[irritated] Pesanta's here. Big, ugly, and in my scene. Stay out of my line of fire.",
        "[dry] Pesanta wants a piece of you, handsome. Get in line. I was here first.",
      },
      boss_felled = {
        "[businesslike] Pesanta's down, Cris. Every heart mended. I keep the amber, you keep the credit.",
        "[satisfied] Boss is down, handsome. You're out of breath. It suits you.",
        "[satisfied] {boss} is down, handsome. I keep the amber, you keep the credit.",
      },
      title_shown = {
        "[smooth] Separate Ways. Different paths, same ending. Me, one step ahead.",
        "[sultry] Separate Ways, handsome. We split up. We always end up in the same room.",
      },
      morning = {
        "[aloof] Opening the editor this early, Cris? You must like me.",
        "[teasing] Morning, handsome. First time in Neovim today, Cris. You were up before I left. I noticed.",
        "[teasing] {weekday} already, handsome. You were up before me. I noticed.",
      },
      region_arrived = {
        "[mysterious] You picked Separate Ways, Cris. Ada Wong. Today, I work for you.",
        "[low] You chose me, handsome. Good choice, Cris. Now do exactly as I say.",
      },
      traveled = {
        "[cool] New repo. Don't look so surprised to see me there.",
        "[amused] Switching repos, handsome? I know every dark corner. Want the tour?",
      },
      resting = {
        "[relaxed] Editor's idle. I'll keep watch.",
        "[low] Taking a break, handsome? Lie back. I'll get on top of... [clears throat] On top of the situation. I'll keep watch.",
      },
      woke = {
        "[dry] Back at the keyboard, Cris? Don't make napping a habit.",
        "[smirk] You're back, handsome. I watched you sleep, thinking about what I'd do to y... [clears throat] To your code. Reviews. Code reviews.",
      },
      expedition = {
        "[clipped] Expedition. Radio silence. Quick and clean.",
        "[whisper] Radio off, handsome. <whisper>Nobody hears what happens next.</whisper>",
      },
      map_opened = {
        "[confident] The map. I already know three ways out.",
        "[sly] Three ways out on this map, handsome. And one way into my room.",
      },
      bestiary_opened = {
        "[cool] The bestiary. Every villain who got in our way. Short list.",
        "[dry] Every man who tried to pin me down, handsome. Only one managed.",
      },
      chronicle_opened = {
        "[guarded] Our chronicle. Every job we pulled. Not bad for strangers.",
        "[low] Every night together on paper, handsome. The real version is classified. Especially that night in Madri... [clears throat] The Madrid file. Classified.",
      },
      message_written = {
        "[cool] A message on the floor. Unsigned, I hope.",
        "[sultry] You left a note, handsome. I'll leave mine in lipstick. On your neck. [clears throat] On your mirror. Mirror.",
      },
      claude_asked = {
        "[clipped] I'll review it. I read files for a living. Don't ask whose.",
        "[teasing] Reviewing your PR, handsome. Relax. You're still my favorite asset.",
      },
    },
  },
  -- Shadowheart
  moonrise_towers = {
    voice = "9c23004e059f43c0bca8cbbdfa0a0d3a",
    takes = {
      trial_started = {
        "[dry prayer] Your tests are running. Selûne, now would be nice.",
        "[sardonic] Running the tests. If something breaks, I'll heal it. Grudgingly.",
      },
      trial_passed = {
        "[grudging] Every test passed, Cris. Fine. I'm impressed. Don't let it go to your head.",
        "[warm, low] All green. Selûne smiles on you. I might too, later, without the ro... [clears throat] Without the sarcasm. I meant sarcasm.",
      },
      trial_failed = {
        "[sighing] The tests failed. Sit down. Let me see the wound.",
        "[sly] Red, Cris. Take off the armor and sit. Let me see where it hurts.",
      },
      committing = {
        "[dry] I'm writing your commit. Unlike Shar's secrets, this one we keep.",
        "[teasing] Drafting the commit. Some vows are spoken in temples. This one, in a tent.",
      },
      committed = {
        "[sardonic] Commit saved. More loyal than some clerics I could name.",
        "[soft] Committed. More loyal than most clerics. Like you.",
      },
      pushed = {
        "[gentle] Your push is out. May the moonlight find it a path.",
        "[dry] Pushed. The moon's out. Walk with me, if you must.",
        "[dry] {branch} is out. May the moonlight find it a path. Or not. It's fine.",
      },
      pr_drafting = {
        "[wry] I'm drafting your pull request. Let's hope the reviewers are merciful.",
        "[low] Writing your PR. Mercy is my specialty. Let's hope the reviewers share it.",
      },
      pr_opened = {
        "[dry] Your PR is open. Let them judge. I already have. It's good. Don't quote me.",
        "[sly] PR's open. They'll inspect every inch. I already did. Thoroughly.",
        "[dry] Pull request {number} is open. I already judged it. It's good. Don't quote me.",
      },
      ci_passed = {
        "[grudging] CI passed. By the moonlight, you actually did it.",
        "[low] Pipeline's green. Come to my tent, I'll take off the... [clears throat] The armor. Yours. To check for wounds. Medically.",
      },
      ci_failed = {
        "[weary] CI failed. Another curse. We've broken worse than a pipeline.",
        "[dry] The pipeline broke, Cris. That calls for a punishment. Extra prayers. Probably.",
      },
      conflicts_cleared = {
        "[satisfied] Merge conflicts settled. Shar and Selûne could never manage that.",
        "[smirk] Dark and light, tangled together, finally at peace. Fancy that.",
      },
      lesson_started = {
        "[stern] Today's lesson. Pay attention. I'm not repeating myself to a goblin.",
        "[strict] Lesson starts now. Every mistake earns a mark. I keep count.",
      },
      solved = {
        "[grudging] Exercise solved. Hm. Not bad.",
        "[low] You solved it. Hm. I'm almost impressed.",
      },
      solved_twice = {
        "[suspicious] Two in a row. Trying to impress me? [break] It's working. A little.",
        "[amused] Two. Careful. I reward devotion.",
      },
      solved_thrice = {
        "[exasperated smile] Three in a row. Fine. I'm impressed. Happy now?",
        "[low] Three, Cris. You've earned a blessing. Kneel. [break] Not like that. [clears throat] Like a cleric. Head down. Honestly.",
      },
      solve_failed = {
        "[wincing] That submit stung. Hold still. I'll heal it, then you try again.",
        "[dry] Wrong answer. Shar would whip you. I'll just make you wait.",
      },
      hint = {
        "[conspiratorial] You bought a hint, Cris. Don't tell Lae'zel I helped. There.",
        "[whispered] Your hint. <whisper>Gently.</whisper> Right there. You always need guidance in the dark.",
      },
      lesson_done = {
        "[soft, grudging] Lesson's done, Cris. You did well. Don't make me say it twice.",
        "[low] Lesson's over. Astarion's out hunting. The tent's ours, we could finally... [clears throat] Finally get some reading done. Scripture.",
      },
      boss_appeared = {
        "[tense] Ketheric Thorm is here. Of course he wants the spotlight. Stay behind me.",
        "[cold] Ketheric's after you. He'll die trying to touch what's mine.",
      },
      boss_felled = {
        "[tired, wry] Ketheric's dead, Cris. Every heart mended. I wasn't in the mood to heal you again.",
        "[dry, soft] The boss is down and you're bleeding. Again. [break] Come here. Don't make it weird.",
        "[tired, wry] {boss} is dead. And you're bleeding again. Come here.",
      },
      title_shown = {
        "[ominous] Moonrise Towers. Leave the light behind. You won't need it.",
        "[low] Moonrise Towers. The dark isn't scary here. Not with me in it.",
      },
      morning = {
        "[dry, caring] Morning, Cris. First time in the editor today, and you look terrible. Come here.",
        "[smirk] You opened Neovim, Cris. You were very devoted last night. To your prayers. Naturally.",
        "[dry, caring] {weekday} morning, and you look terrible. Come here.",
      },
      region_arrived = {
        "[guarded] You chose Moonrise Towers, Cris. Shadowheart. Cleric, skeptic, yours.",
        "[sardonic] You picked me again, Cris. One day you'll admit why.",
      },
      traveled = {
        "[alert] New repo. Keep your weapon close, and me closer.",
        "[sly] Switching repos? Same tent. I hope you packed the good bedroll.",
      },
      resting = {
        "[soft] The editor's idle. Long rest. Sit by the fire.",
        "[low] Long rest. Lie down. I'll tend to every wound with my li... [clears throat] With healing word. A spell. It's a spell.",
      },
      woke = {
        "[gentle] You're back, Cris. You were mumbling about owlbears.",
        "[amused] Back at the keyboard, Cris. I was enjoying the view of your... [clears throat] Of the moon. Through the tent. Lovely moon.",
      },
      expedition = {
        "[hushed] Expedition starting. Silence. Even Shar would approve.",
        "[whisper] We're heading out. <whisper>The night belongs to us.</whisper>",
      },
      map_opened = {
        "[knowing] The map. Moonrise is a maze, but I know its darkest corners.",
        "[low] I know every dark corner on this map. Every single one.",
      },
      bestiary_opened = {
        "[proud] The bestiary. Every villain we put down. I healed you through all of them.",
        "[dry] Every monster we've faced. None of them had your stamina.",
      },
      chronicle_opened = {
        "[dry, soft] Our chronicle. Every night under the moon with you. You snored through most of them.",
        "[teasing] Every night we've had, Cris. Some I'd confess. The one by the river I'd only confess wearing noth... [clears throat] Never. That one, never.",
      },
      message_written = {
        "[wry] A message on the floor. Something helpful, for once. Not like Astarion's.",
        "[sly] You left a message. Mine says, try praying, on your knees, in my te... [clears throat] In the temple. Temple.",
      },
      claude_asked = {
        "[firm] I'll review it myself. Not Shar's eyes. Never again.",
        "[amused] Reviewing your PR. Don't sulk. You're still the only one I confess to.",
      },
    },
  },
  -- Psylocke, played as Kwannon
  danger_room = {
    voice = "fb89e1ed27b6409da8648554f15ae8fb",
    takes = {
      trial_started = {
        "[quiet, precise] Your tests are running. A ninja waits without moving. Hai.",
        "[low, amused] Running the tests, anata. You're thinking about me again. Focus. [break] Later.",
      },
      trial_passed = {
        "[calm pride] Every test passed, Cris. Yoshi. One draw, one cut.",
        "[low] All green, anata. I've seen how you want to celebrate. On my futo... [clears throat] With tea. Green tea. Hai.",
      },
      trial_failed = {
        "[composed] The tests failed. A blade dulls. You sharpen it. Again.",
        "[teasing] Red, anata. Your mind wandered, Cris. I know where it went. Flattering.",
      },
      committing = {
        "[crisp] I am writing your commit. Few words. The Hand never left notes.",
        "[sly] Drafting the commit, anata. And no, that thought doesn't go in the message.",
      },
      committed = {
        "[cool] Commit saved. Sheathe the katana.",
        "[low] Committed, anata. I felt how proud you were.",
      },
      pushed = {
        "[precise] Your push is out. One draw, one cut, done.",
        "[purring] Pushed, anata. Clean, fast, deep. My favorite kind of strike.",
        "[precise] {branch} is out, anata. One draw, one cut.",
      },
      pr_drafting = {
        "[dry] I am drafting your pull request. Short. Like a death poem.",
        "[amused] Writing your PR, anata. I could tell them what you were really thinking. I won't.",
      },
      pr_opened = {
        "[knowing] Your PR is open. I already read the reviewers. They will approve.",
        "[sly] PR's open, anata. Everyone sees your work. Only I see inside your head.",
        "[knowing] Pull request {number}. I already read the reviewers. They'll approve.",
      },
      ci_passed = {
        "[pleased] CI passed. Precise. Sugoi.",
        "[low] Pipeline's green, anata. Tonight the kimono comes o... [clears throat] Comes out of the closet. For the festival. We're going to a festival.",
      },
      ci_failed = {
        "[calm] CI failed. Breathe, Cris. We find the weak point, and we cut.",
        "[teasing] The pipeline broke, anata. You're tense, Cris. I can feel it. I know where to press. Shiatsu.",
      },
      conflicts_cleared = {
        "[cool] Merge conflicts resolved. Two blades. One edge.",
        "[smirk] Two branches fighting, anata. I slipped into both heads and made them agree.",
      },
      lesson_started = {
        "[sensei] Today's lesson. Bow, then begin. I will know if your mind wanders.",
        "[strict] Training starts now, anata. Eyes on the blade. [break] Not on me.",
      },
      solved = {
        "[curt] Exercise solved. Clean cut.",
        "[soft] You solved it, anata. Keep that focus, and I'll reward it.",
      },
      solved_twice = {
        "[approving] Two in a row. Yoshi. Your blade is sharp today.",
        "[amused] Two, anata. You're showing off for me. I can hear it.",
      },
      solved_thrice = {
        "[rare warmth] Three in a row. Even the masters of the Hand would bow.",
        "[low] Three, anata. I've seen the reward you want. Hai, all of it, tonight, i... [clears throat] In the dojo. Sparring. Fully clothed.",
      },
      solve_failed = {
        "[patient] That submit missed. Again. A hundred cuts, then a thousand.",
        "[low] Close, anata. Submit again. <slow>Slowly.</slow>",
      },
      hint = {
        "[quiet] You bought a hint, Cris. Let me in your mind a moment. There.",
        "[whispering] Your hint, anata. <whisper>Let me in.</whisper> [break] Look there.",
      },
      lesson_done = {
        "[satisfied] Lesson's over, Cris. Good form. Tomorrow we sharpen it.",
        "[sly] Class dismissed, anata. Very good form. Show me that form tonight, on the fu... [clears throat] On the tatami. The training mat. Katas.",
      },
      boss_appeared = {
        "[cold] Mister Sinister. He made me a weapon once. Never again.",
        "[contempt] Sinister wants to see inside your head, anata. That privilege is <emphasis>mine</emphasis>.",
      },
      boss_felled = {
        "[cool triumph] Sinister is down, Cris. Every heart mended. The psychic katana never misses.",
        "[breathless] The boss is down, anata. Your pulse is racing. Lovely.",
        "[cool triumph] {boss} is down, anata. The psychic katana never misses.",
      },
      title_shown = {
        "[elegant] The Danger Room. Draw your blade.",
        "[low] The Danger Room, anata. Tonight the only danger is me.",
      },
      morning = {
        "[quiet] Ohayou, Cris. First time in the editor today. Your mind is clear. Rare.",
        "[teasing] Ohayou, anata. You opened Neovim, Cris. Your thoughts are loud this morning. And rather naughty.",
        "[quiet] Ohayou, anata. {weekday}, and your mind is clear. Rare.",
      },
      region_arrived = {
        "[formal] You chose the Danger Room, Cris. Kwannon. Psylocke. Mind the lasers.",
        "[sly] You picked me, anata. I knew, Cris. I put the idea there myself.",
      },
      traveled = {
        "[calm] New repo. I already read every mind in it.",
        "[amused] Switching repos, anata? Everyone here is boring. Except you.",
      },
      resting = {
        "[gentle] The editor is idle. Close your eyes. Let your mind rest.",
        "[low] Taking a break, anata? Close your eyes. In your head I'm untying my sa... [clears throat] My sandals. Training sandals.",
      },
      woke = {
        "[soft] You're back, Cris. You rested well. I made sure of it.",
        "[smirk] Back at the keyboard, anata. You dreamt of me, Cris. I was there. You were very... [clears throat] Very polite. A gentleman.",
      },
      expedition = {
        "[serene] Expedition starting. Silence. Like a shadow on the roof.",
        "[whisper] We're heading out, anata. <whisper>I'll speak straight into your head.</whisper>",
      },
      map_opened = {
        "[tactical] The map. Every exit, every blind spot.",
        "[sly] Every blind spot on this map, anata. Perfect places to corner you.",
      },
      bestiary_opened = {
        "[cool] The bestiary. Every enemy we cut down. None saw the blade.",
        "[dry] Every mind I've broken, anata. Yours I'd rather bend.",
      },
      chronicle_opened = {
        "[fond] Our chronicle. Every session, every scar. All worth it.",
        "[low] Every night we shared, anata. I felt them from both sides. Twice the plea... [clears throat] Twice the training. Double sessions. Hai.",
      },
      message_written = {
        "[dry] A message on the floor. A ninja leaves none. You may.",
        "[teasing] You left a note, anata. Mine is in your head. It says, my room, tonight, noth... [clears throat] Nothing. It says nothing. Ninjas leave no notes.",
      },
      claude_asked = {
        "[crisp] I will read your PR. My mind sees what yours missed.",
        "[amused] Reviewing your PR, anata. Your code is open to me. Your mind is more interesting.",
      },
    },
  },
  -- Triss, cast with Shadowheart's voice: a Dryleaf brawler, cocky with bugs, soft with him
  limgrave = {
    voice = "9c23004e059f43c0bca8cbbdfa0a0d3a",
    takes = {
      trial_started = {
        "[cocky, cracking knuckles] Tests are running. Visions of red? Nah. Let them come.",
        "[soft] Running the tests, Tarnished. Summon sign's down. Touch it. I'll come punching.",
      },
      trial_passed = {
        "[smug] Every test passed, Cris. One punch, all down. Told you.",
        "[low] All green, Tarnished. I'll light the grace, you take off my arm... [clears throat] Your armor. Yours. To rest.",
      },
      trial_failed = {
        "[blunt] The tests failed? Weak. Hold still, I'm punching them again.",
        "[soft] Red, Tarnished. Hey. It hit you first. I'll hit back for both of us.",
      },
      committing = {
        "[blunt] I'm writing your commit. Short. Like a jab.",
        "[gentle] Drafting the commit, Tarnished. Your words. I just keep the rhythm.",
      },
      committed = {
        "[satisfied] Commit saved. Locked in tighter than my guard.",
        "[soft] Committed, Tarnished. I'm proud of you. Don't spread that around.",
      },
      pushed = {
        "[fierce] Your push is out. Straight jab, no windup.",
        "[low] Pushed, Tarnished. Torrent's waiting. Ride well. Come back to me.",
        "[fierce] {branch} is out, Tarnished. Clean hit. I felt it land.",
      },
      pr_drafting = {
        "[blunt] I'm drafting your pull request. No fluff. Fluff gets punched.",
        "[dry] Writing your PR, Tarnished. Liar ahead. Treasure ahead. [break] Me, ahead.",
      },
      pr_opened = {
        "[cocky] Your PR is open. Any reviewer wants a fight, they fight me.",
        "[soft] PR's open, Tarnished. Let them judge it. I already like it. I like you more.",
        "[cocky] Pull request {number} is open. Reviewers, line up. One at a time.",
      },
      ci_passed = {
        "[laughing] CI passed! The pipeline never stood a chance.",
        "[low] Pipeline's green, Tarnished. Great runes restored. Now the ca... [clears throat] The grace. We sit at the grace.",
      },
      ci_failed = {
        "[fierce] CI failed? Be wary of pipeline. Dryleaf Seal, then fists.",
        "[gentle] The pipeline broke, Tarnished. Your flasks are empty. Come here. I'll refill them.",
      },
      conflicts_cleared = {
        "[smug] Merge conflicts gone. Two heads, therefore knock together.",
        "[soft] The fog lifted, Tarnished. Two paths. One road. Ours.",
      },
      lesson_started = {
        "[blunt] Today's lesson. First off, stance. Then, fists.",
        "[gentle] Lesson time, Tarnished. I go hard on the code. Easy on you.",
      },
      solved = {
        "[cocky] Exercise solved. Praise the fist.",
        "[soft] You solved it, Tarnished. That was all you. I just watched. Proudly.",
      },
      solved_twice = {
        "[grinning] Two in a row. That's a combo.",
        "[low] Two, Tarnished. Your footwork's getting good. Dane would notice.",
      },
      solved_thrice = {
        "[laughing] Three in a row! Not maidenless anymore.",
        "[low] Three, Tarnished. You've earned a maiden. The cave, then... [clears throat] The treasure. The cave treasure.",
      },
      solve_failed = {
        "[blunt] That submit failed. Didn't expect hole. Get up, swing again.",
        "[gentle] Wrong answer, Tarnished. Hey. Breathe. I'm right here. Again.",
      },
      hint = {
        "[smug] You bought a hint, Cris. Fine. I point, you punch. There.",
        "[whispering] Your hint, Tarnished. <whisper>Try finger, but hole.</whisper> [break] No. Look there.",
      },
      lesson_done = {
        "[satisfied] Lesson's done, Cris. Good fight. Rest here.",
        "[low] Lesson's over, Tarnished. The grace is warm and I'm not wearing any... [clears throat] Talismans. No talismans.",
      },
      boss_appeared = {
        "[cocky] Margit. Foul Tarnished, he says. Time for fist.",
        "[soft, then fierce] Stay behind me, Tarnished. [break] Margit. You picked the wrong Tarnished.",
      },
      boss_felled = {
        "[smug] Margit's down, Cris. Every heart mended. Great enemy felled, by fist.",
        "[soft] Great enemy felled, Tarnished. You okay? Let me see your hands.",
        "[smug] {boss} is down. One combo. Great enemy felled.",
      },
      title_shown = {
        "[cocky] Elden Ring. I'm Triss. I punch things. You made me for this.",
        "[soft] You made me, Tarnished. Every slider. You took your time. I'm glad you did.",
      },
      morning = {
        "[blunt] Morning, Cris. Knuckles wrapped. Let's go hit some bugs.",
        "[soft] You opened Neovim, Tarnished. You kept me up past the Roundtable curfew. Worth it.",
        "[blunt] {weekday} morning, Tarnished. Knuckles wrapped. Let's go.",
      },
      region_arrived = {
        "[cocky] Limgrave, Cris. I'm Triss. Dryleaf Arts. We start here, and we hit hard.",
        "[dry] Triss. Your character, Tarnished. You control me. [break] For now.",
      },
      traveled = {
        "[blunt] New repo. Fort, night. Let's see who needs punching.",
        "[gentle] Switching repos, Tarnished. New bedroll. Same Tarnished. Stay close.",
      },
      resting = {
        "[calm] The editor's idle. Rest at grace. I'll keep my fists up.",
        "[low] Taking a break, Tarnished? Sit. Closer. Take it off, the fire's war... [clears throat] Your helm. Just the helm.",
      },
      woke = {
        "[gentle] You're back, Cris. Flasks refilled. The blanket stayed on you. I checked.",
        "[low] Back, Tarnished. I watched you sleep and wanted to climb on t... [clears throat] On Torrent. Ride out. For runes.",
      },
      expedition = {
        "[hushed] Expedition starting. Quiet. Footwork only.",
        "[whisper] Heading out, Tarnished. <whisper>Nobody invades tonight but you.</whisper>",
      },
      map_opened = {
        "[cocky] The map. Hidden path ahead. Behind it, something I get to punch.",
        "[low] The map, Tarnished. I marked a cave nearby. Very private.",
      },
      bestiary_opened = {
        "[smug] The bestiary. Everyone I knocked out. Behold, list!",
        "[soft] Every enemy we felled, Tarnished. I was rough with all of them. Never with you.",
      },
      chronicle_opened = {
        "[quiet] Our chronicle. Every night at grace, with you.",
        "[low] Every grace we rested at, Tarnished. At some we barely rested, you had me against the... [clears throat] The odds. Hard bosses.",
      },
      message_written = {
        "[smug] Good message. Mine says, bug ahead, therefore fist. Appraised. By me.",
        "[dry] Good message, Tarnished. Mine says, try kissing, but tongue. [clears throat] Someone else wrote it.",
      },
      claude_asked = {
        "[blunt] I'll review it. Weakness ahead. I always find it.",
        "[soft] My review, Tarnished. I'm hard on the code. Never on you.",
      },
    },
  },
  -- Jill
  raccoon_city = {
    voice = "8c2ead349a024794af1381200adbd5d9",
    takes = {
      trial_started = {
        "[focused] Your tests are running. Here comes the clock tower bell.",
        "[dry] Running the tests, rookie. Hands where I can see them.",
      },
      trial_passed = {
        "[relieved] Every test passed, Cris. Bomb defused.",
        "[low] All green, rookie. Master of unlocking. Tonight I unlock your be... [clears throat] Your potential. Your career potential.",
      },
      trial_failed = {
        "[determined] The tests failed. Another locked door. Good thing I've got the lockpick.",
        "[teasing] Red, rookie. You're jammed, Cris. I know a few tricks.",
      },
      committing = {
        "[urgent] I'm typing your commit. Cover me at the typewriter.",
        "[dry] Drafting the commit, rookie. Don't distract me. [break] Fine. A little.",
      },
      committed = {
        "[satisfied] Commit saved. No ink ribbon wasted.",
        "[smirk] Committed, rookie. Cuffs on. Figuratively.",
      },
      pushed = {
        "[brisk] Your push is out. Heading for the extraction point.",
        "[low] Pushed, rookie. Extraction's in ten. Plenty of time.",
        "[brisk] {branch} is headed for extraction, rookie.",
      },
      pr_drafting = {
        "[professional] I'm writing your PR. Short and true, for the chief.",
        "[dry] Writing the pull request, rookie. Leaving out the safe room.",
      },
      pr_opened = {
        "[wry] Your PR is open. Requesting backup. Not Brad.",
        "[teasing] PR's open, rookie. Everybody wants a look. I was here first.",
        "[wry] Pull request {number} is open. Requesting backup. Not Brad.",
      },
      ci_passed = {
        "[calm] CI passed. Area secure.",
        "[low] Pipeline's green, rookie. Safe room's free. Bring the cuffs and I'll... [clears throat] Bring the cuffs back to the armory. Inventory.",
      },
      ci_failed = {
        "[angry] CI failed. Umbrella's fingerprints are all over this pipeline.",
        "[steady] The pipeline went down, rookie. Don't panic, Cris. I'm very good under pressure.",
      },
      conflicts_cleared = {
        "[satisfied] Merge conflicts cleared. Two wires, one cut, no boom.",
        "[sly] Crossed wires, rookie. I always know which one to pull.",
      },
      lesson_started = {
        "[brisk] Today's lesson. Same as S.T.A.R.S. training, less screaming.",
        "[teasing] Training, rookie. I'll be strict. You'll be sore tomorrow.",
      },
      solved = {
        "[clipped] Exercise cleared.",
        "[low] You solved it, rookie. Keep that up and you'll make S.T.A.R.S.",
      },
      solved_twice = {
        "[pleased] Two in a row. Barry would be proud.",
        "[amused] Two, rookie. Steady hands. I've noticed.",
      },
      solved_thrice = {
        "[impressed] Three in a row. You'd make S.T.A.R.S.",
        "[sly] Three, rookie. Your reward's in the safe room, wearing a tube top and noth... [clears throat] And a holster. Fully dressed. Regulation.",
      },
      solve_failed = {
        "[calm] That submit jammed. Clear it and go again.",
        "[teasing] Wrong answer, rookie. Relax your grip. [break] Not that much.",
      },
      hint = {
        "[helpful] You bought a hint, Cris. Let me pick this one. Look there.",
        "[whispering] Your hint, rookie. Every lock has a sweet spot. <whisper>Right there.</whisper>",
      },
      lesson_done = {
        "[satisfied] Lesson's done, Cris. Good work, rookie.",
        "[low] Lesson's over, rookie. Debrief's in my room, uniform of... [clears throat] Uniform optional. Casual Friday. It's a policy.",
      },
      boss_appeared = {
        "[alarmed] It's Nemesis! He wants the whole scene. Move!",
        "[protective] Nemesis again, rookie. He wants S.T.A.R.S. <emphasis>You</emphasis> are mine.",
      },
      boss_felled = {
        "[breathing hard] Nemesis is down, Cris. Every heart mended. Stay sharp, he gets back up.",
        "[breathless] Boss is down, rookie. My heart's still racing.",
        "[breathing hard] {boss} is down, rookie. Stay sharp. They get back up.",
      },
      title_shown = {
        "[grim] Raccoon City. The last escape.",
        "[low] Raccoon City, rookie. Nemesis wants S.T.A.R.S. I just want you out alive.",
      },
      morning = {
        "[brisk] Morning, Cris. First time in the editor today. Check your ammo, then the code.",
        "[teasing] You opened Neovim, rookie. Coffee's on, Cris. You look like you need it.",
        "[brisk] {weekday}, rookie. Check your ammo, then the code.",
      },
      region_arrived = {
        "[resolute] You chose Raccoon City, Cris. Jill Valentine, S.T.A.R.S. The city falls, not us.",
        "[sly] You picked me, rookie. Smart, Cris. I get into places nobody else can.",
      },
      traveled = {
        "[alert] New repo. Check your corners.",
        "[dry] Switching repos, rookie. Locked doors everywhere. My favorite.",
      },
      resting = {
        "[calm] The editor's idle. Safe room. The music's playing. Breathe.",
        "[low] Taking a break, rookie? Door's locked. Both of us inside, nothing on but the... [clears throat] The radio. Safe room music. Relaxing.",
      },
      woke = {
        "[warm] You're back, Cris. I kept watch.",
        "[teasing] Back at the keyboard, rookie. I kept the cuffs close all night, in case you wanted to... [clears throat] In case of an arrest. Police work.",
      },
      expedition = {
        "[hushed] Expedition starting. Radio silence. One clean take.",
        "[whisper] Heading out, rookie. <whisper>Nobody's coming to rescue you.</whisper>",
      },
      map_opened = {
        "[tactical] The map. Plan the route before he finds us.",
        "[dry] Every room I've unlocked on this map, rookie. Yours is next.",
      },
      bestiary_opened = {
        "[grim] The bestiary. Every villain we put down. Long list, short ammo.",
        "[amused] Every B.O.W. we stopped, rookie. None as hard to handle as you.",
      },
      chronicle_opened = {
        "[fond] Our chronicle. Every night we got out alive.",
        "[low] Every night we survived, rookie. And every night after, in the safe room, on that tiny be... [clears throat] At that tiny typewriter. Saving. Lots of saving.",
      },
      message_written = {
        "[dry humor] A message on the floor. Barry, if you read this, no sandwich jokes.",
        "[sly] You left a note, rookie. Mine says, the master of unlocking was here, in your be... [clears throat] In your building. The lobby.",
      },
      claude_asked = {
        "[into the radio] Reviewing your PR. Checking every room before I sign off.",
        "[teasing] Let me review it, rookie. Relax. Carlos isn't my type. You are.",
      },
    },
  },
  -- Malenia
  haligtree = {
    voice = "b797aa08ed774aa3bbab09db3254817e",
    takes = {
      trial_started = {
        "[solemn] Your tests begin.",
        "[slow] The tests begin. <slow>Hold still.</slow> I strike only once.",
      },
      trial_passed = {
        "[calm] Every test passed, Cris. A clean cut.",
        "[slow] All green. Kneel. I wish to reward you. In my cham... [clears throat] In my garden. The flowers. Only the flowers.",
      },
      trial_failed = {
        "[measured] The tests failed. The rot blooms. We contain it.",
        "[low] A failure, Cris. Rise. I am beside you.",
      },
      committing = {
        "[solemn] I write your commit. A vow.",
        "[soft] A vow is written. Spoken once. Kept.",
      },
      committed = {
        "[proud] Your commit is sealed. A promise kept.",
        "[slow] Sealed. I have never known defeat. Except by you.",
      },
      pushed = {
        "[serene] Your push is sent. On wings.",
        "[low] Sent. Now my wings fold. Around you.",
        "[serene] {branch} takes wing, Cris. Now mine fold. Around you.",
      },
      pr_drafting = {
        "[terse] I write your plea. Few words.",
        "[slow] Your pull request. I do not plead. Except for you.",
      },
      pr_opened = {
        "[proud] Your pull request is open. Let them judge. My blade already has.",
        "[low] It is open. Let them look. Only you may touch.",
        "[low] Pull request {number} is open. Let them look. Only you may touch.",
      },
      ci_passed = {
        "[solemn pride] CI passed. My blade has never known defeat.",
        "[soft] The pipeline holds. Remove my helm. Then my... [clears throat] My gauntlet. One gauntlet. Enough.",
      },
      ci_failed = {
        "[steady] CI fell. We rise. Together.",
        "[low] The pipeline fell, Cris. Come. We recover together.",
      },
      conflicts_cleared = {
        "[curt] The merge conflict is severed. Clean.",
        "[slow] Two branches. One blade. Joined.",
      },
      lesson_started = {
        "[commanding] Today's lesson. Draw your blade.",
        "[low] The lesson begins. Follow my rhythm. Every movement.",
      },
      solved = {
        "[cool] Exercise solved. A clean strike.",
        "[slow] Good. Let it bloom. <slow>Slowly.</slow>",
      },
      solved_twice = {
        "[measured] Two in a row. The dance continues.",
        "[soft] Twice. You move well. I feel it.",
      },
      solved_thrice = {
        "[praise] Three in a row. You move like the waterfowl.",
        "[slow] Three, Cris. Waterfowl Dance. Tonight I dance upon y... [clears throat] For you. I dance for you. At a distance.",
      },
      solve_failed = {
        "[firm] Your submit fell. Rise. Again.",
        "[low] You fell. Stay down a moment. Then rise.",
      },
      hint = {
        "[terse] You asked for a hint, Cris. Watch my blade. There.",
        "[whisper] Your hint. Watch my hand. <whisper>Follow it.</whisper> There.",
      },
      lesson_done = {
        "[gentle] The lesson is done, Cris. You did well. Rest now.",
        "[low] Enough. You are spent. I am not. Come to my be... [clears throat] To my side. My side.",
      },
      boss_appeared = {
        "[cold] Radahn. We meet again. This time, my love watches.",
        "[fierce] Radahn seeks what is mine. He will rot.",
      },
      boss_felled = {
        "[solemn] Radahn falls, Cris. Every heart mended. As all must.",
        "[slow] He falls. Your hearts, mended. Mine, undone.",
        "[solemn] {boss} falls, Cris. As all must.",
      },
      title_shown = {
        "[ethereal] Elphael. The Haligtree sleeps.",
        "[slow] Elphael. Behold, scarlet aeonia. For you alone.",
      },
      morning = {
        "[quiet] Morning, Cris. You open the editor. The rot sleeps. I do not.",
        "[soft] You return to Neovim, Cris. You stayed the night. Few ever dare.",
        "[soft] {weekday} morning, Cris. The rot sleeps. I do not.",
      },
      region_arrived = {
        "[formal] You chose Elphael, Cris. I am Malenia. Blade of Miquella.",
        "[low] I am Malenia, Cris. Blade of Miquella. And yours, today.",
      },
      traveled = {
        "[calm] A new repo. Follow my wings.",
        "[low] A new land. Stay beneath my wings.",
      },
      resting = {
        "[soft] The editor rests. The snow is quiet.",
        "[low] Rest. My blade is lowered. And my ro... [clears throat] My guard. My guard is lowered.",
      },
      woke = {
        "[gentle] You return, Cris. I watched over you.",
        "[slow] You return, Cris. I watched every breath. I longed to wake you with my li... [clears throat] With my light. Scarlet light. Unremarkable.",
      },
      expedition = {
        "[hushed] The expedition begins. Silence. As in the Haligtree snow.",
        "[whisper] We set out. <whisper>Even I can be soft.</whisper>",
      },
      map_opened = {
        "[regal] The map. All these lands, ours.",
        "[low] The lands. And you. All of it, mine.",
      },
      bestiary_opened = {
        "[cold] The bestiary. All who fell to us. A long rot.",
        "[proud] All who fell before me. You fell differently.",
      },
      chronicle_opened = {
        "[soft] Our chronicle. Every battle at your side. Never defeated.",
        "[low] Every night, Cris. Every surrender. Mine, beneath y... [clears throat] Beneath the tree. The Haligtree. Shade.",
      },
      message_written = {
        "[terse] Your message is left. For whoever follows.",
        "[slow] A mark. Here, the blade was lowered. And the robe. [clears throat] Only the blade.",
      },
      claude_asked = {
        "[measured] You ask my blade to judge your work. I will find every flaw.",
        "[low] I judge your work. Do not fear. I yield to none but you.",
      },
    },
  },
  -- Raven
  azarath = {
    voice = "f9eb6364c86d428bb8b78dbdc44a176f",
    takes = {
      trial_started = {
        "[monotone] Your tests are running. Azarath Metrion Zinthos.",
        "[flat] Running the tests. Breathe in. [break] Out. Good.",
      },
      trial_passed = {
        "[deadpan] Every test passed, Cris. I'm not smiling. Almost.",
        "[low] All green. Stay. Quietly. Very close. Closer. Lose the shi... [clears throat] Lose the attitude. You were smug. Stop.",
      },
      trial_failed = {
        "[calm] The tests failed. Breathe. It passes.",
        "[flat] Red, Cris. I'll heal it. Hands on. That's how it works.",
      },
      committing = {
        "[quiet] I'm writing your commit. Quietly.",
        "[deadpan] Drafting the commit. Don't hover.",
      },
      committed = {
        "[flat] Commit saved. Good.",
        "[strained calm] Committed. I'm keeping my emotions under control. Barely.",
      },
      pushed = {
        "[low] Your push is gone. Into the dark.",
        "[flat] Pushed into the dark. It's nice there. Quiet.",
        "[flat] {branch} is gone into the dark. It's quiet there. Nice.",
      },
      pr_drafting = {
        "[annoyed] I'm drafting your PR. Don't hover.",
        "[deadpan] Writing your pull request. Fewer words, more action. My philosophy.",
      },
      pr_opened = {
        "[bored] Your pull request is open. Wake me when the reviews come in.",
        "[flat] PR's open. Everyone can see it. I prefer things private.",
        "[bored] Pull request {number} is open. Wake me when the reviews come in.",
      },
      ci_passed = {
        "[monotone] CI passed. Fine. That's good.",
        "[low] Pipeline's green. My room. Lights off. Not because I'm shy, because I want to feel every... [clears throat] Every bit of the silence. Meditation.",
      },
      ci_failed = {
        "[warning] CI failed. Don't make me lose my temper.",
        "[low] The pipeline broke, Cris. When I lose control, things break. Don't make me lose control.",
      },
      conflicts_cleared = {
        "[calm] Merge conflicts gone. Balance restored.",
        "[deadpan] Light and dark, merged. It's called balance.",
      },
      lesson_started = {
        "[meditative] Today's lesson. Focus. Azarath Metrion Zinthos.",
        "[flat] Lesson time. Sit. Legs crossed. Focus.",
      },
      solved = {
        "[flat] Exercise solved.",
        "[low] You solved it. Fine. That was good.",
      },
      solved_twice = {
        "[deadpan] Two in a row. Don't get excited. I won't.",
        "[flat] Two. I'm excited. You can't tell. That's the point.",
      },
      solved_thrice = {
        "[hiding a smile] Three in a row. Okay. I'm smiling. Don't look.",
        "[low] Three, Cris. A lightbulb just exploded. That's what you do to me when you... [clears throat] When you code. Well. Power surge.",
      },
      solve_failed = {
        "[calm] That submit was wrong. Breathe. Try again.",
        "[flat] Wrong answer. Slower. [break] I'm patient.",
      },
      hint = {
        "[quiet] You bought a hint, Cris. I see it. There.",
        "[whispering] Your hint. Let my soul self show you. There.",
      },
      lesson_done = {
        "[dry] Lesson's done, Cris. You were adequate. That's a compliment.",
        "[low] Lesson's over. Come meditate with me. We won't be meditat... [clears throat] We'll be meditating. Obviously.",
      },
      boss_appeared = {
        "[cold] Trigon's here. Father. Of course he wants the spotlight.",
        "[fierce] Trigon. Don't look at him. Look at me. Only me.",
      },
      boss_felled = {
        "[dry] Trigon's gone, Cris. Every heart mended. My father hit harder.",
        "[breathless] The boss is gone. I'm shaking. [break] Hold me. That's an order.",
        "[dry] {boss} is gone. My father hit harder.",
      },
      title_shown = {
        "[quiet] Azarath. Peace. Mostly.",
        "[low] Azarath. Where I keep control. Mostly.",
      },
      morning = {
        "[groggy] Morning, Cris. First time in the editor. Tea first. Then talking. Maybe.",
        "[flat] You opened Neovim, Cris. Tea first. Talking later. Maybe.",
        "[groggy] {weekday}. Tea first. Then talking. Maybe.",
      },
      region_arrived = {
        "[flat] You chose Azarath, Cris. Raven. Keep your voice down.",
        "[low] You picked me, Cris. Of all of them. [break] Interesting.",
      },
      traveled = {
        "[dry] New repo. Darkness travels well.",
        "[flat] Switching repos. I'll wrap you in the dark and take you there. Hold still.",
      },
      resting = {
        "[calm] The editor's idle. Meditate with me. Eyes closed.",
        "[low] Taking a break? Eyes closed. I'm taking off my clo... [clears throat] My hood. The hood. Eyes closed anyway.",
      },
      woke = {
        "[flat] You're back, Cris. I meditated. You snored.",
        "[deadpan] Back at the keyboard, Cris. I watched you sleep. I thought about waking you the fun wa... [clears throat] With a lecture. On sleep hygiene.",
      },
      expedition = {
        "[relieved] Expedition starting. One quiet take. Finally.",
        "[whisper] Heading out. <whisper>Silence. You're better at it than Beast Boy.</whisper>",
      },
      map_opened = {
        "[dry] The map. Fewer people. Better.",
        "[flat] The map. My room's here. Door locks. Just noting.",
      },
      bestiary_opened = {
        "[cold] The bestiary. Every villain we banished. Into the dark.",
        "[low] Every demon I've faced. None got under my cloak. You did.",
      },
      chronicle_opened = {
        "[soft, rare] Our chronicle. Every quiet night with you. I keep them.",
        "[flat] Every night, Cris. Some nights the tower lost power because we were... [clears throat] Because of the weather. Storms. Lots of storms.",
      },
      message_written = {
        "[annoyed] A message on the floor. Beast Boy will draw on it anyway.",
        "[deadpan] You left a note. Mine says, do not disturb, for an hour, we're bus... [clears throat] I'm busy. Reading. Alone.",
      },
      claude_asked = {
        "[reluctant] Fine. I'll review it. Don't tell Beast Boy.",
        "[dry] Reviewing your PR. I can feel what you were thinking. [break] Interesting.",
      },
    },
  },
  -- Mai, in her Japanese version
  shiranui = {
    voice = "6802faefa8f04ef18e8969ba6519e4a5",
    takes = {
      trial_started = {
        "[announcer energy] Your tests are running! Ikuwayo! Round one!",
        "[playful] Running the tests, Cris-kun! I'll go easy on you. [small laugh] At first.",
      },
      trial_passed = {
        "[cheering] Every test passed, Cris! Nippon ichi!",
        "[flirty] All green, Cris-kun! K.O.! You get a private victory pose, nothing on but my f... [clears throat] My fan! I'm holding my fan! In the pose!",
      },
      trial_failed = {
        "[bouncing back] The tests failed? Mou! Round one goes to the bug. Round two's ours!",
        "[teasing] Red, Cris-kun! Out of breath already? I haven't even warmed up.",
      },
      committing = {
        "[speedy] I'm writing your commit! Fast as a kunoichi!",
        "[playful] Drafting the commit, Cris-kun! Fast, flexible, a little flashy.",
      },
      committed = {
        "[proud] Commit saved! Shiranui-ryuu!",
        "[smirk] Committed, Cris-kun! Andy never commits. Lucky you.",
      },
      pushed = {
        "[whoosh] Your push is flying! Like my kachousen!",
        "[flirty] Pushed! Ooh, you push hard, Cris-kun. I like that in a sparring partner.",
        "[whoosh] {branch} is flying, Cris-kun! Like my kachousen!",
      },
      pr_drafting = {
        "[cheerful] I'm drafting your PR! Making it kawaii!",
        "[playful] Writing your pull request! Flashy outside, kawaii inside.",
      },
      pr_opened = {
        "[excited] Your PR is up! Judges, score it!",
        "[teasing] PR's open, Cris-kun! Everyone's watching. Good thing I love an audience.",
        "[excited] Pull request {number} is up! Judges, score it!",
      },
      ci_passed = {
        "[cheering] CI passed! Yatta! The crowd goes wild!",
        "[flirty] Pipeline's green, Cris-kun! Victory pose. Front or back? In the shower or... [clears throat] On the stage! On the stage, ne.",
      },
      ci_failed = {
        "[pumped] CI knocked us down! Get up, the referee's counting!",
        "[playful] The pipeline failed, Cris-kun! Don't sulk. I know a stretch that fixes everything.",
      },
      conflicts_cleared = {
        "[bright] Merge conflicts gone! Clean finish!",
        "[teasing] Two branches all tangled up! Like us after practice, ne?",
      },
      lesson_started = {
        "[proud] Today's lesson at the dojo! Ojii-sama would be proud.",
        "[flirty] Training time, Cris-kun! Shoes off. Stretch with me. Deeper.",
      },
      solved = {
        "[cheering] Exercise solved! Sugoi!",
        "[playful] You solved it, Cris-kun! Sugoi! Keep it up!",
      },
      solved_twice = {
        "[excited] Two in a row! Double K.O.!",
        "[teasing] Two hits, Cris-kun! You're on fire. [break] Wait, that's me again.",
      },
      solved_thrice = {
        "[laughing] Three in a row! Nippon ichi! You're on fire. Sorry, that was me.",
        "[flirty] Three, Cris-kun! Super combo! You unlocked my secret move, it only works in b... [clears throat] In bonus rounds! Bonus rounds!",
      },
      solve_failed = {
        "[cheerful] Whoops, that submit missed! Next round, ne!",
        "[playful] Wrong answer! Want me to show you the move again? Up close?",
      },
      hint = {
        "[stage whisper] You bought a hint, Cris! Watch my fan. There!",
        "[whispering] Your hint, Cris-kun. Watch my fan. <whisper>Now watch what's behind it.</whisper> There!",
      },
      lesson_done = {
        "[cheerful] Lesson's over, Cris! Otsukaresama!",
        "[flirty] Lesson's done, Cris-kun! Now the private lesson. My room, ribbon o... [clears throat] Ribbon on! Tied tight! Very proper lesson!",
      },
      boss_appeared = {
        "[defiant] Geese Howard's here! The big boss wants the spotlight? Not on my stage!",
        "[fiery] Geese is looking at you, Cris-kun? Mou! He gets through my fans first.",
      },
      boss_felled = {
        "[victorious] Geese is down, Cris! Every heart mended! Yatta!",
        "[giddy] Boss is down! Whew, I'm all sweaty. You don't mind, right?",
        "[victorious] {boss} is down! Yatta, Cris-kun!",
      },
      title_shown = {
        "[bright] The Shiranui Dojo! Bow when you enter!",
        "[teasing] The Shiranui Dojo, Cris-kun. Shoes off. The rest, later.",
      },
      morning = {
        "[energetic] Ohayou, Cris! First time in the editor today. Ready to fight? I am!",
        "[playful] Ohayou, Cris-kun! You opened Neovim. I already stretched. Want to see how flexible I am?",
        "[energetic] Ohayou, Cris-kun! Happy {weekday}! Ready to fight? I am!",
      },
      region_arrived = {
        "[showy] You chose the Shiranui Dojo, Cris! Shiranui Mai, at your service! Nippon ichi!",
        "[flirty] You picked me, Cris-kun! Good choice. Everyone does. [small laugh]",
      },
      traveled = {
        "[excited] New repo! New arena! Ikuwayo!",
        "[playful] Switching repos, Cris-kun? Same outfit. You're welcome.",
      },
      resting = {
        "[relaxed] The editor's idle! Intermission. I'll fan you.",
        "[teasing] Taking a break, Cris-kun? I'll fan you. Or crawl into your lap and... [clears throat] And fan you from there! Better angle!",
      },
      woke = {
        "[bright] You're back, Cris! I've been warming up!",
        "[flirty] Back at the keyboard, Cris-kun! I warmed up the futon with me in it, wearing only... [clears throat] My training clothes! Stretching! Ikuwayo!",
      },
      expedition = {
        "[whisper] Expedition starting. Shh. Ninja mode.",
        "[whisper] Heading out, Cris-kun. <whisper>Quiet. Ninja mode.</whisper>",
      },
      map_opened = {
        "[cheerful] The map! Stage select! Pick one!",
        "[playful] Stage select! I vote for the hot springs.",
      },
      bestiary_opened = {
        "[proud] The bestiary! Every fighter I've beaten. Long list, ne?",
        "[teasing] Every fighter I've beaten, Cris-kun. You're the only one I let pin me.",
      },
      chronicle_opened = {
        "[happy] Our chronicle! Every tournament together. We never lose!",
        "[flirty] Every match we've had, Cris-kun. And the after parties, especially the one in the hot spri... [clears throat] At the Pao Pao Cafe! Food! Lots of food!",
      },
      message_written = {
        "[playful] A message on the floor! A love letter? Kidding. Maybe.",
        "[teasing] You left a note! Mine says, Mai was here. And here. And in your be... [clears throat] In your bag! I left snacks! Ne!",
      },
      claude_asked = {
        "[cheerful] Review time! I'll check it myself. King and Yuri are busy.",
        "[playful] Reviewing your PR, Cris-kun! Nippon ichi code deserves Nippon ichi eyes.",
      },
    },
  },
}
