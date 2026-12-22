-- The answers Cris may give when a character with an arc plays one of her scenes, by region, by the
-- stage of her arc and by scene (yggdrasil/approval). Each answer moves her approval by its delta
-- and she says her reply out loud. Answered once a week, closing the question leaves it open.
return {
  westview = {
    thawing = {
      doubting = {
        {
          answer = "We can fix one seam at a time.",
          delta = 5,
          reply = "One seam. I can begin there.",
        },
        {
          answer = "You don't need to hold every thread.",
          delta = 3,
          reply = "Stay beside me while I try letting go.",
        },
      },
    },
    turned = {
      turned = {
        {
          answer = "Leave the window open. I'll make coffee.",
          delta = 5,
          reply = "An ordinary morning. I think I'd like that.",
        },
        {
          answer = "Let's read the next change together.",
          delta = 3,
          reply = "Your pace, Cris. I'm here.",
        },
      },
    },
  },
  limbo = {
    guarded = {
      last_call = {
        {
          answer = "Let me patch the breach.",
          delta = 6,
          reply = "Show me the seam. I'll hold it still.",
        },
        {
          answer = "Close it. I'll find my way home.",
          delta = -2,
          reply = "Take the east road. Fewer teeth.",
        },
      },
    },
    thawing = {
      doubting = {
        {
          answer = "Only if you keep your key too.",
          delta = 5,
          reply = "Two keys. Neither of us locked in. Clever.",
        },
        {
          answer = "Let me hold both.",
          delta = -4,
          reply = "Someone tried that once. He lost a hand.",
        },
        {
          answer = "What does mine open?",
          delta = 2,
          reply = "The way back. That's the difficult direction.",
        },
      },
      last_call = {
        {
          answer = "We'll close the breach together.",
          delta = 6,
          reply = "Then take my left. Mind the sparks.",
        },
        {
          answer = "You decide who comes through.",
          delta = 3,
          reply = "I did. I'm still waiting for him.",
        },
      },
    },
    turned = {
      turned = {
        {
          answer = "I'll take first watch.",
          delta = 5,
          reply = "Wake me if the shadows start counting backwards.",
        },
        {
          answer = "Where do we go first?",
          delta = 3,
          reply = "Kitchen. I have been fighting on an empty stomach since Tuesday.",
        },
      },
    },
  },
  -- Shadowheart: pragmatism and kindness win her over, prying into her faith costs you
  shadowfell = {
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
  -- Aelith: a fight shared wins her over, telling her to obey the Fingers costs you
  limgrave = {
    guarded = {
      last_call = {
        {
          answer = "Then let's fell a boss before sundown. Together.",
          delta = 6,
          reply = "Race you to the fog. Last one there has to listen to the whole speech.",
        },
        {
          answer = "Keep the blade. Stay at the grace with me.",
          delta = 3,
          reply = "One flask. Then I'm going. [break] You brought the big one, didn't you?",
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
          reply = "Deal. Whoever lands the last hit gets to pick where we stop for the night. I know a spot.",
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
          reply = "Start with whoever wrote 'Behold, dog' under a tortoise. I nearly swallowed my flask.",
        },
        {
          answer = "Tell me about Dane and the footwork in the rain.",
          delta = 2,
          reply = "Dane drew a circle in the mud. I had to keep one foot inside. [break] Took me all morning to think of moving the circle.",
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
