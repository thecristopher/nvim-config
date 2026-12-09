-- The bosses of the week's ladders who speak in their own voice (yggdrasil/ladder), by name: the
-- Fish Audio voice each is cast with, chosen by archetype, and their takes as the boss enters the
-- day, strikes you, kills you and falls. Written from docs/voices/elizabeth.md, never in the voice
-- of the actors who played them.
return {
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
}
