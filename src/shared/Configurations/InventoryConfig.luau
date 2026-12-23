--!strict
-- Espaços do inventário durante a missão, na ordem em que aparecem (seção 9.3).
local Slots: { string } = { "Weapon", "Defensive", "Consumable", "Consumable", "MissionItem" }

return table.freeze({ Slots = Slots })
