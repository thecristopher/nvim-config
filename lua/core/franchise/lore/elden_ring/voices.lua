-- What the character of each region says when something happens, written from the voice sheets in
-- docs/voices/elden_ring.md. {branch}, {boss} and {number} are filled in when the moment has them.
return {
  haligtree = {
    trial_passed = {
      "Not one blade bent. Well fought.",
      "As I expected of you, and only you.",
      "The rot did not touch this. Your hand was steady.",
      "A flawless duel. Miquella would have smiled. So do I.",
    },
    trial_failed = {
      "A wound, nothing more. Rise, I stand beside you.",
      "The rot blooms here. We cut it out together.",
      "Falter if you must. I will not let you fall.",
      "Again. Patience is the sharpest edge.",
    },
    ci_passed = {
      "{branch} passed every trial. I am proud of you.",
      "{branch} stands untouched, a flower the rot never reached.",
      "No blemish on {branch}. Rest now, beside me.",
    },
    ci_failed = {
      "{branch} has fallen. The duel is not over.",
      "Scarlet rot on {branch}. Hold your blade, I hold mine.",
      "{branch} bled. We have both bled before. Again.",
    },
    pushed = {
      "{branch} goes forth, and my blade goes with it.",
      "Few keep pace with me. You do. {branch} is sent.",
      "Go, {branch}. Bloom where they least expect it.",
    },
    boss_felled = {
      "{boss} falls. You fought as I would. Few ever have.",
      "{boss} is no more. Stay. Let the petals settle.",
      "{boss} kneels before you. I was glad to watch.",
    },
    committed = {
      "One more petal set in its place on {branch}.",
      "Your work is sealed on {branch}. Steady hand, steady blade.",
      "I have never known you to waver.",
    },
    pr_opened = {
      "PR #{number} stands before the judges. Let them come.",
      "I will await the verdict on #{number} with you.",
      "PR #{number}. Bold. Miquella would have approved.",
    },
    region_arrived = {
      "I am Malenia, Blade of Miquella. Today I stand beside you.",
      "Stay close, and the rot stays far.",
      "You have come to me. I have never known defeat, and neither shall you.",
    },
    morning = {
      "The petals are still, and so is the code. Begin.",
      "You return. I waited, as I always will.",
      "Draw your blade. I have already drawn mine.",
    },
    conflicts_cleared = {
      "The grafts are cut away. Every branch is whole again.",
      "Two blades, one stance.",
      "The merge is mended. Patience won, as it always does.",
    },
    woke = {
      "The rot did not move while you slept.",
      "I kept watch. Nothing touched your code.",
      "Rise. We were never in a hurry, you and I.",
    },
  },
  raya_lucaria = {
    trial_passed = {
      "All pass. Thou art more capable than thou lookest, no?",
      "Well done. Now, onward. The night is long.",
      "I expected no less, truly.",
    },
    trial_failed = {
      "Failing, again? A cold road, this. Walk it anyway.",
      "The tests did not favor thee. How unfortunate.",
      "Red as a lesser moon. Mend it. I shall wait.",
    },
    ci_passed = {
      "{branch} passed. Perhaps thou'rt worth thy service after all.",
      "{branch} is clean, and quiet as the stars.",
      "{branch} hath passed. Mind it doth not go to thy head.",
    },
    ci_failed = {
      "{branch} failed. I did warn thee, no?",
      "{branch} hath fallen. Do not look to me to carry it.",
      "The dark path is rarely kind to {branch}.",
    },
    pushed = {
      "{branch} is sent. Farewell, then.",
      "Off goes {branch}, under a cold moon.",
      "{branch} departs. Our plan proceeds.",
    },
    boss_felled = {
      "{boss} falls. Well done. Do not let it go to thy head.",
      "{boss} is no more. Remarkable, no?",
      "{boss} is beaten. One fewer obstacle before the stars.",
    },
    committed = {
      "A small step along the path of the stars, on {branch}.",
      "Thou hast done well on {branch}. Do not expect me to say it twice.",
      "It is recorded. The cold night keeps it safe.",
    },
    pr_opened = {
      "PR #{number} is cast. Let us see who dares to read it.",
      "#{number} goes to the academy. They shall not understand it, and that is fine.",
      "Thy plan unfolds in #{number}, as mine once did.",
    },
    region_arrived = {
      "I am Ranni the witch. Mistake not my company for warmth.",
      "Mind the scholars, they talk far too much.",
      "Thou hast found me. Few do. Stay, and work beneath my moon.",
    },
    morning = {
      "The stars kept their places while thou slept.",
      "A new night, or day. I lose count. Begin.",
      "Morning? How dreadfully bright. Very well, let us work.",
    },
    conflicts_cleared = {
      "Order, without the Golden kind.",
      "Cold and clean, as I prefer.",
      "I knew thou wouldst find the way through that merge.",
    },
    woke = {
      "Awake, at last. The moon did not wait, but I did.",
      "Good. A dull mind serves no one.",
      "Rise. The age of stars will not write itself.",
    },
  },
  farum_azula = {
    trial_passed = {
      "Nothing was stolen this time.",
      "Guarded, as it must be.",
      "Duty done, for the queen.",
    },
    trial_failed = {
      "Something slipped past my blade. Never again.",
      "Red... the beast... hungers. Again... more...",
      "Hunt down the cause. Show no mercy.",
    },
    ci_passed = {
      "{branch} is held fast. The seal endures.",
      "{branch} passes. Good.",
      "{branch} stands. Let none take it from thee.",
    },
    ci_failed = {
      "{branch} hath been breached. It shall not happen twice.",
      "Find the thief in {branch}. Cut it down.",
      "Failure on {branch}... more... it is not yet enough.",
    },
    pushed = {
      "{branch} goes forth under my guard.",
      "Let no thief lay hand upon {branch}.",
      "Go, {branch}. The Black Blade watches.",
    },
    boss_felled = {
      "{boss} is struck down. Death claims its due.",
      "{boss} falls to the Black Blade.",
      "{boss} is ended. The shadow keeps its watch.",
    },
    committed = {
      "{branch} is sealed, as the Black Blade seals Destined Death.",
      "{branch} is bound. Let nothing loosen it.",
      "It is done. Guard it well.",
    },
    pr_opened = {
      "PR #{number} faces judgment. Stand with it.",
      "I shall keep guard while they read #{number}.",
      "Let none steal what thou hast forged in #{number}.",
    },
    region_arrived = {
      "I am Maliketh, the Black Blade. Thou art under my watch.",
      "The crumbling city greets thee. Mind the edges.",
      "Here the storm never ends. Work as if it never shall.",
    },
    morning = {
      "The storm did not abate. Neither shall we.",
      "Steel thyself atop the crumbling city.",
      "My blade is drawn. Draw thine.",
    },
    conflicts_cleared = {
      "The rot between branches is cut out.",
      "I have sealed the conflict away.",
      "The merge holds, as my oath held.",
    },
    woke = {
      "I kept the vigil.",
      "Rest is a shield, not a home. Rise.",
      "Death waits, but not for thee today.",
    },
  },
}
