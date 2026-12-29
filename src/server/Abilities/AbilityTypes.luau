--!strict
-- O que cada habilidade oferece ao AbilityService.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClassConfig = require(ReplicatedStorage.Configurations.ClassConfig)

export type Outcome = {
	-- Chave de Texts.Notifications, se não havia o que fazer. A habilidade não é gasta.
	Refusal: string?,
	-- Quantos colegas foram ajudados.
	Helped: number?,
}

export type Use = (player: Player, ability: ClassConfig.Ability, level: number) -> Outcome

return nil
