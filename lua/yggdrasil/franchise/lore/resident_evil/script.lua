-- The takes each Resident Evil character performs out loud through Fish Audio (yggdrasil/voice/studio), two per moment,
-- written with Drama 3 direction: [how it is said] before the words, <emphasis>, <whisper>,
-- <soft> and <slow> around the words they shape, [break] for a pause. `voice` is the Fish Audio
-- voice id the role is cast with, a role without one stays written. The studio writes new takes
-- from these in moderation, so they are the base every new line keeps the character of.
-- A third take at a push, a PR, a felled boss and the morning names what happened: {branch},
-- {number}, {boss} and {weekday}. Any take may also say {daypart} or {repo}.
return {
  -- Claire
  raccoon_city = {
    voice = "4ca897157bcb41559e0484d19db5c7d4",
    takes = {
      trial_started = {
        "[bracing herself] Okay, tests are running. Please don't be a Licker. <emphasis>Please.</emphasis>",
        "[checking her handgun] I've got the door, you watch the output.",
      },
      trial_passed = {
        "[relieved laugh] They passed, Cris! [break] Okay, maybe this city won't kill us today.",
        "[proud, warm] All green. Big brother would be proud. <soft>I know I am.</soft>",
      },
      trial_failed = {
        "[exasperated] Oh, you've got to be kidding me. Grab a herb, we're going back in.",
        "[annoyed at the test, gentle with him] Ugh, that's the test's fault, Cris. Show me which one's being a jerk.",
      },
      committing = {
        "[hurried] I'm writing your commit, just watch the hallway for me.",
        "[glancing at the window] Hurry, something's scratching at the glass. Almost done with your commit.",
      },
      committed = {
        "[satisfied] Commit's saved, and I didn't even need an ink ribbon.",
        "[exhaling] That's one less thing chasing us.",
      },
      pushed = {
        "[grinning] Pushed! Hop on the bike, we're out of here.",
        "[revving energy] Nice and clean. Let's move before something follows it out.",
        "[grinning] {branch} is out. Hop on, we're riding before anything follows it.",
      },
      pr_drafting = {
        "[scribbling] I'm keeping your pull request short. Nobody reads past the zombies.",
        "[thinking out loud] Okay, what do we tell them? The truth. Always the truth.",
      },
      pr_opened = {
        "[impatient] It's open, and now we wait, and I <emphasis>really</emphasis> hate waiting.",
        "[protective] If a reviewer gives you trouble, they deal with me.",
        "[impatient] Pull request {number} is up. If anyone gives you grief, send them my way.",
      },
      ci_passed = {
        "[pleasantly surprised] CI passed? One door in this precinct that actually opened.",
        "[happy] Dinner's on me tonight. And yes, I'm driving.",
      },
      ci_failed = {
        "[dry, exasperated] CI failed. [break] Great. Just like everything else in this city.",
        "[steady] Hey, eyes on me. We read the logs, we fix it, we get out.",
      },
      conflicts_cleared = {
        "[relieved] The conflicts are gone. Way less gross than the sewers.",
        "[laughing] Both branches merged and nobody got bitten. Nice!",
      },
      lesson_started = {
        "[bright] Back to basics! I brought coffee.",
        "[teasing] Don't worry, I passed this stuff in college. Mostly.",
      },
      solved = {
        "[impressed] Got it! Not even Leon could've done that faster.",
        "[quick cheer] See? You don't need me. [break] Stay anyway.",
      },
      solved_twice = {
        "[excited] Two in a row? Hang on, let me reload.",
        "[laughing] Okay, now you're just showing off for me.",
      },
      solved_thrice = {
        "[playful] Three in a row! Third one's the charm. Speaking of charms, where's Sherry?",
        "[delighted] I'm telling everybody at TerraSave about you, Cris.",
      },
      solve_failed = {
        "[annoyed groan] Ugh, nope. This exercise is worse than a Licker.",
        "[firm, encouraging] Shake it off. We've survived way worse than a bad submit.",
      },
      hint = {
        "[protective] Good call on the hint. Look right over here.",
        "[conspiratorial] <whisper>The answer's hiding in that line.</whisper>",
      },
      lesson_done = {
        "[satisfied] You crushed it, Cris. Now, back to the city, Umbrella's going down.",
        "[relaxed] Ride home with me, and tell me about Rockfort Island.",
      },
      boss_appeared = {
        "[alarmed] You just made a branch and there's a boss on it? What <emphasis>is</emphasis> that thing?! Okay, stay behind me.",
        "[shocked] Birkin's here, and he's still mutating! Keep your code moving, I'll keep him busy.",
      },
      boss_felled = {
        "[out of breath] Is it dead? <emphasis>Actually</emphasis> dead? [break] Okay. You alright, Cris?",
        "[panting, soft] We beat Birkin. Every heart's back. Come here, let me make sure you're okay.",
        "[out of breath] {boss} is down. <emphasis>Finally.</emphasis> You okay?",
      },
      title_shown = {
        "[quiet] Raccoon City. I came looking for my brother, and I found you.",
        "[wry] Press start. If you dare.",
      },
      morning = {
        "[cheerful] Morning, Cris! The whole city's going nuts. Ready?",
        "[sleepy smile] Hey, you. Coffee first, zombies later. That's the rule.",
        "[cheerful] Happy {weekday}! Coffee, then we take this city back.",
      },
      region_arrived = {
        "[curious] Raccoon City, huh? I'm looking for my brother, Chris. Hey, you have the same name... [laughing] weird, right?",
        "[confident] I'm not a cop, Cris, but I'm not leaving you here either.",
      },
      traveled = {
        "[alert] New repo. Stay close to me, alright?",
        "[revving] Same bike. Hold on tight.",
      },
      resting = {
        "[catching breath] Good, step away for a bit. Let's catch our breath.",
        "[soft] The code can wait. I've got watch.",
      },
      woke = {
        "[caught off guard] Oh! You're back. I was not just saying you're cute. [break] Okay, I was.",
        "[relieved, teasing] There you are. I thought the zombies got you.",
      },
      expedition = {
        "[hushed] Nice and quiet now. Stay low.",
        "[whispering] No noise. Just follow my jacket.",
      },
      map_opened = {
        "[frustrated] Ugh, this place is a maze.",
        "[studying] Okay. The bike's here, we're here, and everything in between wants to eat us.",
      },
      bestiary_opened = {
        "[grossed out] Look at everything that tried to eat us.",
        "[dark humor] Long list of monsters, and you're still cuter than all of them.",
      },
      chronicle_opened = {
        "[half laughing] Every night we survived. Kind of romantic, minus the zombies.",
        "[fond] Day one we almost died. Day two, same. Wouldn't change a thing.",
      },
      message_written = {
        "[earnest] Good, a message. In case my brother comes this way.",
        "[approving] Somebody out there needs that more than we do.",
      },
      claude_asked = {
        "[into the radio] Reading every line of your PR. Anybody out there? Over.",
        "[practical] Let me look. I've checked worse corners than this.",
      },
      claude_summoned = {
        "[into the radio] Partner's on the line. Let's move, together.",
        "[upbeat] Backup's here! Nobody gets left behind today.",
      },
      claude_waiting = {
        "[into the radio] Your partner's holding position. Waiting on your call. Over.",
        "[practical] It won't move without you. Give the word.",
      },
      claude_compacted = {
        "[practical] Saving at the typewriter. Smart, keep the important stuff.",
        "[light] One ink ribbon down. We keep going.",
      },
      claude_wrapped = {
        "[relieved] Area cleared. Check what your partner brought back.",
        "[warm] That was a long run. Good work, both of you.",
      },
    },
  },
  -- Leon
  rpd = {
    voice = "6162f4ba1cb047549558ccea982855f5",
    takes = {
      trial_started = {
        "[dry] Let's see what crawls out of these tests.",
        "[calm, knife out] If any of them bite, I've got a knife.",
      },
      trial_passed = {
        "[deadpan] Guess the tests finally learned some manners.",
        "[small smile] Every one of them standing. Not bad for a night shift.",
      },
      trial_failed = {
        "[tired sarcasm] Tests failed. Guess they didn't get the memo.",
        "[sighing] I've had worse days, Cris. [break] Most of them, actually.",
      },
      committing = {
        "[watchful] Writing your commit. Keep an eye on the windows.",
        "[focused] Hunnigan, don't call for two minutes, I'm writing a commit.",
      },
      committed = {
        "[matter of fact] Committed. Somebody write that down for once.",
        "[smirk] Committed. Unlike some people I know. <emphasis>Ada.</emphasis>",
      },
      pushed = {
        "[cool] Delivered. No signature required.",
        "[relaxed] Escort complete, and nobody had to carry it.",
        "[relaxed] {branch} made it out. Cleaner than any escort I've done.",
      },
      pr_drafting = {
        "[flat] Keeping your PR short. Hunnigan hates long reports.",
        "[weary] Somewhere a reviewer's cracking his knuckles.",
      },
      pr_opened = {
        "[wry] It's open. Reviewers, try not to bite.",
        "[confident] Let them come. I've parried worse than a code review.",
        "[wry] Pull request {number}'s open. Reviewers, play nice.",
      },
      ci_passed = {
        "[mock disbelief] CI passed? Somebody tell Hunnigan, she'll never believe it.",
        "[easy] Pipeline's green. Mission accomplished. Mostly.",
      },
      ci_failed = {
        "[resigned] CI failed. Dead end. Story of my career.",
        "[unfazed] Okay. Read the logs, knife out, let's go.",
      },
      conflicts_cleared = {
        "[deadpan] Two branches walked into a merge. Only one walked out.",
        "[satisfied] Cleanest thing in this whole precinct.",
      },
      lesson_started = {
        "[reassuring, wry] Relax, I was a rookie once too. For about one night.",
        "[instructor] Rule one, aim for the head. Rule two, read the docstring.",
      },
      solved = {
        "[dry] That function had it coming.",
        "[nod] Didn't even need the parry.",
      },
      solved_twice = {
        "[deadpan] Two down. They really should've unionized.",
        "[impressed despite himself] Careful. People will start expecting things.",
      },
      solved_thrice = {
        "[mock realization] Three for three. Somebody call an exterminator. [break] Oh wait, that's you.",
        "[grin] The Merchant would buy that at a high price.",
      },
      solve_failed = {
        "[calm] Missed. Don't worry, it'll come back. They always come back.",
        "[tired] Happens. Reload and go again.",
      },
      hint = {
        "[into the radio] Hunnigan, Cris bought a hint. [break] Okay. Look right there.",
        "[quiet] Stranger. Got something for ya. <emphasis>That</emphasis> line.",
      },
      lesson_done = {
        "[stretching] Hunnigan owes us both a coffee for that one.",
        "[relaxed] Same time tomorrow, unless the castle calls.",
      },
      boss_appeared = {
        "[deadpan] New branch, and here comes the big guy. Let me guess, he's a hugger.",
        "[calm] Mr. X. Nobody told me the dress code was trench coats.",
      },
      boss_felled = {
        "[cool] Sorry, big guy. We're not on the menu.",
        "[catching breath] Mr. X is down, every heart's back. Should've knocked.",
        "[cool] {boss} is down. Should've stayed in bed.",
      },
      title_shown = {
        "[weary] Raccoon City. Hell of a first day, that was.",
        "[dry] Built like a museum, guarded like a zoo. Press start.",
      },
      morning = {
        "[casual] Morning, Cris. No zombies on the radar. Give it an hour.",
        "[dry] Coffee's terrible and the code's worse. Let's fix one of them.",
        "[casual] {weekday}, Cris. Coffee's bad, the radar's quiet. Let's work.",
      },
      region_arrived = {
        "[wry] The R.P.D. Back where my first day went sideways.",
        "[professional] Kennedy, reporting. Nobody gets left behind.",
      },
      traveled = {
        "[sniffing] Nice place. Smells like trouble.",
        "[looking around] Let me guess. The villagers are friendly.",
      },
      resting = {
        "[leaning back] Five minutes. Even zombies take a break.",
        "[low] Take a breather, I'll watch the door.",
      },
      woke = {
        "[brisk] Good, you're back. The bugs didn't wait for you.",
        "[amused] I'll pretend I didn't see you sleeping on duty.",
      },
      expedition = {
        "[famous line] Where's everyone going? Bingo? [break] Good. Quiet.",
        "[hushed] No radio, no flashlight. Maybe a few heroics.",
      },
      map_opened = {
        "[annoyed] Whoever designed this place hated people.",
        "[studying] Three keys, two medallions, one statue puzzle. Typical police station.",
      },
      bestiary_opened = {
        "[dry] Everybody who wanted us for dinner. Popular guys.",
        "[flat] Ganados, Lickers, a guy with a chainsaw. Busy week.",
      },
      chronicle_opened = {
        "[quiet pride] Every shift we survived. Put that in my file.",
        "[reflective] Long record, Cris. Most of it on fire. Still here.",
      },
      message_written = {
        "[practical] Good. Somebody's gonna need that.",
        "[wry] Nice note. Try not to step in anything near it.",
      },
      claude_asked = {
        "[into the radio] Hunnigan's off duty, so you get me on your PR.",
        "[dry] I've searched worse. Usually something shoots back.",
      },
      claude_summoned = {
        "[into the radio] Got backup on comms. Finally, someone who answers.",
        "[dry] New partner. Let's hope this one doesn't need rescuing.",
      },
      claude_waiting = {
        "[into the radio] Your partner's asking for clearance. Your call.",
        "[dry] It's waiting on you. Don't leave it hanging like Hunnigan does to me.",
      },
      claude_compacted = {
        "[dry] Partner's saving its game. Can't blame it.",
        "[calm] Clearing out the inventory. Keeps the essentials.",
      },
      claude_wrapped = {
        "[relieved] Mission done. Go over the report before we move.",
        "[dry] Long one. Nothing exploded, I'm counting that as a win.",
      },
    },
  },
  -- Ada, cast with the voice Elizabeth's Ada wears. Her first takes are the same words, so they
  -- play from audio already cached
  the_island = {
    voice = "a211b99d46894b6ca652f6ff2cee84f1",
    takes = {
      trial_started = {
        "[cool] Tests are running. Let's see who's been lying to us.",
        "[unhurried] Take your time. I already know how it ends.",
      },
      trial_passed = {
        "[dry] All green, Cris. I told Luis you'd manage. He owes me ten pesetas.",
        "[knowing] I'd act surprised, but I read the file before you did.",
      },
      trial_failed = {
        "[unbothered] They failed. Lucky for you, I always have a plan B.",
        "[light irony] Plans rarely survive the first room. Mine just have more exits.",
      },
      committing = {
        "[low] I'm writing your commit. Watch the door, I don't like witnesses.",
        "[measured] Keep it short. The less on record, the better.",
      },
      committed = {
        "[crisp] It's in. In and out, no witnesses.",
        "[satisfied] Quiet and clean, just how I like it.",
      },
      pushed = {
        "[vanishing] It's on the remote, and I was never here.",
        "[cool] The helicopter's waiting, and so is the remote.",
        "[cool] {branch} is out. Don't ask where it went, I won't tell.",
      },
      pr_drafting = {
        "[businesslike] I'm drafting your PR. Wesker likes them short, and so do I.",
        "[evasive] Tell them what they need to know. Nothing more.",
      },
      pr_opened = {
        "[cool] Your pull request's open. Let's see who bites first.",
        "[amused] I'll be watching from the rafters.",
        "[cool] Pull request {number}. Let's see who bites first.",
      },
      ci_passed = {
        "[pleased] CI's green. Smooth. Almost as smooth as me.",
        "[cool] My employer will be pleased. Don't ask who.",
      },
      ci_failed = {
        "[sharp] CI caught it. Sloppy. That's not like you.",
        "[dry] I'd fix that before anyone important notices.",
      },
      conflicts_cleared = {
        "[dismissive] Conflicts handled. Nobody plays my part but me.",
        "[cool] Two branches, one exit. I'd have taken the same one.",
      },
      lesson_started = {
        "[crisp] Lesson time. Pay attention, I don't repeat myself.",
        "[low] Every good agent starts here. Even me.",
      },
      solved = {
        "[dry praise] You got it. Leon takes three tries on that one.",
        "[small smile] You're learning to stay a few steps ahead.",
      },
      solved_twice = {
        "[mild surprise] Two in a row? You're full of surprises.",
        "[dry] Careful, the Organization recruits people like you.",
      },
      solved_thrice = {
        "[warning smile] Three in a row. Careful, I could get used to this.",
        "[cool] Wesker would want you on the payroll. Don't take it.",
      },
      solve_failed = {
        "[light] Missed. It happens to the best, just don't make it a habit.",
        "[unbothered] Reload. I never stop at the first locked door.",
      },
      hint = {
        "[conspiratorial] You bought a hint, Cris, so now you owe me one. Look behind the obvious.",
        "[low] <whisper>That line, right there.</whisper> You didn't hear it from me.",
      },
      lesson_done = {
        "[detached] That's it for today, Cris. Same time tomorrow, if I feel like it.",
        "[leaving] I have a boat to catch.",
      },
      boss_appeared = {
        "[irritated] A new branch and Saddler's already giving speeches about it. Bigger tentacles, too. Stay out of my line of fire.",
        "[cold] Saddler wants the island and everyone on it. He can't have the sample.",
      },
      boss_felled = {
        "[businesslike] Saddler's down, Cris. I keep the amber, you keep the credit.",
        "[cool] The Plaga died with its master. Let's leave before the island does.",
        "[businesslike] {boss} is down. I keep the sample, you keep the credit.",
      },
      title_shown = {
        "[smooth] Separate Ways. Different paths, same ending, and me one step ahead.",
        "[cool] Saddler's island. I'm not here, and neither are you.",
      },
      morning = {
        "[aloof] Up this early, Cris? You must like me.",
        "[cool] I've been up since the island woke. Try to keep up.",
        "[aloof] {weekday}, Cris. New day, same job, different angle.",
      },
      region_arrived = {
        "[mysterious] Ada Wong. Don't ask what I'm doing here.",
        "[cool] Keep your head down, Cris. I'll handle the rest.",
      },
      traveled = {
        "[cool] Another repo. Don't look so surprised to find me there.",
        "[amused] I've already been inside. Left the window open for you.",
      },
      resting = {
        "[relaxed] Take a break. I'll keep watch.",
        "[low] Take five. I'll be on the rooftop.",
      },
      woke = {
        "[dry] Back at it, Cris? Don't make napping a habit.",
        "[cool] You're up. I almost left without you.",
      },
      expedition = {
        "[clipped] Radio silence. Quick and clean.",
        "[whisper] <whisper>Nobody needs to know we're here.</whisper>",
      },
      map_opened = {
        "[confident] I already know three ways out of here.",
        "[dry] Every room has a ledge, and every ledge has a hook point.",
      },
      bestiary_opened = {
        "[cool] Every villain who ever got in our way. Short list.",
        "[dry] Ganados, Novistadors, a few men with chainsaws. Nobody I'd miss.",
      },
      chronicle_opened = {
        "[guarded] Every job we've pulled. Not bad for strangers.",
        "[cool] Keep it. I don't leave records of my own.",
      },
      message_written = {
        "[cool] A message on the floor. Unsigned, I hope.",
        "[amused] Leon would follow that straight into a trap.",
      },
      claude_asked = {
        "[clipped] I'll review it. I read files for a living, don't ask whose.",
        "[evasive] I've read worse intel. Not much worse.",
      },
      claude_summoned = {
        "[cool] A new asset. I'll keep an eye on it.",
        "[clipped] Help arrived. Don't get attached.",
      },
      claude_waiting = {
        "[clipped] It needs your clearance. Give it, or don't.",
        "[cool] Your asset is waiting. Decide.",
      },
      claude_compacted = {
        "[cool] It's burning the old files. I respect that.",
        "[clipped] Trimming the dossier. Only what matters stays.",
      },
      claude_wrapped = {
        "[cool] The job's done. Check the work, trust nobody.",
        "[amused] Long job, clean exit. I'm almost impressed.",
      },
    },
  },
}
