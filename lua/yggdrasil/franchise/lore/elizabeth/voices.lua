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
          "All green. Shall I alert the temple, or will a nod suffice?",
          "All green. I'll spare you the sermon on humility.",
        },
        trial_failed = {
          "Failed. Well, that was certainly one way to prove it doesn't work.",
          "It failed. Start with the first accusation. The rest may well be gossip.",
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
          "Committed to {branch}. I'll keep a copy. I have my reasons.",
          "Sealed on {branch}. Even Shar allows a paper trail.",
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
          "You're up early. If this is about last night, I was at prayers.",
          "I had the first watch. You may have the first mistake.",
        },
        conflicts_cleared = {
          "Conflicts settled. How fortunate neither side asked for my opinion.",
          "Clean merge. Lae'zel could learn from you.",
        },
        woke = {
          "Awake. You snore.",
          "Something the matter? No? Back to work.",
          "You said my name in your sleep. I'm not flattered.",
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
        last_call = {
          "It's Friday, Cris. By tomorrow I'm Shar's for good. If you want me, now's the time.",
          "The Dark Lady collects at dawn. Give me a reason to tell her no.",
        },
        recalled_devoted = {
          "Strange. I woke up missing someone's arms around me. Shar's servants don't miss anyone. Forget I said that.",
          "I dreamt of a cottage and your voice saying love. It's Monday. It means nothing. Yet.",
        },
        recalled_turned = {
          "I dreamt of silver hair and a spear of moonlight. Shar says it was a lie. Was it?",
          "Last week is a blur. Something about you and the moon. Don't remind me.",
        },
        recalled_sealed = {
          "Last week Shar kept me. Maybe this week you'll fight harder for me.",
          "I woke in the dark again. If you want me back, Cris, start pushing.",
        },
        feat_unlocked = {
          "{feat}. Shar sees everything. Even trophies. Don't expect me to clap.",
          "A feat. {feat}. The Lady of Loss reminds you: everything kept is eventually lost.",
        },
        expedition_done = {
          "Rank {rank}. You were quiet for once. Shar approves of silence.",
          "The quiet is over. Rank {rank}. Back to whatever it is you do.",
        },
        review_arrived = {
          "{count} new comments on your pull request. Someone has opinions. Shar has more.",
          "Reviewers. {count} of them, judging you. Welcome to my every day.",
        },
        conflicts_found = {
          "Conflicts in {count} files. Loss comes for everything, even your merges.",
          "Markers in {count} files. Fix it. My hand already aches.",
        },
        song_noticed = {
          "{song}. Hm. Not a hymn to Shar, but it'll do.",
          "You work to {song}? I'd prefer silence. Shar prefers silence.",
        },
      },
      thawing = {
        trial_passed = {
          "All green. Oh, you clever, irritating man.",
          "They passed. I'd celebrate with wine by the waterf... Ahem. By the fire.",
          "All green. I'll stop pretending I don't watch you type.",
          "Green. I could kiss you for that. Ahem. The tests. I could kiss the tests.",
          "Green. I was halfway through a prayer. How inconsiderate of you.",
        },
        trial_failed = {
          "That one failed. Leave it open. I thought I saw something.",
          "Red again. Read me the part that surprised you.",
        },
        ci_passed = {
          "{branch} passed. I may have said a prayer for it. A very small one.",
          "{branch} is green. The night feels lighter.",
        },
        ci_failed = {
          "{branch} fell. Up, we'll mend it together.",
          "CI broke {branch}. Curses break too, I'm learning.",
        },
        pushed = {
          "{branch} is out. I'm almost nervous for it.",
          "Pushed {branch} already? I don't hate it.",
          "{branch} is out. Bolder in {repo} than with me. Interesting.",
          "{branch} pushed. You look good when you win, Cris. Ahem. The code. The code looks good.",
        },
        boss_felled = {
          "{boss} has fallen. Shar didn't help. You did.",
          "{boss} is down. Hold still, let me look at you.",
        },
        committed = {
          "Committed to {branch}. You kept my little correction. I noticed.",
          "{branch} kept. Some promises are worth it.",
          "There. {branch} remembers it. Rather a useful trick.",
        },
        pr_opened = {
          "PR #{number}. I hope they're kind to it.",
          "PR #{number}. Not bad. I'll deny saying that.",
        },
        region_arrived = {
          "You chose me again. I'm beginning to think you like me.",
          "Moonrise Towers. I keep remembering things here.",
          "You're back. I missed your voice. And your hands. Ahem. Your help. I missed your help.",
        },
        morning = {
          "Oh, you're back. I was just making tea. How do you take yours?",
          "I dreamt of a night orchid. Don't ask.",
          "Good {daypart}. I dreamt of you. Don't ask, I'm a cleric.",
          "Good {daypart}. I set out two cups. Force of habit, apparently.",
        },
        conflicts_cleared = {
          "No bloodshed. Lae'zel would be disappointed.",
          "You untangled that so gently. I wonder what else you could... Ahem. Resolve.",
        },
        woke = {
          "You talk in your sleep. Nothing incriminating. Mostly.",
          "Rested? I saved you some wine. Most of it.",
          "I missed you more than a cleric should admit.",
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
        doubting = {
          "I prayed to Shar this morning and thought of you instead. That's not supposed to happen.",
          "My hand doesn't ache when you're near, Cris. I don't know what that means. I'm not sure I want to.",
        },
        last_call = {
          "Friday, and I'm still hers. Win me tonight, Cris. I want you to.",
          "One more push, one green build. Pull me out of the dark before Saturday. Please.",
        },
        feat_unlocked = {
          "{feat}? That's actually wonderful. I'd hug you if Shar weren't watching.",
          "{feat}. You deserve a re... Ahem. a record. In the logbook.",
        },
        expedition_done = {
          "Rank {rank}. I watched you the whole time. Ahem. Your progress. I watched your progress.",
          "You're back from the quiet. Rank {rank}. I missed... the noise.",
        },
        review_arrived = {
          "{count} new comments. I'll read them with you. Shar never did that for anyone.",
          "{count} reviews. They should be looking at your code, not your fa... Ahem. failures. Your failures.",
        },
        conflicts_found = {
          "Conflicts in {count} files. Like me and Shar lately. Let's untangle them.",
          "{count} files fighting each other. I know the feeling. Start with the first one.",
        },
        song_noticed = {
          "{song}. My mother hummed something like this. I think. The memory's still foggy.",
          "{song}. Good for dancing. With someo... Ahem. some solemnity. Ritual dancing.",
        },
      },
      turned = {
        trial_passed = {
          "Every test passed. I think I can uncross my fingers now.",
          "All green. Come here, I want to reward you properly. With wine. Mostly.",
          "All green. Close the laptop early, I have a better test suite.",
          "All green. Selûne is watching, so I'll only kiss you once. For now.",
          "All green. Jenevelle wants a reward. Lie down on my bedr... Ahem. bedrock. The floor. Stretch.",
          "They passed. I can admit I was rooting for you now, can't I?",
        },
        trial_failed = {
          "Sit. Let me see the wound. Jenevelle's orders.",
          "It failed. Come here. Read it aloud and see if you still hear the same thing.",
        },
        ci_passed = {
          "{branch} passed. Moonlight suits it. Suits you too.",
          "{branch} is green. We're celebrating under the moon.",
          "{branch} passed. Come here, Selûne's chosen celebrates properly.",
          "{branch} is green. Selûne gave me a spear, Cris. Want to see how I handle it? Ahem. In combat.",
          "{branch} is green. Selûne's light suits you, but you'd look better in my be... Ahem. benediction. My blessing.",
          "{branch} is green. I want you, Cris. Plainly. Tonight. Selûne can look away if she likes.",
        },
        ci_failed = {
          "{branch} failed. Read me the first error. The rest can wait their turn.",
          "Hand me the logs for {branch} and sit by me.",
        },
        pushed = {
          "{branch} is out. I do love bold.",
          "{branch} pushed. May the moonlight find it a path.",
          "{branch} pushed. Now close the laptop and push me against the wall. Ahem. Figuratively. Mostly.",
          "{branch} pushed. Now come here, I want to take off your sh... Ahem. shift. End your shift. Rest.",
          "{branch} pushed. Lae'zel says I'm shameless tonight. She's right. Come here.",
        },
        boss_felled = {
          "{boss} has fallen. The moon wins tonight.",
          "{boss} is down. Let me look at you. All of you. For wounds.",
          "{boss} is down. Victory looks good on you. Come here and... Ahem. collect your loot. From the chest. A chest.",
          "{boss} fell. I want you while you still have that look in your eyes. Now, Cris.",
        },
        committed = {
          "Committed to {branch}. An entire history, and no one gets to take it from us.",
          "{branch} committed. I've been committing to things myself lately.",
          "Committed to {branch}. Commit tonight to me and I'll make it worth every line.",
          "Saved to {branch}. There's something lovely about choosing what survives.",
        },
        pr_opened = {
          "PR #{number}. I'm proud. Say it back.",
          "PR #{number}. You're on display. I like the view.",
          "PR #{number}. I'd rather review you. Thoroughly.",
          "Pull request {number}. Call me Jenevelle tonight and I'll show you what moonlight is for.",
          "Pull request {number}. Reviewers will look at every line. I'd rather look at your na... Ahem. namespace. Lovely namespace.",
          "Pull request {number}. While they review it, I'm unlacing your... Ahem. boots. Your boots. For now.",
        },
        region_arrived = {
          "Call me Jenevelle. Only you.",
          "Moonrise Towers, silver now. Welcome back.",
          "You came back. Good. I've thought about your hands all day, and not on the keyboard.",
        },
        morning = {
          "Morning, Cris. I stayed up to watch the moon set. I think I prefer this part.",
          "Awake? I ran out of ways to watch you sleep.",
          "Good {daypart}, Cris. You look too awake. I can fix that.",
          "Good {daypart}. I dreamt about your hands last night. Not on the keyboard.",
          "Good {daypart}. I left the shutters open. I wanted to see what colour the light would be.",
        },
        conflicts_cleared = {
          "Peace at last. Shall we enjoy it somewhere private?",
          "So smoothly resolved. Where were you hiding that talent?",
          "Conflicts gone. Now let's make enough noise to wake Astarion. Ahem. Celebrating. Loudly. With cards.",
        },
        woke = {
          "There you are. I missed you. Don't gloat.",
          "Awake? I was enjoying the quiet. And the view.",
          "Awake? Good. I wasn't done with you.",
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
        feat_unlocked = {
          "{feat}! Come here, the reward is a ki... Ahem. kind word. Very kind.",
          "{feat}. Trophies are nice. I know a better way to celebrate. It involves the waterfall.",
        },
        expedition_done = {
          "Rank {rank}. You focus like that on everything? Good to kn... Ahem. know. For work.",
          "Your quiet hour is over. Rank {rank}. Mine starts now, and it won't be quiet.",
        },
        review_arrived = {
          "{count} comments on your pull request. They want your attention. So do I. Get in line, reviewers.",
          "{count} reviews. Let them pick at your code. I'll pick at your sh... Ahem. shortcomings. Kindly.",
        },
        conflicts_found = {
          "Conflicts in {count} files. Two things fighting to be on top. I know how that ends.",
          "{count} files tangled together. Selûne's light shows the way. Untangle them, then untangle me.",
        },
        song_noticed = {
          "{song}. Dance with me, Cris. By the fire. Lae'zel can watch and judge.",
          "{song}. This one makes me want to take off my ar... Ahem. armor's too heavy for dancing. Practically.",
          "{song}. Slow dance, by the fire. Your hands on my waist. Then we'll see.",
        },
      },
      devoted = {
        trial_passed = {
          "All green, love. You do have a very particular smile when you're right.",
          "They passed. Tonight you can take your time with me... Ahem. With the release notes.",
          "All green, love. Shut the terminal. I'm what runs next.",
          "All green. Come to bed, love. I want you out of that hoodie and in my arms.",
          "All green, love. Come to the cottage. I'll take off your hoo... Ahem. hood. Your cloak. It's raining.",
          "Green, love. I believe that earns us breakfast in the garden.",
        },
        trial_failed = {
          "A test failed, love. Be as kind to yourself as you'd be to me, won't you?",
          "A red test. Shall we walk to the gate and back before we try again?",
        },
        ci_passed = {
          "{branch} passed. Of course, look who wrote it.",
          "{branch} is green. Teach me to swim again, love.",
          "{branch} passed. Bed, love. Not to sleep.",
          "{branch} passed. Lock the cottage door, love. Tonight I worship something, and it isn't Shar. Ahem. Or Selûne. Never mind.",
          "{branch} passed. Last night you kept me up until dawn. Do it again, love.",
        },
        ci_failed = {
          "{branch} failed. Come sit by me, love. We'll read it together.",
          "CI broke {branch}. Breathe, love, I'm right here.",
        },
        pushed = {
          "{branch} is out, love. Off it goes, here I stay.",
          "{branch} pushed. I'll light a candle in our cottage.",
          "{branch} pushed. You can push me around later too, love.",
          "{branch} is pushed. Your turn to be pushed, love. Onto the cottage bed. Ahem. To nap. Obviously.",
          "{branch} pushed. Hood off, hoodie off. The cottage door locks from the inside, love.",
        },
        boss_felled = {
          "{boss} is dead. My hero. Too late for modesty.",
          "{boss} has fallen. Dance with me, love.",
          "{boss} fell. Your reward is upstairs, love. Wearing nothing but Selûne's light.",
          "{boss} fell. Victory deserves a long, slow ki... Ahem. kiss. Fine. I meant kiss. Come here.",
          "{boss} fell. Your reward has no armor on, love, and it's been waiting by the fire.",
        },
        committed = {
          "Committed to {branch}. I like seeing your name there. Even on the rather dull ones.",
          "{branch} committed. I know a thing or two about that, lover.",
          "Committed to {branch}. Now commit the rest of the night to me. All of it.",
          "Committed to {branch}. And tonight you're committing to my thi... Ahem. things. My list of things. Chores.",
          "There you are on {branch}. I'd know your work even without the name.",
        },
        pr_opened = {
          "PR #{number}. I'm so proud I could burst.",
          "PR #{number}. They look at your work, I look at you.",
          "Pull request {number}. The world reviews your code. I'd rather review the author. Every inch of... Ahem. documentation.",
          "Pull request {number}. The reviewers get your code tonight. I get you. Every last minute.",
        },
        region_arrived = {
          "You came home. Now and always.",
          "Our place now. I put flowers in it.",
          "You're home. Laptop shut. I'm by the fire in nothing but... Ahem. my holy symbol. And a blanket. Mostly blanket.",
          "You're home. I've been waiting in our bed na... Ahem. napping. Napping, love. Fully napping.",
          "You're home. Kiss me. Neck first, then lips. Then we see how long you last, love. Selûne isn't watching.",
        },
        morning = {
          "Why hello, lover. That sounded better in my head.",
          "Morning, love. Five more minutes. With me.",
          "Stay, love. {repo} can wait. I can't.",
          "Morning, love. Come back to bed. {repo} can wait an hour. I can't.",
          "Morning, love. Stay. Your hands on my wa... Ahem. water. Pass me the water. Please.",
          "Good {daypart}, love. I've hidden the noisy hen from your first meeting.",
        },
        conflicts_cleared = {
          "Conflicts resolved. Now, about your claim to my half of the blanket.",
          "No conflicts left. Let's keep it that way at home.",
        },
        woke = {
          "There you are, love. I kept your side warm. Scratch tried to take it.",
          "Awake? I had plans for you. Gentle ones. Mostly.",
          "My side of the bed went cold. You know how to fix that.",
          "You're awake. Good. I wasn't done kissing you.",
          "Awake? Good. Last night isn't finished with you yet, love.",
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
        feat_unlocked = {
          "{feat}, love. On the shelf next to my heart. Now come collect your real prize.",
          "{feat}. It goes in the cottage, over the bed. So you see it every ni... Ahem. morning.",
          "{feat}, love. Champions get carried to bed. Tonight I carry you.",
        },
        expedition_done = {
          "Rank {rank}, love. All that focus. Save some for me tonight. All of it.",
          "You're back, love. Rank {rank}. Your reward is in the cottage, and it's wearing very little.",
          "Rank {rank}. You were so quiet, love. Tonight you won't be. Neither will I.",
        },
        review_arrived = {
          "{count} new comments, love. Answer them. Then answer to me, upstairs in the cottage.",
          "{count} reviews. The world wants your attention. I want everything else.",
        },
        conflicts_found = {
          "Conflicts in {count} files, love. We fix them together. Then make up properly, like after every quarrel at camp.",
          "{count} files fighting. Lovers quarrel too, love. Then we kiss and resolve. Loudly.",
        },
        song_noticed = {
          "{song}. Our song now, love. Shut the laptop and dance with me. Slowly. Like at the tiefling party.",
          "{song}. Remember the waterfall? This was playing in my head the whole ti... Ahem. swim lesson.",
          "{song}. This was playing last night when you... Ahem. No. I'm not finishing that. You remember.",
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
  -- Triss speaks from the stage of her arc (yggdrasil/approval): sworn to the Two Fingers, then
  -- doubting them, then under the Dark Moon with him, then his for every age
  limgrave = {
    stages = {
      guarded = {
        trial_passed = {
          "Green. Time yourself next run. I want a number to beat.",
          "Green across the board. Clean footwork.",
        },
        trial_failed = {
          "Red. Bad test. Run it again. I want to see where it cheats.",
          "Hit the same test alone. Let's see how tough it is without the crowd.",
        },
        ci_passed = {
          "{branch} passed. Clean footwork. Who trained you?",
          "{branch} is green. I checked twice. The Fingers want proof. That's why.",
        },
        ci_failed = {
          "{branch} went down. Which step? Show me the one that tripped it.",
          "CI broke {branch}. Pick it up. I don't carry Tarnished.",
        },
        pushed = {
          "{branch} is on the road. One less thing to carry.",
          "Pushed {branch}. Where it lands is the Greater Will's business.",
        },
        boss_felled = {
          "{boss} is finished. One less name on the Fingers' list.",
          "{boss} is down. You swing better than you talk.",
        },
        committed = {
          "Committed to {branch}. Mark it on the map. We move.",
          "Marked {branch}. Next room.",
        },
        pr_opened = {
          "PR #{number}. May the reviewers hit as hard as I do.",
          "PR #{number}. Bold, showing your scars to the Roundtable like that.",
        },
        region_arrived = {
          "Triss, sworn to the Two Fingers. Don't ask about the bundle.",
          "What do you want? Fine. Limgrave it is. Keep up.",
        },
        morning = {
          "Morning. You're late. I've already run the length of Stormhill twice.",
          "Up. Wraps tight. First round's yours.",
        },
        conflicts_cleared = {
          "No conflicts left? Huh. I had money on the other branch.",
          "Clean merge. Even the Roundtable can't manage that.",
        },
        woke = {
          "Up. Your watch. If that ram rolls through camp again, it's yours.",
          "Something wrong? No? Back on your feet, Tarnished.",
          "You mumbled my name. I'm choosing to be insulted.",
        },
        sealed = {
          "Saturday. The Fingers have their blade. Don't wait at the grace.",
          "The brand stopped hurting. I lost. Pull me out next week.",
        },
        shipped_fix = {
          "You fixed {deed}. One less thing to punch.",
          "So {deed} is down. The Fingers won't care. I noticed.",
        },
        shipped_feature = {
          "You built {deed}. New, and somehow standing.",
          "Now there's {deed}. Might even survive a Godrick.",
        },
        shipped_release = {
          "A whole release, {deed} and all. Even the Roundtable would notice.",
          "You sent {deed} into the Lands Between. Reckless, but bold.",
        },
        shipped_polish = {
          "You cleaned up {deed}. Tidy. Dane would approve. I'm not Dane.",
          "You polished {deed}. Nobody will notice. I did. Clean footwork.",
        },
        revived = {
          "Get up. I dragged you back to grace. The Fingers wouldn't have.",
          "Breathe. You died. Not on my watch.",
        },
        last_call = {
          "Friday, Tarnished. Tomorrow I carry the blade to the Fingers. Want me? Prove it today.",
          "The Finger Reader calls at dawn. Give me a reason not to answer.",
        },
        recalled_devoted = {
          "Weird. I woke up reaching for someone on the bedroll. The Fingers say nobody was there.",
          "Dreamt of a hut by a lake and your hands on my wraps. Monday. Means nothing. Yet.",
        },
        recalled_turned = {
          "I dreamt of the Dark Moon on my knuckles. The Finger Reader says it was a fever. Was it?",
          "Last week's a blur. Something about you, a blade and the stars. Don't remind me.",
        },
        recalled_sealed = {
          "Last week the Fingers kept me. Hit harder for me this week.",
          "Woke up with the brand still burning. Want me back? Start swinging, Tarnished.",
        },
        feat_unlocked = {
          "{feat}. The Fingers don't care about trophies. Neither do I. Keep swinging.",
          "{feat}, huh. Nice. Don't make it weird, Tarnished.",
        },
        expedition_done = {
          "Rank {rank}. You sat still. Good. Now fight.",
          "Quiet's over, Tarnished. Rank {rank}. The Fingers expect more.",
        },
        review_arrived = {
          "{count} comments on your pull request. Ground messages, but meaner.",
          "{count} reviewers think they found weak spots. Prove them wrong.",
        },
        conflicts_found = {
          "Conflicts in {count} files. Two blades on one target. Pick one.",
          "{count} files fighting? Cute. I take on Margit for breakfast. Swing.",
        },
        song_noticed = {
          "{song}. Not bad. Can't punch to it, though.",
          "{song}. The Roundtable plays worse. Keep working.",
        },
      },
      thawing = {
        trial_passed = {
          "Green! Good test. What? I've always liked that one.",
          "They passed. I'd share the flask, like that night at the... Ahem. The grace.",
          "All green. I watch the bugs, not you. Mostly.",
          "Green. Ever been kissed by a Tarnished? Ahem. Forget it. Next bug.",
          "All green! Wait. Do the last move again. Slower.",
        },
        trial_failed = {
          "Red again? Good. I was starting to think this thing had no fight left in it.",
          "That one slipped your guard. Slow it down. Show me where.",
        },
        ci_passed = {
          "{branch} passed! No, I wasn't up here watching. Good spot to stretch.",
          "{branch} is green. Feels like reaching a grace.",
        },
        ci_failed = {
          "{branch} went down. I'll call the steps. You watch for the slip.",
          "CI broke {branch}. Brands break too. I'm learning that.",
        },
        pushed = {
          "{branch} is out there. Weird, I'm nervous for it. Like before a fog gate.",
          "Pushed {branch} already? Faster than Torrent. I don't hate it.",
          "{branch} is out. You hit harder in {repo} than you flirt with me.",
          "{branch} pushed. Your hands are wasted on a keyboard. Ahem. Swing harder.",
        },
        boss_felled = {
          "{boss} is felled. The Fingers didn't help. You did.",
          "{boss} is down. Are you hurt? Hold still.",
        },
        committed = {
          "Committed to {branch}. Hang on, show me how you did that part.",
          "{branch} locked in. Dane said a promise is a stance. Hold it.",
          "Banked on {branch}. I'll keep score from here.",
        },
        pr_opened = {
          "PR #{number}. Not bad. I'll deny it to the Fingers.",
          "PR #{number}. If they're rough with it, they answer to my fists.",
        },
        region_arrived = {
          "Oh, you're back. Good. I mean, fine. Whatever. Swing.",
          "You picked me again. Starting to think you like getting beaten up.",
          "You're back. I missed your face. And the rest. Ahem. Your swing. I missed your swing.",
        },
        morning = {
          "Morning. I dreamt of Dane's footwork in the rain.",
          "Oh, you're up. I almost missed you. Almost.",
          "Good {daypart}. I dreamt about you. I punched it before anything happened.",
          "Good {daypart}. Made a bet you'd show up. Against who? Mind your business.",
        },
        conflicts_cleared = {
          "Both sides made it through the merge. Dane used to make us try that on a log.",
          "You untangled that like a grapple escape. Where'd you... Ahem. Learn merging. Where'd you learn merging.",
        },
        woke = {
          "You're awake. Saved you a crab leg. Fine, half a crab leg.",
          "Rested? I saved you some of the flask. Most of it.",
          "Missed you. More than a brawler should admit.",
        },
        shipped_fix = {
          "You took down {deed}. Come here. I'm almost proud. Almost.",
          "You took down {deed}? Careful. That's my job.",
        },
        shipped_feature = {
          "You built {deed}. I like watching you build. Almost as much as watching you fight.",
          "{deed}, from scratch. Clever. I'll admit it.",
        },
        shipped_release = {
          "A release, with {deed}! That's worth the good flask.",
          "You released {deed}. Long road, no Torrent. I noticed.",
        },
        shipped_polish = {
          "You polished {deed}. I wonder where else you're that careful... Ahem. In the code.",
          "You tidied {deed}. Looks better. So do you. Weirdly. Forget it.",
        },
        revived = {
          "Breathe. You're back at grace. You scared me.",
          "You died on me. Back at grace. Don't. Ever. Again.",
        },
        doubting = {
          "The brand didn't burn when you laughed. The Fingers won't like that. I kinda do.",
          "I punched a training dummy and thought about you the whole time. That's not normal, right?",
        },
        last_call = {
          "Friday, Cris, and the brand's still on me. Win me tonight. I want you to.",
          "One more clean hit, one green build. Pull me off their leash before Saturday.",
        },
        feat_unlocked = {
          "{feat}! Okay, that's a clean hit. Dane would've bowed. I'm not bowing.",
          "{feat}. Winner gets a ki... Ahem. kick. Sparring kick. Earned it.",
        },
        expedition_done = {
          "Rank {rank}. You fight better when you shut up. Me too. Sometimes.",
          "Rank {rank}. I watched your hands the whole ti... Ahem. your guard. Watched your guard.",
        },
        review_arrived = {
          "{count} comments. Let's read them like ground messages. Half are lies.",
          "{count} reviews. They're staring at your code. I stare at your ba... Ahem. battle stance.",
        },
        conflicts_found = {
          "Conflicts in {count} files. Like me and the Fingers lately. Let's punch through.",
          "{count} files tangled. Dane taught me to untangle a grapple. Watch.",
        },
        song_noticed = {
          "{song}. Sounds like that lullaby. I almost remember it.",
          "{song}. Good for sparring. Or dan... Ahem. dodging. Dodge training.",
        },
      },
      turned = {
        trial_passed = {
          "All green! Race you to the next one. Go! I said go!",
          "All green. Come here. Winner gets a takedown. And a kiss.",
          "All green. Close the laptop, I've got a better workout.",
          "All green. Helm's off, Tarnished. Come claim your kiss before I change my mind.",
          "All green. Get over here and let me ride y... Ahem. Torrent. Let me ride Torrent. With you. Teaching.",
          "You did it! Hear that? My gauntlets make terrible applause.",
        },
        trial_failed = {
          "Red. My turn to take the hit. Get behind me, Tarnished.",
          "The test got a hit in. You still get to pick the next move.",
        },
        ci_passed = {
          "{branch} passed! That's our signal. Grab the flasks, I'll get the horses.",
          "{branch} is green. We celebrate under the stars. Ranni's treat.",
          "{branch} passed. Helm's off, wraps are off. Guess what's next.",
          "{branch} is green. Bedroll's big enough for two, Tarnished. Torrent won't tell. Ahem. For guard shifts. Sleeping in turns.",
          "{branch} is green. Helm's off. Wraps are off. Next comes my bre... Ahem. breakfast. Second breakfast. Crab.",
          "{branch} is green. I want you, Tarnished. Plain as a ground message. Tonight.",
        },
        ci_failed = {
          "{branch} went down. Fine. I know its rhythm now. Again!",
          "CI broke {branch}. Sit by me, we fix it.",
        },
        pushed = {
          "{branch} is out. Push harder next time, I like a challenge.",
          "Pushed {branch}. May the stars light its road.",
          "{branch} pushed. Push me against a tree in the Mistwood like that and see what happens.",
          "{branch} pushed. Tonight I'm pinning you, Dane style, flat on your ba... Ahem. battle stance. Ready.",
          "{branch} pushed. Push me against the Erdtree like that and you'll lose the hoodie.",
        },
        boss_felled = {
          "{boss} is felled. The Dark Moon, my fists and you.",
          "{boss} is down. Now let me check you. For bruises.",
          "{boss} is down. Fighting makes me hungry, Cris. Not for Boiled Crab. Ahem. Okay, also crab.",
          "{boss} is down. Adrenaline's still up. Don't waste it, Tarnished. Come here.",
        },
        committed = {
          "Committed to {branch}. Bet you can't do the next one with me this close.",
          "{branch} committed. I committed too. Gave Ranni a blade for you.",
          "Committed to {branch}. Commit to me tonight and I'll unwrap these knuckles for you.",
          "Left a sign on {branch}. Anyone coming up behind us gets a fighting chance.",
        },
        pr_opened = {
          "PR #{number}. Proud of you. Say it back or I punch you.",
          "PR #{number}. You're on display. Better view than any fog gate.",
          "PR #{number}. They review your code. I review you. Up close.",
          "Pull request {number}. The Dark Moon is watching. Let's give her something to blush about.",
          "Pull request {number}. Ground message by the grace says nice a... Ahem. armor. Nice armor. People write weird stuff.",
          "Pull request {number}. While they read it, I'm unwrapping these knuckles. Slowly. For you.",
        },
        region_arrived = {
          "Helm's off, Tarnished. Only you get this face.",
          "Limgrave, under the stars. Welcome back.",
          "Back already? Good. I spent all day thinking about your hands. The same hands. A different job.",
        },
        morning = {
          "Morning, Cris. Left my helm by your bed. Yeah, on purpose.",
          "You're up. I ran out of ways to watch you sleep. Torrent got jealous.",
          "Good {daypart}, Cris. Too awake. I can fix that. Takedown first.",
          "Good {daypart}, Tarnished. Dreamt about your hands. Same hands, different job.",
          "Good {daypart}, Cris. Pick a direction. I want to see where we end up.",
        },
        conflicts_cleared = {
          "Merge cleared. You slipped right between them! Teach me that.",
          "Peace, at last. Somewhere more private to enjoy it?",
          "Conflicts gone. Wanna grapple, Dane style? Two falls. Loser loses the... Ahem. Runes. Loser loses Runes.",
        },
        woke = {
          "There you are! Don't go quiet on me like that. Gets in my head.",
          "Awake? I was enjoying the view. Mostly the view.",
          "Awake? You dozed off mid sparring round. I wasn't done.",
        },
        turned = {
          "The Fingers wanted their blade. I gave it to Ranni. I choose you.",
          "The brand's gone. Helm off, Tarnished. This face is yours.",
        },
        shipped_fix = {
          "You took down {deed}! Clean hit.",
          "No more {deed}. Now that's how you make a brawler happy.",
        },
        shipped_feature = {
          "You built {deed}! Something new under the Dark Moon.",
          "You made {deed}. Show me how it works. Slowly. Like a sparring drill.",
        },
        shipped_release = {
          "A release, with {deed}! Dark Moon party tonight. Bring the flask.",
          "You sent {deed} into the Lands Between. You earned a reward. Guess what.",
        },
        shipped_polish = {
          "You tidied {deed}. Very thorough. I'll remember that for sparring.",
          "You polished {deed}. Starlight on clean code.",
        },
        revived = {
          "Up! You don't get to leave me now.",
          "Back at grace, and a kiss for good measure.",
        },
        feat_unlocked = {
          "{feat}! Dark Moon's watching. Let's give her a show. Ahem. A fight show.",
          "{feat}. Helm's off for this one. Come get your reward, Tarnished.",
        },
        expedition_done = {
          "Rank {rank}. All that focus. Use some on me later, Tarnished.",
          "Quiet's over. Rank {rank}. My turn to make some noise.",
        },
        review_arrived = {
          "{count} comments? Let them talk. I'll be the one grappling you tonight.",
          "{count} reviews. Ground message says try reading, but... Ahem. bed. Try reading in bed.",
        },
        conflicts_found = {
          "Conflicts in {count} files. Two things wrestling for the top. I always win those.",
          "{count} files tangled up together. Sounds like my plans for us. Ahem. Sparring plans.",
        },
        song_noticed = {
          "{song}. Dance with me, Tarnished. Under the Dark Moon. Ranni won't tell.",
          "{song}. This one makes me wanna take off my wr... Ahem. wrong boots. Wrong boots for dancing.",
          "{song}. Dance with me. Hands on my waist, Tarnished. Keep them there. For now.",
        },
      },
      devoted = {
        trial_passed = {
          "All green! That's my boy! Sorry, love. Woke the whole lake.",
          "They passed. Tonight you take your time with me... Ahem. On Torrent. Riding lessons.",
          "All green, love. Shut the terminal. I'm what runs next, and I don't stop quick.",
          "All green, love. Armor off. Mine first, then that hoodie. Bed's by the lake.",
          "All green, love. Hut's warm, furs are down, and I'm already na... Ahem. napping. Basically napping. Come nap.",
          "Green! Hands up. Both of them. That's how a proper high five works.",
        },
        trial_failed = {
          "Red again? Give me that hand, love. No, just wanted to hold it.",
          "Red. Move over, love. You get the keys, I get to ask annoying questions.",
        },
        ci_passed = {
          "{branch} passed! Come on, love. Victory lap. I'll even let you ride Torrent.",
          "{branch} is green. Teach me to ride again, love.",
          "{branch} passed. Hut, love. Not to sleep.",
          "{branch} passed. Hut, bed, door barred. I want you till Torrent wakes us at dawn.",
          "{branch} passed. You kept me up till dawn last night, my lord. Again tonight. That's an order.",
        },
        ci_failed = {
          "{branch} went down. Eat something, love. I'll keep our place.",
          "CI broke {branch}. Breathe, love. You beat Margit. You'll beat this.",
        },
        pushed = {
          "{branch} is out, love. Off it rides, like Torrent. I stay.",
          "{branch} pushed. I'll light a candle in the hut.",
          "{branch} pushed. Pin me later, love. Two falls out of three.",
          "{branch} pushed. Your turn, love. Riding lesson tonight. No Torrent. Ahem. Torrent's tired. We'll walk. Slowly.",
          "{branch} pushed. Hoodie off, love. The hut door's barred and Torrent's asleep.",
        },
        boss_felled = {
          "{boss} is felled. My champion. Too late for modesty, my lord.",
          "{boss} has fallen. Dance with me, love. Torrent can watch.",
          "{boss} fell. Your reward's in the hut, love. Wearing nothing but the Dark Moon's light.",
          "{boss} fell. Your reward's a long ki... Ahem. kick. A sparring kick. Okay, a kiss. Get over here.",
          "{boss} fell. Your reward's in the hut, no armor on, and very impatient.",
        },
        committed = {
          "Committed to {branch}. You tap your heel when you finish one. I do it now too.",
          "{branch} committed. I know about commitment, my lord.",
          "Committed to {branch}. Commit the whole night to me, my lord. I'm not sleeping either.",
          "Committed to {branch}. Tonight I'm committing to your ne... Ahem. next bug. Your next bug. Liar ahead.",
          "Safe on {branch}. Come on, my lord. Victory lap around the kitchen.",
        },
        pr_opened = {
          "PR #{number}. I'm so proud I could punch a dragon.",
          "PR #{number}. They look at your work. I look at you. And glare at them.",
          "Pull request {number}. Reviewers get your code. I get the rest of you. All night.",
          "Pull request {number}. They get the code. I get the coder. Rematch tonight, my lord.",
        },
        region_arrived = {
          "You came home. Every age.",
          "Our place now. I put flowers by the grace.",
          "You're home. Boots off, laptop shut. Find me under the furs. I'm not dressed for company.",
          "You're home. I'm by the lake in nothing but my Dark Moon wr... Ahem. wraps. Just wraps. Come see.",
          "You're home. Helm's off, wraps are off. Your turn. I'm counting to three.",
        },
        morning = {
          "Morning, my lord. If you're off to train, take me with you. In a minute.",
          "Morning, love. Five more minutes under the furs. Torrent can wait.",
          "Stay in the hut, love. {repo} can wait. Torrent can wait. I won't.",
          "Morning, love. Back under the furs. {repo} can wait. I can't, and I won't.",
          "Morning, love. Last night you really mount... Ahem. mounted Torrent well. Riding lessons. Shut up.",
          "Good {daypart}, love. I won the race to the kettle. You were asleep. Still counts.",
        },
        conflicts_cleared = {
          "Merge settled. Good. Now pick a side of the bed and defend it.",
          "No conflicts left. Keep it that way in the hut. Except sparring.",
        },
        woke = {
          "You're awake. Good. My arm went numb an hour ago. Didn't want to move you.",
          "Awake? I had plans for you. Sparring plans. Mostly.",
          "My side of the bedroll went cold. Fix it.",
          "Awake? Good. I wasn't done kissing you. I'm never done, my lord.",
          "Awake? Good. Round two, my lord. Last night was round one.",
        },
        devoted = {
          "I want to be with you. Every age.",
          "I'm keeping you, Cris. Every age.",
        },
        shipped_fix = {
          "You took down {deed}, love. My champion.",
          "No more {deed}. You always know where to hit, love.",
        },
        shipped_feature = {
          "You built {deed}, love. Strong, like us.",
          "You made {deed}. Show me tonight. Slowly, like a drill.",
        },
        shipped_release = {
          "A release, love, with {deed}! Dancing by the lake tonight.",
          "You released {deed}. Tonight I'm opening... Ahem. The good flask.",
        },
        shipped_polish = {
          "You polished {deed}, love. Everything you touch gets stronger.",
          "You cleaned up {deed}. So thorough, love. Up close, too.",
        },
        revived = {
          "Open your eyes, love. Back at grace. Not today. Not any age.",
          "You died, love. Back at grace. I'll kiss you awake.",
        },
        feat_unlocked = {
          "{feat}, love. Hanging it in the hut. Right above the furs, where I can see it.",
          "{feat}, my lord. Victory lap tonight. On Torrent. Then not on Torrent.",
          "{feat}, love. Champions get carried to the hut. Over my shoulder. Dryleaf strength.",
        },
        expedition_done = {
          "Rank {rank}, love. All that focus. Tonight it's all mine.",
          "You're back, my lord. Rank {rank}. The furs are warm. I'm warmer.",
          "Rank {rank}. You were so quiet, my lord. I'm not planning on quiet tonight.",
        },
        review_arrived = {
          "{count} new comments, love. Answer them fast. You've got a rematch in the hut.",
          "{count} reviews want your attention. They get your code. I get the rest of you.",
        },
        conflicts_found = {
          "Conflicts in {count} files, love. We fight them, then we make up. You know how I make up.",
          "{count} files fighting. We fight too, my lord. Then we make up. All night.",
        },
        song_noticed = {
          "{song}. Our song, love. Laptop shut. Dance with me by the lake.",
          "{song}. Played in my head the whole time last ni... Ahem. last riding lesson. Torrent liked it.",
          "{song}. Our song from the lake. You remember what happened after. So does Torrent.",
        },
      },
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
