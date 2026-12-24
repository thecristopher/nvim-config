-- The bosses of the week's ladders who speak in their own voice (yggdrasil/ladder), by name: the
-- Fish Audio voice each is cast with, chosen by archetype, and their takes as the boss enters the
-- day, strikes you, kills you and falls. Written from docs/voices/elizabeth.md, never in the voice
-- of the actors who played them.
return {
  ["Limbo Imp"] = {
    voice = "7c071b6011834577bd104f3ee8127011",
    takes = {
      boss_entered = {
        "[gleeful] Found a loose thread! Shall I pull?",
        "[giggling] I live under the Enter key.",
      },
      boss_struck = { "[delighted] Red! My favorite color!", "[smug] You missed a spot." },
      boss_won = { "[laughing] Tiny teeth. Big hole.", "[gleeful] I get the shiny key!" },
      boss_fell = { "[alarmed] Wait! I can fit through that crack!", "[weak] Who fixed the hole?" },
    },
  },
  ["Stepping Disc Warden"] = {
    voice = "d056e4cabd094165b66a1acd65e00cc0",
    takes = {
      boss_entered = { "[cold] Name your destination.", "[stern] This crossing is closed." },
      boss_struck = { "[flat] Passage denied.", "[cold] Back to the beginning." },
      boss_won = { "[low] Another traveler lost between doors.", "[dry] You should have waited." },
      boss_fell = { "[shaken] The disc obeys you?", "[quiet] Passage granted." },
    },
  },
  ["S'ym"] = {
    voice = "9d8242659ff44daba086020bba1bc2a6",
    takes = {
      boss_entered = {
        "[snarling] Little key. Big fists.",
        "[mocking] Rasputin sent you? Just you?",
      },
      boss_struck = { "[laughing] That was the small fist.", "[growling] Doors break. So do you." },
      boss_won = { "[proud] Tell the witch I kept the pieces.", "[smug] My throne now." },
      boss_fell = { "[pained] You bent my claw!", "[low] Keep your rotten key." },
    },
  },
  ["N'astirh"] = {
    voice = "865ff17fa35b4fd5ba1933d65b6cd8ab",
    takes = {
      boss_entered = {
        "[silky] One little bargain before you cross.",
        "[low] Every shortcut has a price.",
      },
      boss_struck = { "[amused] Interest accrues.", "[cold] You missed the smaller print." },
      boss_won = {
        "[smug] Your signature is quite legible.",
        "[pleased] A soul in payment. How traditional.",
      },
      boss_fell = { "[hissed] A loophole?", "[stunned] Who taught you to read the binding?" },
    },
  },
  Belasco = {
    voice = "b9b8bdf3077141148f62c7d001c5017f",
    takes = {
      boss_entered = {
        "[low] I built the door she taught you to open.",
        "[cold] Bring me the second key.",
      },
      boss_struck = {
        "[stern] Every cut leaves a little of you here.",
        "[dry] Did she promise you a way home?",
      },
      boss_won = { "[quiet] The lock turns. The years begin.", "[cold] Even time serves me here." },
      boss_fell = {
        "[shaken] She gave you a choice?",
        "[fading] That door was never meant to open from within.",
      },
    },
  },
  -- a hag playing a sweet grandmother, British, pet names that turn into curses
  ["Auntie Ethel"] = {
    voice = "7c071b6011834577bd104f3ee8127011",
    takes = {
      boss_entered = {
        "[sweet, cooing] Oh, look who's come to visit Auntie, love. Mind the pot, it bites.",
        "[sing-song] Monday, petal! Fresh tests, fresh mistakes. Auntie's got just the remedy, for a price.",
        "[soft cackle] Come in, sweetie. Sit. Nobody leaves Auntie's teahouse without a little something taken.",
      },
      boss_struck = {
        "[delighted cackle] Ooh, red! Auntie felt that one in her bones, love.",
        "[mock sympathy] Oh, petal, your little tests fell over. Shall I make you a tea? It's mostly toad.",
        "[snarling, then sweet] Bollocks to your pipeline, sweetie. Auntie warned you.",
      },
      boss_won = {
        "[sweet, then cruel] There, there, love. Death and I are old friends. You two should get acquainted.",
        "[cackling] Down you go, sweetie. Auntie always collects.",
      },
      boss_fell = {
        "[furious] Bollocks! You were supposed to fall for it, you little snot!",
        "[spitting, fading] You'll regret this, petal. Auntie always comes back. She always...",
      },
    },
  },
  -- a hobgoblin warlord and True Soul, a zealot of the Absolute who only knows how to shout
  ["Dror Ragzlin"] = {
    voice = "9d8242659ff44daba086020bba1bc2a6",
    takes = {
      boss_entered = {
        "[booming] The Absolute sends me! Dror Ragzlin! Your code bleeds today!",
        "[growling laugh] Tuesday is for crushing. Bring your little branch. I'll break it over my knee.",
        "[roaring] Glory to the Absolute! On your knees, coder!",
      },
      boss_struck = {
        "[roaring laugh] Hah! Your tests crumble like tiefling bones!",
        "[growling] Red! The Absolute sees your weakness!",
        "[bellowing] Again! Bleed again! Dror is not finished!",
      },
      boss_won = {
        "[triumphant roar] Crushed! Your skull will decorate my throne!",
        "[booming] The Absolute wins! Eternal glory, ours!",
      },
      boss_fell = {
        "[choking] Eternal... glory... ours... no...",
        "[growling, fading] The Absolute... promised... victory...",
      },
    },
  },
  -- the Commander of the Reborn Dead, proud, condescending and annoyed by every delay
  ["Balthazar"] = {
    voice = "865ff17fa35b4fd5ba1933d65b6cd8ab",
    takes = {
      boss_entered = {
        "[haughty] Balthazar, Commander of the Reborn Dead. I'm in the midst of a grand strategy, so do try to keep up.",
        "[peevish] Wednesday already, and it still isn't fixed? Delays. Always delays.",
        "[smug] My servants are rising, and so are your errors. Delightful.",
      },
      boss_struck = {
        "[condescending] A failed test. How tediously predictable.",
        "[sniffing] Even my reanimated thralls write cleaner code than this.",
        "[amused] Red again. Mother would laugh, if she weren't in a jar on the shelf.",
      },
      boss_won = {
        "[pleased, clinical] Dead. Excellent. Lie still, I'll have a use for you on my table.",
        "[smug] You'll make a passable thrall. Rise when I tell you.",
      },
      boss_fell = {
        "[outraged] Impossible! My grand strategy! The Nightsong was mine!",
        "[fading, petulant] This is... most inconvenient...",
      },
    },
  },
  -- the Chosen of Myrkul, formal and grave, every word carrying the grief for his daughter
  ["Ketheric Thorm"] = {
    voice = "b9b8bdf3077141148f62c7d001c5017f",
    takes = {
      boss_entered = {
        "[grave, measured] I am Ketheric Thorm. Death has no hold on me. Your code will not fare as well.",
        "[cold] Thursday. Kneel before the Chosen of Myrkul, and pray your tests are faithful.",
        "[weary, menacing] I'll tell you a story, coder. About a man who broke everything he touched.",
      },
      boss_struck = {
        "[contemptuous] You falter. I have razed cities for less.",
        "[booming] Your pipeline breaks, as all things break. Myrkul is patient.",
        "[cold] Another failure. Grief has taught me to expect nothing more.",
      },
      boss_won = {
        "[grim satisfaction] Death claims you. I would know. It never claims me.",
        "[booming] Fall, and rise again in Myrkul's service. Even the dead serve.",
      },
      boss_fell = {
        "[stunned, then grieving] Impossible... Isobel... forgive me.",
        "[fading] I would have razed the world entire for her...",
      },
    },
  },
  -- the Mother Superior of Shar who stole Shadowheart as a child, cold and regal, she calls her girl
  ["Viconia DeVir"] = {
    voice = "d056e4cabd094165b66a1acd65e00cc0",
    takes = {
      boss_entered = {
        "[cold, regal] So, girl, you've brought a pet. Lady Shar's darkness awaits you both.",
        "[haughty] Friday. The Mother Superior has come to collect what is hers. Both of you.",
        "[low, menacing] Only your actions can determine your reward, coder. Or your punishment.",
      },
      boss_struck = {
        "[cruel amusement] Loss is a gift. Accept it, and fail again.",
        "[mocking] Did your little cleric teach you that? She was always a disappointment.",
        "[cold] Feel that? That is Shar's embrace. Get used to it.",
      },
      boss_won = {
        "[triumphant, chanting] For Shar! The dark takes you, and the girl comes home to me.",
        "[icy] Loss is a gift, coder. I give it freely.",
      },
      boss_fell = {
        "[disbelieving] No... the girl... she chose the light... over me...",
        "[fading, bitter] Lady Shar... why do you abandon me now...",
      },
    },
  },
  -- Aelith's week, from the Stormhill gate to the first Elden Lord
  -- Margit, the Fell Omen who guards Stormveil's gate, sneering and archaic, thee and thou
  ["Margit"] = {
    voice = "b9b8bdf3077141148f62c7d001c5017f",
    takes = {
      boss_entered = {
        "[booming, contemptuous] Foul coder, in search of a green build. Monday shall send thee back to the grace.",
        "[mocking] A brawler and her Tarnished. The Fingers send poorer help every year.",
        "[cold] Put thy branch to rest, Tarnished. Stormveil's gate is closed to thee.",
      },
      boss_struck = {
        "[cold laugh] Thy tests crumble. As I foresaw.",
        "[booming] Feeble. Thy pipeline and thy fists alike.",
        "[mocking] Red again. Stay down, Tarnished.",
      },
      boss_won = {
        "[contemptuous] Thou art unworthy. Back to the grace with thee.",
        "[grave] Know thy place, Tarnished. Beneath my staff.",
      },
      boss_fell = {
        "[stunned, fading] Thou art... no ordinary Tarnished...",
        "[grim] Go, then. But the Omen shall meet thee again.",
      },
    },
  },
  -- Godrick the Grafted, lord of Stormveil, pompous and loud, grafting what he takes to himself
  ["Godrick the Grafted"] = {
    voice = "9d8242659ff44daba086020bba1bc2a6",
    takes = {
      boss_entered = {
        "[pompous, shouting] Kneel! I am the lord of all that is golden, and thy branch is mine!",
        "[booming] Tuesday! Bring me thy tests, Tarnished. I'll graft the best ones on.",
        "[sneering] A brawler? How quaint. My arms outnumber thy fists.",
      },
      boss_struck = {
        "[gloating] Ha! Another failure for my collection!",
        "[shouting] Kneel, I said! Thy CI already has.",
        "[sneering] Weak. I'll keep that test as a trophy.",
      },
      boss_won = {
        "[triumphant] Kneel before Godrick the Grafted! Thou art mine now.",
        "[gloating] I shall graft thy commits to my body. A fine addition.",
      },
      boss_fell = {
        "[panicked] No! I am of the golden lineage! This cannot be!",
        "[wailing, fading] Mother... I fought like a lord... didn't I...",
      },
    },
  },
  -- Rennala, Queen of the Full Moon, dreamy and regal in her grand library, Ranni's mother
  ["Rennala"] = {
    voice = "d056e4cabd094165b66a1acd65e00cc0",
    takes = {
      boss_entered = {
        "[distant, regal] Wednesday. The full moon rises over the academy. Be reborn, little Tarnished, or be gone.",
        "[cold, dreamy] Ahh, a student without an amber egg. How tiresome.",
        "[queenly] Thou wouldst pass through my grand library? Earn it.",
      },
      boss_struck = {
        "[cold] Thy work unravels. Learn, or begone.",
        "[dreamy, cruel] Failure. Be reborn, and fail anew.",
        "[icy] The moon sees thy red, Tarnished.",
      },
      boss_won = {
        "[serene, cold] Rest now. My children shall sing thee to sleep.",
        "[regal] Be reborn, little one. In the egg, all is forgiven.",
      },
      boss_fell = {
        "[softly, fading] Ahh... the full moon wanes... my daughter's stars shine brighter...",
        "[quiet] Take the rune, then. Mine is but a memory now.",
      },
    },
  },
  -- Starscourge Radahn, the general who holds the stars still, half lost to the rot: he bellows like a
  -- festival, and only his old horse Leonard gets a gentle word
  ["Radahn"] = {
    voice = "9d8242659ff44daba086020bba1bc2a6",
    takes = {
      boss_entered = {
        "[roaring] Thursday! Sound the horns! The festival has found its fool!",
        "[booming] I hold the very stars in place. Thinkest thou I cannot hold one branch?",
        "[gruff, then warm] Steady, Leonard. It is only a Tarnished and a brawler.",
      },
      boss_struck = {
        "[booming laugh] A star falls! Right upon thy pipeline!",
        "[roaring] Red as my mane! Again!",
        "[growling] Leonard stepped over that one. Thou didst not.",
      },
      boss_won = {
        "[triumphant roar] Down! Lie among the swords. There is ever room for one more!",
        "[heavy] The stars stay where I put them. So shalt thou.",
      },
      boss_fell = {
        "[fading, relieved] At last... a warrior's end... let the stars run...",
        "[soft, fading] Leonard... rest now, old friend... we rode well...",
      },
    },
  },
  -- Godfrey, First Elden Lord, a king who speaks with measured honor while Serosh holds his fury back,
  -- and the warrior Hoarah Loux when it gets loose
  ["Godfrey"] = {
    voice = "b9b8bdf3077141148f62c7d001c5017f",
    takes = {
      boss_entered = {
        "[deep, regal] Friday. I am Godfrey, first of the Elden Lords. Show me thy strength, not thy excuses.",
        "[measured] The week ends at my throne, Tarnished. Many reached it. None sat.",
        "[low, amused] A brawler, at last. Tell her I respect the fists.",
      },
      boss_struck = {
        "[deep] The ground shook, and thy build with it.",
        "[calm] A lord would have run the tests.",
        "[roaring] Enough courtesy! Now thou facest Hoarah Loux, warrior!",
      },
      boss_won = {
        "[solemn] Well fought. Not well enough. The throne waits for another.",
        "[proud] Strength made me lord. Come back with more of it.",
      },
      boss_fell = {
        "[proud, fading] Ha... a fine blow, Tarnished... wear the crown well...",
        "[weary, warm] Serosh... it is done... the seat is theirs...",
      },
    },
  },
}
