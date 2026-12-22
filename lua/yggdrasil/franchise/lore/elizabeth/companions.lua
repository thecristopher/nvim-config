-- The cast's expression sheets and wardrobe choices live beside its lore.
return {
  { id = "scarlet_witch", name = "Scarlet Witch", portrait = "elizabeth_scarlet_witch.jpg" },
  { id = "magik", name = "Magik" },
  { id = "shadowheart", name = "Shadowheart" },
  {
    id = "aelith",
    name = "Aelith",
    outfit_state = "yggdrasil_aelith_outfit.json",
    outfits = {
      armor = {
        folder = "aelith/armor",
        requirement = "90 lifetime affinity",
        unlocked = function()
          return require("yggdrasil.approval").aelith_armor()
        end,
      },
    },
  },
}
