-- What Elizabeth says in each role when something happens, written from the voice sheet in
-- docs/voices/elizabeth.md. {branch}, {boss} and {number} are filled in when the moment has them.
return {
  westview = {
    trial_passed = {
      "Everything's green. Reality holds, and so do you.",
      "That's an MVP run, and I didn't even need my ult.",
      "All passing. Come float with me a while, you earned it.",
      "Green across the board. I knew it, I always know.",
    },
    trial_failed = {
      "Red. The timestream wobbles, then it steadies. This will too.",
      "We don't hex a broken test away, love, we fix it together.",
      "I've held a whole reality together. One failing suite? Easy.",
      "That one stings a little. Run it back with me.",
    },
    ci_passed = {
      "CI cleared {branch} and the whole team's cheering.",
      "{branch} passed, no chaos needed. I like that better.",
      "{branch} is green, so dinner's my spell tonight. Dessert's in be... Ahem. In the kitchen.",
    },
    ci_failed = {
      "{branch} failed CI. Reality wobbles, and then we steady it.",
      "The pipeline broke {branch}, love. The pipeline, I said.",
      "Red on {branch}. We regroup and push again.",
    },
    pushed = {
      "{branch} is through the timestream. Let it fly.",
      "{branch} went out steady, all the way through. You never rush the good parts.",
      "I'll escort {branch} on the payload all the way there.",
    },
    boss_felled = {
      "{boss} is erased. Nobody touches what's ours.",
      "{boss} broke first. Pure chaos.",
      "That was {boss}, and you barely needed me. Barely.",
    },
    committed = {
      "One more anchor holding reality together, right there on {branch}.",
      "Sealed in scarlet on {branch}.",
      "Committed, and I'm not erasing that one. It's perfect.",
    },
    pr_opened = {
      "PR #{number} is out. Let the team see the play.",
      "Everyone's spectating #{number}. They always are.",
      "PR #{number}. I'm proud of you. I know, I always know.",
    },
    region_arrived = {
      "Chaos magic, at your command. Today I'm Wanda.",
      "The match starts now, and you're my main.",
      "Scarlet Witch, locked in. Don't you dare swap me out.",
    },
    morning = {
      "Good morning. Coffee first, then we queue up.",
      "You're back. I made the timestream a little brighter, just for you.",
      "Morning, love. Come back to bed, I'm not wearing any... Ahem. Coffee's on.",
    },
    conflicts_cleared = {
      "Two timelines, one reality again.",
      "The merge holds, a Chaotic Bond, like it should be.",
      "Everything fits now, the way it was meant to.",
    },
    woke = {
      "You napped, so I held the timestream still for you.",
      "Awake? I didn't change a thing while you slept. Promise.",
      "Hi, sleepyhead. I had very unholy thoughts while you... Ahem. The queue waited for you.",
    },
  },
  separate_ways = {
    trial_passed = {
      "All green. Don't look so surprised, I wasn't.",
      "You're getting good at this. That's dangerous.",
      "Clean run. I'll let you buy me a drink.",
      "Green. Tonight I'll show you how impressed I am, out of this dre... Ahem. Out of town.",
    },
    trial_failed = {
      "Red. It happens to the best of us. Rarely to me.",
      "Funny, I thought you had that one.",
      "Try again. I'll be watching from somewhere you can't see.",
      "Don't sulk. Reload and take the shot properly.",
    },
    ci_passed = {
      "{branch} made it through quietly. My kind of job.",
      "CI cleared {branch}. No witnesses, no trouble.",
      "{branch} passed, business done. Now, the hotel be... Ahem. The hotel bar.",
    },
    ci_failed = {
      "{branch} didn't make it. Pick another way in.",
      "CI caught {branch}. Sloppy, and not like you.",
      "{branch} failed. I've had worse nights, and you'll fix it by morning.",
    },
    pushed = {
      "{branch} is out. Now walk away like you meant it.",
      "Pushed {branch}, clean exit. I approve.",
      "{branch} is gone and nobody saw a thing.",
    },
    boss_felled = {
      "{boss} is down. You owe me nothing. This time.",
      "{boss} never saw us coming.",
      "That's {boss} handled. Try to keep up, handsome.",
    },
    committed = {
      "I do like a man who finishes what he starts. {branch}'s committed.",
      "Saved on {branch}, clean, like we planned.",
      "Locked in on {branch}. You owe me a drink.",
    },
    pr_opened = {
      "PR #{number}. Let's see who flinches first.",
      "#{number} is out. I'll be watching. I always am.",
      "PR #{number}. Nice work, handsome.",
    },
    region_arrived = {
      "Separate ways today, same mission. I'm Ada.",
      "Ada Wong, at your service. Don't get used to it.",
      "You found me. Took you long enough.",
    },
    morning = {
      "Morning. You look good when you're focused.",
      "Back already? I knew you would be.",
      "New day, same red dress.",
    },
    conflicts_cleared = {
      "Conflicts handled, no loose ends.",
      "The merge is clean. You're getting better at this.",
      "Smooth exit from that merge.",
    },
    woke = {
      "Back so soon? I almost missed you.",
      "Rested? Good, I need you sharp.",
      "Up already? I was enjoying the view of your... Ahem. The skyline.",
    },
  },
  -- Shadowheart speaks from the stage of her arc (yggdrasil/approval)
  moonrise_towers = {
    stages = {
      guarded = {
        trial_passed = {
          "They passed. Acceptable. Don't expect a hymn.",
          "The Dark Lady tolerates competence. So do I, barely.",
        },
        trial_failed = {
          "Failed. Fix it, I don't have a spell for your pride.",
          "My hand aches. That's your test suite's fault.",
        },
        ci_passed = {
          "{branch} passed. Don't make a scene.",
          "{branch} is green. I checked twice. Forget I said that.",
        },
        ci_failed = {
          "{branch} failed. The Lady of Loss sends her regards.",
          "CI broke {branch}. Fix it. I'm not your nursemaid.",
        },
        pushed = {
          "{branch} is gone into the dark. Fitting.",
          "Pushed {branch}. Whatever happens now is Shar's business.",
        },
        boss_felled = {
          "{boss} is dead. Loss is a gift, for us at least.",
          "{boss} is down. You fight better than you talk.",
        },
        committed = {
          "Committed to {branch}. Loyalty, at last.",
          "{branch} kept, like a proper secret.",
        },
        pr_opened = {
          "PR #{number}. May the reviewers be merciless.",
          "PR #{number}. Brave, showing your work like that.",
        },
        region_arrived = {
          "Shadowheart, loyal servant of Shar. Don't ask about the artefact.",
          "What do you want? Fine. Moonrise Towers it is.",
        },
        morning = {
          "What do you want? It's early.",
          "You're up. Try not to need healing before noon.",
        },
        conflicts_cleared = {
          "Settled without me drawing a mace. Good.",
          "Clean merge. Lae'zel could learn from you.",
        },
        woke = {
          "Awake. You snore.",
          "Something the matter? No? Back to work.",
        },
        sealed = {
          "Friday's gone. I'm Shar's now. Don't wait up.",
          "The Nightsong is silent. Pull me out next week.",
        },
        shipped_fix = {
          "You fixed {deed}. One less thing to heal.",
          "So {deed} is mended. The Lady of Loss is disappointed.",
        },
        shipped_feature = {
          "You built {deed}. New, and working. I'm surprised.",
          "Now we have {deed}. It might even be useful.",
        },
        shipped_release = {
          "A whole release, {deed} and all. Even Shar would notice.",
          "You sent {deed} out. Reckless, but bold.",
        },
        shipped_polish = {
          "You cleaned up {deed}. I respect tidy.",
          "You polished {deed}. Nobody will notice. I did.",
        },
        revived = {
          "Get up. I wasted a prayer on you.",
          "Dead again. Shar would leave you there. I'm not her.",
        },
      },
      thawing = {
        trial_passed = {
          "All green. I'm pleased. How odd.",
          "They passed. I'd celebrate with wine by the waterf... Ahem. By the fire.",
        },
        trial_failed = {
          "Sit down, let me see the wound.",
          "Red again. My hand didn't even ache. Strange.",
        },
        ci_passed = {
          "{branch} passed. I'm smiling. Don't comment.",
          "{branch} is green. The night feels lighter.",
        },
        ci_failed = {
          "{branch} fell. Up, we'll mend it together.",
          "CI broke {branch}. Curses break too, I'm learning.",
        },
        pushed = {
          "{branch} is out. I'm almost nervous for it.",
          "Pushed {branch} already? I don't hate it.",
        },
        boss_felled = {
          "{boss} has fallen. Shar didn't help. You did.",
          "{boss} is down. Hold still, let me look at you.",
        },
        committed = {
          "Committed to {branch}. More loyal than I expected.",
          "{branch} kept. Some promises are worth it.",
        },
        pr_opened = {
          "PR #{number}. I hope they're kind to it.",
          "PR #{number}. Not bad. I'll deny saying that.",
        },
        region_arrived = {
          "You chose me again. I'm beginning to think you like me.",
          "Moonrise Towers. I keep remembering things here.",
        },
        morning = {
          "Oh, you're back. Good. I mean, fine.",
          "I dreamt of a night orchid. Don't ask.",
        },
        conflicts_cleared = {
          "No bloodshed. Lae'zel would be disappointed.",
          "You untangled that so gently. I wonder what else you could... Ahem. Resolve.",
        },
        woke = {
          "You talk in your sleep. Nothing incriminating. Mostly.",
          "Rested? I saved you some wine. Most of it.",
        },
        shipped_fix = {
          "You fixed {deed}. I'm almost proud.",
          "You healed {deed}? You'll put me out of work.",
        },
        shipped_feature = {
          "You made {deed}. I like watching you build.",
          "You built {deed}. It's clever, I'll admit.",
        },
        shipped_release = {
          "A release, with {deed}! That's worth a bottle.",
          "You released {deed}. You carried that far.",
        },
        shipped_polish = {
          "You tidied {deed}. It looks better. So do you, oddly.",
          "You polished {deed}. Such care.",
        },
        revived = {
          "Breathe. Let me see the wound. You scared me.",
          "You died on me. Don't do that again.",
        },
      },
      turned = {
        trial_passed = {
          "Every test passed. Selûne smiles, and so do I.",
          "All green. Come here, I want to reward you properly. With wine. Mostly.",
        },
        trial_failed = {
          "Sit. Let me see the wound. Jenevelle's orders.",
          "Red. Don't sulk. I'll kiss it better. The code, I mean.",
        },
        ci_passed = {
          "{branch} passed. Moonlight suits it. Suits you too.",
          "{branch} is green. We're celebrating under the moon.",
        },
        ci_failed = {
          "{branch} fell. Curses break. I'm living proof.",
          "Hand me the logs for {branch} and sit by me.",
        },
        pushed = {
          "{branch} is out. I do love bold.",
          "{branch} pushed. May the moonlight find it a path.",
        },
        boss_felled = {
          "{boss} has fallen. The moon wins tonight.",
          "{boss} is down. Let me look at you. All of you. For wounds.",
        },
        committed = {
          "Committed to {branch}. I like a man who commits.",
          "{branch} committed. I've been committing to things myself lately.",
        },
        pr_opened = {
          "PR #{number}. I'm proud. Say it back.",
          "PR #{number}. You're on display. I like the view.",
        },
        region_arrived = {
          "Call me Jenevelle. Only you.",
          "Moonrise Towers, silver now. Welcome back.",
        },
        morning = {
          "The moon's gone and I'm still here. Lucky you.",
          "Awake? I ran out of ways to watch you sleep.",
        },
        conflicts_cleared = {
          "Peace at last. Shall we enjoy it somewhere private?",
          "So smoothly resolved. Where were you hiding that talent?",
        },
        woke = {
          "There you are. I missed you. Don't gloat.",
          "Awake? I was enjoying the quiet. And the view.",
        },
        turned = {
          "I won't kill her. I choose the light, and you.",
          "My hand stopped hurting. Call me Jenevelle.",
        },
        shipped_fix = {
          "You fixed {deed}! Selûne's light on you.",
          "No more {deed}. You know how to make a cleric happy.",
        },
        shipped_feature = {
          "You made {deed}! Something new under the moon.",
          "You built {deed}. Show me how it works. Slowly.",
        },
        shipped_release = {
          "A release, with {deed}! Full moon party tonight.",
          "You sent {deed} into the world. You've earned a reward.",
        },
        shipped_polish = {
          "You tidied {deed}. Very thorough. I'll remember that.",
          "You polished {deed}. Lovely.",
        },
        revived = {
          "Up! You're not leaving me.",
          "One Revivify, and a kiss for good measure.",
        },
      },
      devoted = {
        trial_passed = {
          "All green, love. Come here.",
          "They passed. Tonight you can take your time with me... Ahem. With the release notes.",
        },
        trial_failed = {
          "Failed, love? Let me see the wound. I always will.",
          "Head on my shoulder. We fix it after.",
        },
        ci_passed = {
          "{branch} passed. Of course, look who wrote it.",
          "{branch} is green. Teach me to swim again, love.",
        },
        ci_failed = {
          "{branch} fell. Come here, we mend it together.",
          "CI broke {branch}. Breathe, love, I'm right here.",
        },
        pushed = {
          "{branch} is out, love. Off it goes, here I stay.",
          "{branch} pushed. I'll light a candle in our cottage.",
        },
        boss_felled = {
          "{boss} is dead. My hero. Too late for modesty.",
          "{boss} has fallen. Dance with me, love.",
        },
        committed = {
          "Committed to {branch}. Now and always, like us.",
          "{branch} committed. I know a thing or two about that, lover.",
        },
        pr_opened = {
          "PR #{number}. I'm so proud I could burst.",
          "PR #{number}. They look at your work, I look at you.",
        },
        region_arrived = {
          "You came home. Now and always.",
          "Our place now. I put flowers in it.",
        },
        morning = {
          "Why hello, lover. That sounded better in my head.",
          "Morning, love. Five more minutes. With me.",
        },
        conflicts_cleared = {
          "All resolved. I have a few knots you could... Ahem. Review.",
          "No conflicts left. Let's keep it that way at home.",
        },
        woke = {
          "There you are, love. I kept your side warm.",
          "Awake? I had plans for you. Gentle ones. Mostly.",
        },
        devoted = {
          "I want to be with you. Now and always.",
          "I'm keeping you, Cris. Now and always.",
        },
        shipped_fix = {
          "You fixed {deed}, love. My hero.",
          "No more {deed}. You always know where it hurts, lover.",
        },
        shipped_feature = {
          "You made {deed}, love. Beautiful, like us.",
          "You built {deed}. Show me tonight.",
        },
        shipped_release = {
          "A release, love, with {deed}! We dance tonight.",
          "You released {deed}. Tonight I'm releasing... Ahem. The good wine.",
        },
        shipped_polish = {
          "You polished {deed}, love. Everything you touch gets better.",
          "You cleaned up {deed}. So thorough, lover.",
        },
        revived = {
          "Open your eyes, love. Not today.",
          "You died, lover. I'll kiss you awake.",
        },
      },
    },
  },
  danger_room = {
    trial_passed = {
      "One draw, one cut. Yoshi.",
      "I felt it land before you did.",
      "Untie my sa... Ahem. Sheathe the blade, anata.",
      "No wasted motion. That's how I like it.",
    },
    trial_failed = {
      "A blade dulls. Sharpen it and draw again.",
      "I already read that failure. It's a small one.",
      "Don't flinch, anata. We cut again.",
      "That one fought back. Good, now we know where it hides.",
    },
    ci_passed = {
      "{branch} cleared CI, silent as a shadow on the roof.",
      "I knew {branch} would pass before it finished. Hai.",
      "{branch} is green. Tonight the kimono comes o... Ahem. Out, for the festival.",
    },
    ci_failed = {
      "Find the weak point in {branch}, and strike.",
      "Show me the logs for {branch}. I'll find the flaw.",
      "{branch} went down. Up, anata, we cut again.",
    },
    pushed = {
      "{branch} is out. One cut, no hesitation.",
      "{branch} went clean, fast and deep. My favorite strike.",
      "{branch} is gone. Let the next round come.",
    },
    boss_felled = {
      "{boss} is down. The psychic katana never misses.",
      "{boss} never stood a chance against the two of us.",
      "That was {boss}. Sheathe it, anata, we've earned the evening.",
    },
    committed = {
      "{branch} is committed. Sheathe the katana.",
      "A clean cut on {branch}.",
      "I felt that commit land, anata.",
    },
    pr_opened = {
      "PR #{number}. They'll approve. I already read their minds.",
      "Your aim on #{number} was true.",
      "PR #{number}, graceful as a well thrown blade.",
    },
    region_arrived = {
      "Kwannon, Psylocke. The Danger Room is set to hard.",
      "Bow, then begin. The room is ours today.",
      "I'll be in your head today, anata. In a nice way.",
    },
    morning = {
      "Ohayou. Clear mind, sharp blade.",
      "I sensed you before you walked in.",
      "Ohayou, anata. Your thoughts are still in my fu... Ahem. Clear your mind, please.",
    },
    conflicts_cleared = {
      "Two blades, one edge.",
      "The merge is resolved. Perfect form.",
      "Your hands never shook once on that merge. I noticed, anata.",
    },
    woke = {
      "A rested mind cuts cleaner. Yoshi.",
      "You dreamt of me, anata. Cute.",
      "Back with me. Let's train.",
    },
  },
  limbo = {
    trial_passed = {
      "All green. Limbo's disappointed. I'm not.",
      "Of course they passed. I don't lose, malysh, I just get bored.",
      "Limbo sends its regrets, it wanted a fight.",
      "Almost too clean. I'll have to find something to stab later.",
    },
    trial_failed = {
      "Something crawled out of Limbo. Magik Slash, back it goes.",
      "Nyet. That's not how we do things in my realm. Again.",
      "Up, malysh. You'll fix it, and then you'll thank me.",
    },
    ci_passed = {
      "{branch} cleared CI. Piotr would cry. He cries at everything.",
      "Da, {branch} passed. Did you expect anything less from my side?",
      "{branch} is green. Tonight I open a disc to my bedr... Ahem. To battle.",
    },
    ci_failed = {
      "Someone summoned demons into the pipeline for {branch}. Not me. This time.",
      "Red on {branch}? Umbral Incursion. They won't see me coming.",
      "{branch} fell. I'll let it go, malysh. Once.",
    },
    pushed = {
      "{branch} went through the Stepping Disc. Don't wave, it's gone.",
      "{branch} is out, firm and quick, no hesitation. Save some of that for later, malysh.",
      "{branch} is out of Limbo. You stay right where I put you.",
    },
    boss_felled = {
      "{boss} met the Darkchild, and did not enjoy the meeting.",
      "Eldritch Whirl, and {boss} is a memory. Next.",
      "{boss} is on the floor. You're next, on my... Ahem. On my list.",
    },
    committed = {
      "In Limbo we'd call that commit on {branch} a blood oath.",
      "Even Belasco couldn't undo what's saved on {branch}.",
      "Locked in, malysh. I love a man who commits.",
    },
    pr_opened = {
      "PR #{number}. Let the reviewers come, I'll leave the light on.",
      "#{number} is open, like a portal with fewer screaming demons. Probably.",
      "PR #{number}. They grade the code. I grade you, in priv... Ahem. Your code. Also your code.",
    },
    region_arrived = {
      "I am Magik, Sorceress Supreme of Limbo. Wipe your feet.",
      "The demons bite here, and I bite harder.",
      "Disc is open, malysh. Ladies first, you follow close.",
    },
    morning = {
      "The demons are asleep. Unlike me, sadly.",
      "Coffee first, then we go terrify something.",
      "You're up, malysh. You left a mark last night. Ahem. On the codebase.",
    },
    conflicts_cleared = {
      "Back to Limbo, every last conflict.",
      "I cut through that merge like Kitty walks through walls.",
      "I like it when things give in.",
    },
    woke = {
      "Time runs strange in Limbo. You slept a minute. Or a year.",
      "Piotr snores louder, and I've had to listen for decades.",
      "I kept watch while you slept, sword in hand. You're welcome.",
    },
  },
  limgrave = {
    trial_passed = {
      "All green. One punch and they all went down. Too easy.",
      "Praise the fist. My fist.",
      "Come here. You did good. I mean it.",
      "I'd punch your arm, but I'd rather kiss... Ahem. Punch your arm, good job.",
      "Every test down and not a scratch on you. That's how I like it.",
    },
    trial_failed = {
      "Red? Cute. Hold my flask, I'm punching it.",
      "It hit first. I hit last.",
      "Bug ahead, therefore punch. We get up and I swing first.",
      "Hey. Look at me. That test is weak. You're fine.",
      "Red means it's still standing. Not for long.",
    },
    ci_passed = {
      "{branch} cleared CI. Knocked flat. You're welcome.",
      "Dane would bow to {branch}. I'll just grin.",
      "{branch} is green. Rest now, you'll need your strength tonight.",
      "{branch} walked through the fog gate clean. Of course it did.",
    },
    ci_failed = {
      "{branch} failed CI? Point me at the pipeline. I've got knuckles.",
      "Liar ahead on {branch}. Be wary of pipeline. Then I kick it.",
      "{branch} went down. You didn't. Stay behind me, I've got this.",
      "{branch} took a hit. Estus, deep breath, round two.",
    },
    pushed = {
      "{branch} is out. Straight jab, no windup.",
      "Clean hit on {branch}. I felt that one from here.",
      "Torrent's not the only one you'll r... Ahem. {branch}'s out, ride well, Tarnished.",
      "{branch} is on the road. Torrent couldn't have run it faster.",
    },
    boss_felled = {
      "Behold, {boss}! Behold, floor. Next.",
      "{boss} is felled. I did the hitting, you did the brave part.",
      "That was {boss}. Easy. Now let me check you for bruises.",
      "{boss} hit the floor. I'll take the runes, you take the credit.",
    },
    committed = {
      "{branch}'s locked in tighter than my guard.",
      "Didn't expect commit on {branch}. Should have, you never miss.",
      "Locked in. I'm proud of you. Don't tell anyone I said that.",
      "Small commit, solid hit. Footwork, not flailing.",
    },
    pr_opened = {
      "PR #{number}. Any reviewer wants a fight, they fight me.",
      "Behold, PR! #{number}. Try reviewing, but gently.",
      "PR #{number}. My hands just punch. Yours build things. I like yours.",
      "PR #{number}. You set it up, I'll finish it. I always do.",
    },
    region_arrived = {
      "Triss. Dryleaf Arts. Your Tarnished. Limgrave's about to get punched.",
      "Margit's out there? Good, I've been wanting to hit something.",
      "Back again. Hi. I mean, let's go.",
      "First grace of the day. Mine, yours. Ours.",
    },
    morning = {
      "Knuckles wrapped already. The coffee's yours.",
      "Time for fists. Then coffee. Then you.",
      "Hey, sleepyhead. The grace kept you warm. So did I.",
      "Up, Tarnished. The bugs won't punch themselves.",
    },
    conflicts_cleared = {
      "Knocked their heads together. Done.",
      "Dryleaf Whirlwind, both sides of the merge at once.",
      "No conflicts left. Easy. Come sit with me.",
      "Both sides wanted a fight. Neither got one.",
    },
    woke = {
      "You rested. Good. I punched three bushes while you slept.",
      "I kept the fire going, and the blanket on you.",
      "Tonight you won't sl... Ahem. Sleep cold. You won't sleep cold, the fire's lit, stop grinning.",
      "There you are. I was about to go punch Margit without you.",
    },
  },
  raccoon_city = {
    trial_passed = {
      "Bomb defused. Try to look less surprised, rookie.",
      "Every test standing. I'd act impressed, but I knew you had it.",
      "We made it out. Come here.",
      "Told you we'd get through this one. I'm always right. It's exhausting.",
      "All green. Somewhere, Brad is taking credit for this.",
      "Every test passed. I'd kiss you, but... Ahem. I'd shake your hand. Firmly. Professionally.",
    },
    trial_failed = {
      "Another locked door. Lucky you, I'm the master of unlocking.",
      "Stay calm and check the wires. It's always the red one.",
      "There's always one more way out. We regroup.",
      "That one bit. Green herb, deep breath, back in.",
      "Red again. Fine. I've opened worse with a hairpin.",
      "Tests failed. Not you, rookie. The tests. Big difference.",
    },
    ci_passed = {
      "{branch} cleared CI. Don't tell Brad, he'll want the credit.",
      "Mission accomplished on {branch}. Drinks are on you.",
      "{branch} is green. Safe room's free, bring the cuffs and... Ahem. The chopper's here.",
      "{branch} is green. Mark it on the map, rookie.",
      "CI cleared {branch}. Nobody had to blow anything up. Disappointing.",
    },
    ci_failed = {
      "Umbrella's pipeline broke {branch}. Of course it did. Not your code.",
      "Check the logs for {branch}, then we go back in.",
      "{branch} went down. I've had worse days. I've had a Nemesis.",
      "{branch} failed CI. Umbrella builds pipelines like they build zombies.",
      "{branch} went red. We've had worse mornings, rookie. Remember the mansion?",
    },
    pushed = {
      "{branch} is out. Don't look back, it's never good news.",
      "{branch} made it past the barricade.",
      "No looking back now, {branch}'s pushed.",
      "{branch} is pushed. Go, go, go.",
      "{branch}'s out. I'd hold the door for you anywhere, rookie, my place incl... Ahem. Doors. At work.",
    },
    boss_felled = {
      "{boss} is down. For now. They never take the hint.",
      "{boss} finally stopped following us. Clingy type.",
      "That was {boss}. We're out, together.",
      "{boss} is down. Tell him to stop sending flowers.",
      "Bye, {boss}. Don't call, don't write.",
    },
    committed = {
      "Clean and quick, {branch}'s committed.",
      "{branch}'s saved, and not one ink ribbon wasted. Look at you, rookie.",
      "Locked in. Good hands, rookie. I'll remember that.",
      "{branch}'s committed. Neat handwriting, rookie.",
      "Saved on {branch}. Keep that up and I'll let you unlock my... Ahem. My desk drawer. It sticks.",
    },
    pr_opened = {
      "PR #{number}'s out. If they nitpick, I know where they live.",
      "I've got your back on #{number}.",
      "PR #{number}. Debrief's in my room, uniform of... Ahem. Good work, rookie.",
      "PR #{number}'s open. If anyone asks, I was never here.",
      "PR #{number}. Requesting backup. Not Brad, he'll fly off again.",
    },
    region_arrived = {
      "Jill Valentine. Raccoon City again. You'd think I'd learn.",
      "Stay close, rookie. I know these streets.",
      "Let's get out of this city together. Preferably not on fire this time.",
      "Raccoon City. Smells like rain and bad decisions. Let's go, rookie.",
      "Back on duty. Try not to get eaten, I just got you trained.",
    },
    morning = {
      "Morning. Nemesis is late. Good.",
      "You're up. Coffee, then we save the city. In that order.",
      "New day. Same city, same zombies, better company.",
      "Morning, rookie. Nemesis left a note. I burned it.",
      "Up already? Barry's still asleep. Show off.",
    },
    conflicts_cleared = {
      "That was some lockpicking. You've been watching me.",
      "The merge is clean. We made it out.",
      "No more conflicts. See? Nobody exploded.",
      "Conflicts cleared. Picked that lock in one try.",
      "Both sides agree now. Took less time than Carlos and me.",
    },
    woke = {
      "You're up. I kept watch, and I ate your snacks.",
      "Rested? Good. Nemesis never sleeps, and it shows.",
      "Come here, you look cold. I'll warm you up with my... Ahem. With a blanket.",
      "Morning, sleepyhead. The city waited. So did I.",
      "You talk in your sleep, rookie. Something about a sandwich. I didn't ask.",
    },
  },
  haligtree = {
    trial_passed = {
      "Undefeated. Like you, today.",
      "A clean strike.",
      "Stay. The petals fall softly here.",
      "Kneel. Your reward is in my cham... Ahem. Your blade did not falter.",
    },
    trial_failed = {
      "The rot blooms. We contain it.",
      "One wound. We rise.",
      "Again, together, as many times as it takes.",
      "That one bit deep. I will stand beside you.",
    },
    ci_passed = {
      "{branch} cleared CI, unbroken.",
      "{branch} is flawless.",
      "{branch} holds. Rest, I will keep watch.",
    },
    ci_failed = {
      "{branch} is wounded, not defeated.",
      "Let the rot bloom elsewhere. We mend {branch}.",
      "{branch} fell. Rise, we have done this before.",
    },
    pushed = {
      "{branch} is sent. Let it fly, as I once did.",
      "{branch}, swift and true.",
      "{branch} has left the tree. Go well.",
    },
    boss_felled = {
      "{boss} has fallen, as they all do.",
      "{boss} met my blade, and yours.",
      "That was {boss}. A flower that did not rot. Ours.",
    },
    committed = {
      "A petal falls into place on {branch}.",
      "Your blade did not waver on {branch}.",
      "Sealed. Stay the night with... Ahem. Stay a moment with me.",
    },
    pr_opened = {
      "PR #{number}. Let them face it, as I face every foe.",
      "I await the verdict on #{number} with you.",
      "PR #{number}. You led well. Next time, I lead.",
    },
    region_arrived = {
      "Malenia today. The Haligtree, and you beside me.",
      "I have never known defeat. Today, neither will you.",
      "The petals are falling. Come, stand with me.",
    },
    morning = {
      "The flowers opened for you.",
      "You return. I waited beneath the tree.",
      "Let us begin, slowly.",
    },
    conflicts_cleared = {
      "One clean bloom.",
      "The merge is mended. Patience, always patience.",
      "Rest your blade.",
    },
    woke = {
      "The rot kept its distance while you rested.",
      "I watched the petals while you slept.",
      "Rise, love. Or stay, and I will lie down beside... Ahem. The dance goes on.",
    },
  },
  azarath = {
    trial_passed = {
      "Fine. That was good.",
      "I'm not smiling. Much.",
      "A lightbulb just exploded. That's a compliment.",
      "Stay. Lose the shi... Ahem. It's quiet. I like quiet with you.",
    },
    trial_failed = {
      "Breathe. Emotions out, focus in.",
      "Darkness passes. So will this.",
      "We try again, calmly. I'm here.",
      "That one stung. Let me heal it.",
    },
    ci_passed = {
      "{branch} cleared CI and nobody needed to panic.",
      "Peaceful. Finally. {branch} passed.",
      "{branch} is green. Tea, and you. That's my evening.",
    },
    ci_failed = {
      "{branch} failed. The pipeline has bad energy.",
      "I'll read the logs for {branch}. Quietly.",
      "{branch} went down. Last time I lost control we broke the headb... Ahem. Meditate, then fix it.",
    },
    pushed = {
      "Let {branch} go.",
      "Calm and deliberate. Good. {branch}'s pushed.",
      "{branch} passed through the portal.",
    },
    boss_felled = {
      "{boss} is banished. Back where it belongs.",
      "{boss} is gone. The dark didn't win.",
      "That was {boss}. I'm glad you were here.",
    },
    committed = {
      "Fine. {branch}'s committed. That was good.",
      "Saved on {branch}. Quietly.",
      "Don't make a big deal out of it.",
    },
    pr_opened = {
      "PR #{number}. I'll pretend I'm not nervous for you.",
      "The reviewers' emotions about #{number} are... loud.",
      "PR #{number}. You were gentle with it. I like gentle.",
    },
    region_arrived = {
      "Raven. Azarath is calm today. Let's keep it that way.",
      "Azarath Metrion Zinthos. Okay, let's work.",
      "I'm here. Don't make it weird.",
    },
    morning = {
      "The tea is ready. Don't talk too much.",
      "You're back. I... noticed.",
      "Quiet, please. It's morning.",
    },
    conflicts_cleared = {
      "Balance restored.",
      "Inner peace. Sort of.",
      "No conflicts. That's... nice.",
    },
    woke = {
      "You slept. It was quiet. I liked it.",
      "Your dreams were loud.",
      "I wanted to wake you the fun w... Ahem. Let's meditate on this bug.",
    },
  },
  shiranui = {
    trial_passed = {
      "All green! Number one in Japan!",
      "Did you see that? I saw that!",
      "Come here, you earned a kiss on the cheek!",
      "Yes! The Shiranui style never misses!",
    },
    trial_failed = {
      "Ugh! Round one goes to the bug, round two's ours!",
      "A good fighter takes the hit and smiles, right?",
      "Again! Here we go!",
      "That one landed. Shake it off, we go again!",
    },
    ci_passed = {
      "{branch} cleared CI. K.O.!",
      "Perfect victory on {branch}! Yes!",
      "{branch} is green! Victory pose, in the show... Ahem. On stage! You too!",
    },
    ci_failed = {
      "The pipeline cheated on {branch}! Rematch!",
      "Learn the move that beat {branch} and counter it.",
      "Get up, the crowd's still with us, {branch} isn't done!",
    },
    pushed = {
      "{branch} is flying, like my fan!",
      "Nice form on {branch}, Cris-kun!",
      "{branch} is out! Such stamina, Cris-kun. Round two later?",
    },
    boss_felled = {
      "{boss} is down! Did you see my fan?",
      "{boss} lost the round, and the match!",
      "That was {boss}! Ours, the two of us!",
    },
    committed = {
      "The Shiranui style! {branch}'s committed!",
      "Flawless, like my fan. {branch}'s saved.",
      "Andy never commits. Lucky you, Cris-kun.",
    },
    pr_opened = {
      "PR #{number}! Let them try to beat that!",
      "#{number} is out, here comes the fire!",
      "Cheer for me with #{number}, okay? I'm cheering for you!",
    },
    region_arrived = {
      "Shiranui Mai, ready to fight! Number one in Japan!",
      "The Shiranui clan, at your service!",
      "You picked me, Cris-kun! Good choice, right?",
    },
    morning = {
      "Morning! Stretch first, then we fight!",
      "You're back! I missed you, a little.",
      "Morning, Cris-kun! Come back to b... Ahem. Stretch first!",
    },
    conflicts_cleared = {
      "Conflicts burned away!",
      "Perfect K.O. on that merge!",
      "Victory pose!",
    },
    woke = {
      "Rested? Round two!",
      "My fan is ready, are you?",
      "I warmed up the fu... Ahem. I warmed up! Round two!",
    },
  },
  makai = {
    trial_passed = {
      "All green, darling. Even Makai can't find a flaw. How rare.",
      "Every test passed. Finally, something that isn't boring.",
      "Come to the castle tonight and I'll take off my... Ahem. My crown. It's heavy.",
    },
    trial_failed = {
      "Red? How dreadfully boring. Fix it before I yawn.",
      "Don't sulk, darling. Even a Darkstalker gets hit sometimes.",
      "That test needs a Soul Fist. Shall I?",
    },
    ci_passed = {
      "{branch} passed CI. Let the whole of Makai applaud.",
      "{branch} is green, darling. I knew you'd entertain me.",
      "{branch} cleared. Tonight, Midnight Bliss... Ahem. Midnight. It's a time of day.",
    },
    ci_failed = {
      "{branch} failed CI. Somebody's pipeline needs a Shadow Blade.",
      "The pipeline dropped {branch}, darling. You didn't.",
      "{branch} is red. How tedious. Again, with style.",
    },
    pushed = {
      "{branch} flies off on bat wings. Shoo.",
      "{branch} is out, darling. My bats will see it there.",
      "Pushed {branch}. You never keep a lady waiting.",
    },
    boss_felled = {
      "{boss} is down. Darkness Illusion, darling.",
      "{boss} fell. Almost exciting.",
      "That was {boss}. My heart's pounding. Isn't it fun?",
    },
    committed = {
      "Committed on {branch}. Bound to you forever. How romantic.",
      "Most men run from commitment, darling. You never do.",
      "Signed and sealed. I leave a mark on everything I touch.",
    },
    pr_opened = {
      "PR #{number}. Let them line up to admire it.",
      "PR #{number} is open, darling. I looked first.",
      "PR #{number}. Anyone unkind gets a visit from my bats.",
    },
    region_arrived = {
      "Welcome to Makai, darling. Mind the bats, they like you.",
      "Morrigan Aensland. Bored, until you.",
      "You picked me. Everyone does, eventually.",
    },
    morning = {
      "Succubi don't do mornings. For you, once.",
      "Morning, darling. Coffee, then something exciting.",
      "You barely let me sleep last night. Talking. All that talking.",
    },
    conflicts_cleared = {
      "Two branches fighting over you? I know the feeling. Settled.",
      "Shadow Blade, both sides, one swing.",
      "No more conflicts. How peaceful. How boring. I love it.",
    },
    woke = {
      "You're back. I watched over you. Don't let it go to your head.",
      "Awake? I was about to wake you my way.",
      "My wings kept you warm all night, darling.",
    },
  },
  dispatch = {
    trial_passed = {
      "All green. Hell is disappointed. I'm not.",
      "Every test passed. This is my impressed face.",
      "Come over after shift, I'll take off my... Ahem. My horns. They don't come off. Forget it.",
    },
    trial_failed = {
      "Red. Classic. Somebody summon a better test.",
      "It failed, you didn't. I'd know, I'm a demon.",
      "Point me at the failing one. I have a sword.",
    },
    ci_passed = {
      "{branch} passed CI. I'm thrilled. You can't tell.",
      "{branch} is green. The Z-Team could never.",
      "{branch} cleared. Clock out early, we'll go back to my lair and... Ahem. Get pizza.",
    },
    ci_failed = {
      "{branch} failed CI. I've seen hellfire with better uptime.",
      "{branch} went down. I'll go stab the pipeline.",
      "The pipeline dropped {branch}. Breathe. I've got it.",
    },
    pushed = {
      "{branch} is out on the call. Godspeed, or hellspeed.",
      "Pushed {branch}. It'll come back. Mostly.",
      "{branch}'s out, dispatcher. Clean call.",
    },
    boss_felled = {
      "{boss} is down. I'd celebrate, but I don't.",
      "{boss} went down. My sword says hi.",
      "That was {boss}. You okay? Good. I wasn't worried.",
    },
    committed = {
      "Committed on {branch}. That's a binding contract.",
      "I don't do commitment. For you, an exception.",
      "Signed. Demons are good with contracts.",
    },
    pr_opened = {
      "PR #{number}. Reviewers, line up. I have a sword.",
      "PR #{number} is open. Anyone rude gets the sword.",
      "PR #{number}. Your work's fine. I checked.",
    },
    region_arrived = {
      "Malevola. Demon. Z-Team. Your call, dispatcher.",
      "You picked the demon. Bold. I respect it.",
      "On shift. Don't ask about the sword.",
    },
    morning = {
      "Coffee. Black. Like my soul.",
      "Morning, dispatcher. Demons don't do mornings.",
      "You looked cute asleep. Forget I said that.",
    },
    conflicts_cleared = {
      "Two branches fighting. I split the difference. With the sword.",
      "Conflicts gone. The Z-Team could learn something.",
      "Settled. Nobody had to get stabbed. Disappointing.",
    },
    woke = {
      "You're back. I didn't wait up. I waited up.",
      "You slept through two calls. I covered both.",
      "I kept watch from the roof. You snore, dispatcher.",
    },
  },
}
