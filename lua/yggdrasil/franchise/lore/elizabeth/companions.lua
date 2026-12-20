-- The cast's expression sheets and wardrobe choices live beside its lore.
return {
  { id = "magik", name = "Magik" },
  { id = "shadowheart", name = "Shadowheart" },
  {
    id = "triss",
    name = "Triss",
    outfit_state = "yggdrasil_triss_outfit.json",
    outfits = {
      armor = {
        folder = "triss/armor",
        requirement = "90 lifetime affinity",
        unlocked = function()
          return require("yggdrasil.approval").triss_armor()
        end,
      },
    },
  },
}
