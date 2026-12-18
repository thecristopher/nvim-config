-- The answers Cris may give when a character with an arc plays one of her scenes, by region, by the
-- stage of her arc and by scene (yggdrasil/approval). Each answer moves her approval by its delta
-- and she replies with a written line. Answered once a week, closing the menu answers nothing.
return {
  -- Shadowheart: pragmatism and kindness win her over, prying into her faith costs you
  moonrise_towers = {
    guarded = {
      last_call = {
        {
          answer = "I'll ship one more green build tonight. Watch me.",
          delta = 6,
          reply = "Words are cheap, Cris. Green builds aren't. Go on, then. I'll be watching. The build, not you.",
        },
        {
          answer = "Stay. Not for Shar, not for the artefact. For me.",
          delta = 4,
          reply = "Bold. Presumptuous, even. I didn't say no, did I? Don't make me regret that.",
        },
        {
          answer = "What does Shar actually give you?",
          delta = -3,
          reply = "My faith is not yours to pick at. Ask again and you'll learn how sharp a cleric can be.",
        },
      },
    },
    thawing = {
      last_call = {
        {
          answer = "One more green build and we spend the weekend by the waterfall.",
          delta = 6,
          reply = "The waterfall. You remembered. Make it green and I'll bring the wi... Ahem. The wisdom. Of Selune. Probably.",
        },
        {
          answer = "Then let me. Stay with me tonight, not with her.",
          delta = 5,
          reply = "Tonight. With you. That sounded far less dangerous in my head. Yes. Stay close, then.",
        },
        {
          answer = "If she means that much to you, go to her.",
          delta = -4,
          reply = "Is that what you want? Fine. I'll keep my hand aching and my prayers quiet.",
        },
      },
      doubting = {
        {
          answer = "Good. Keep thinking of me.",
          delta = 3,
          reply = "Arrogant. And yet my hand stopped hurting the moment you said it. Infuriating.",
        },
        {
          answer = "Tell me about Rennald, the night orchid, the lullaby.",
          delta = 2,
          reply = "Bits and pieces. A boy who laughed at me, a flower that only opens at night. Ask me again some night. Not now.",
        },
        {
          answer = "Shar is going to punish you for that.",
          delta = -2,
          reply = "I know what Shar does, Cris. I don't need a reminder. I need a reason.",
        },
      },
    },
  },
  -- Triss: a fight shared wins her over, telling her to obey the Fingers costs you
  limgrave = {
    guarded = {
      last_call = {
        {
          answer = "Then let's fell a boss before sundown. Together.",
          delta = 6,
          reply = "Now you're talking. You lead, I punch. Don't fall behind, Tarnished.",
        },
        {
          answer = "Keep the blade. Stay at the grace with me.",
          delta = 3,
          reply = "Bold. Liar ahead? Maybe not. Ask me again after you hit something.",
        },
        {
          answer = "The Fingers know best. Take it to them.",
          delta = -3,
          reply = "Didn't expect that. Fine. I'll walk it to the Roundtable alone.",
        },
      },
    },
    thawing = {
      last_call = {
        {
          answer = "Give me tonight. One more boss, then the lake.",
          delta = 6,
          reply = "Deal. Boss first, then Agheel. Winner picks the be... Ahem. The bedroll side. The dry one.",
        },
        {
          answer = "The brand doesn't own you. I'm right here.",
          delta = 5,
          reply = "Right here. Yeah. It burns less when you say that. Don't stop saying it.",
        },
        {
          answer = "Maybe you belong to the Fingers after all.",
          delta = -4,
          reply = "Maybe. Thought you'd fight harder for me than that, Cris.",
        },
      },
      doubting = {
        {
          answer = "Then I'll keep making you laugh.",
          delta = 3,
          reply = "Try it. Praise the fist, and the fool who makes me laugh.",
        },
        {
          answer = "Tell me about Dane and the footwork in the rain.",
          delta = 2,
          reply = "Rain, mud and Dane yelling again. I fell a hundred times. Never fell for anyone, though. Ahem. Fell over. A hundred times.",
        },
        {
          answer = "Careful, the Finger Reader is watching.",
          delta = -2,
          reply = "Let her watch. I'm not hiding what I like. I'm just not saying it yet.",
        },
      },
    },
  },
}
