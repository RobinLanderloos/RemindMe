-- Starter rules, plain data. Added to a fresh saved-variables table so the
-- addon does something useful before the rule editor exists.
local addonName, ns = ...

local Presets = {}
ns.Presets = Presets

-- Capital cities (vanilla). Not every class trains in every city; refine later.
Presets.CAPITALS = {
  "Orgrimmar", "Thunder Bluff", "Undercity",
  "Stormwind City", "Ironforge", "Darnassus",
}

function Presets.Defaults()
  return {
    {
      id = "train-class", enabled = true,
      text = "New class spells to train.",
      trigger = { type = "ZONE_ENTER", zones = Presets.CAPITALS },
      conditions = { { type = "CLASS_TRAINING_DUE" } },
      action = { type = "POPUP" },
      ["repeat"] = { mode = "cooldown", seconds = 1800 },
    },
    {
      id = "train-profession", enabled = true,
      text = "A profession is close to its cap: visit the trainer.",
      trigger = { type = "ZONE_ENTER", zones = Presets.CAPITALS },
      conditions = { { type = "PROFESSION_NEAR_CAP", within = 5 } },
      action = { type = "POPUP" },
      ["repeat"] = { mode = "cooldown", seconds = 1800 },
    },
  }
end
