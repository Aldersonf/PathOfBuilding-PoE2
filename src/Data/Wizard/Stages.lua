-- Build Wizard stage table. EVERY numeric value here is patch-sensitive.
-- The data-curator agent must verify each row against current patch notes before use.
-- Values below are PLACEHOLDERS showing the format, not verified numbers.
return {
  meta = { patch = "0.5.x", verified = false, source = "TODO: official patch notes + poe2wiki Resistance page" },
  resCap = 75,
  maxRespecPoints = 4,
  resBuffer = 10,          -- extra over-cap on the final stage only (PLACEHOLDER: needs decision/source)
  -- Defence floors are a USER DECISION (issue "Decide defence floors"). nil = not decided: the validator reports
  -- "floor not set" as a WARN and no floor is enforced. Never fill these in without the user's sign-off.
  hardcoreFloors = nil,
  stages = {
    { id="act1",    title="01 Act 1",      charLevel=12, passivePoints=12, ascendancyPoints=0, maxGemTier=3,  supportSlots=2, itemLevel=12, resPenalty=0,   resBonus=0,  spirit=0,  configPreset="campaign", defenceFloor=nil },
    { id="act2",    title="02 Act 2",      charLevel=22, passivePoints=23, ascendancyPoints=0, maxGemTier=6,  supportSlots=3, itemLevel=25, resPenalty=-10, resBonus=0,  spirit=30, configPreset="campaign", defenceFloor=nil },
    -- act3, act4, interludes, early_maps, mid_maps, endgame: fill from verified sources
    { id="endgame", title="08 Endgame",    charLevel=90, passivePoints=0,  ascendancyPoints=8, maxGemTier=20, supportSlots=5, itemLevel=82, resPenalty=-60, resBonus=20, spirit=0,  configPreset="pinnacle", defenceFloor=nil, jewelsFrom=true },
  },
}
