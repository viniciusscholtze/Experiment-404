--!strict
--[[
	Contrato dos acontecimentos. Cada um é um módulo desta pasta com o nome que tem em EventConfig;
	quem decide quando começam e acabam é o EventService.

	  prepare - escolhe onde e o que afetar; nil se não houver como. Ainda não muda nada.
	  warn    - o aviso que o jogador percebe.
	  start   - o efeito.
	  tick    - opcional, a cada 0,5 s enquanto ativo.
	  stop    - desfaz tudo. Pode vir logo depois do aviso, sem start.
]]
local ServerScriptService = game:GetService("ServerScriptService")

local MapIndex = require(ServerScriptService.Services.MapIndex)
local Tags = require(game:GetService("ReplicatedStorage").Shared.Tags)

export type Plan = {
	-- Nome da sala, para o aviso na tela.
	Place: string,
	Modules: { MapIndex.Entry },
	[string]: any,
}

-- O que o EventService oferece para escolher o lugar.
export type Place = {
	-- Um módulo perto de um jogador, para o acontecimento importar a alguém.
	Center: MapIndex.Entry,
	-- O nome dele para os avisos.
	Label: string,
	-- Os módulos em volta dele, sem entrada, extração nem gerador.
	Region: { MapIndex.Entry },
	-- Onde está cada jogador.
	People: { Vector3 },
	-- Portas que podem ficar trancadas juntas, sem prender ninguém.
	LockableDoors: { Instance },
	-- Das dadas, as que ainda podem ficar trancadas agora: alguém pode ter entrado em uma sala.
	filterDoors: ({ Instance }) -> { Instance },
	random: Random,
}

export type Event = {
	prepare: (place: Place) -> Plan?,
	warn: (plan: Plan) -> (),
	start: (plan: Plan) -> (),
	tick: ((plan: Plan) -> ())?,
	stop: (plan: Plan) -> (),
}

local EventTypes = {}

function EventTypes.getModels(entries: { MapIndex.Entry }): { Model }
	local models = {}
	for _, entry in entries do
		table.insert(models, entry.Model)
	end
	return models
end

-- Faz as luzes dos módulos avisarem: "Failing" falha, "Alarm" pulsa em vermelho; nil volta ao normal.
function EventTypes.setAlert(entries: { MapIndex.Entry }, alert: string?)
	for _, entry in entries do
		for _, descendant in entry.Model:GetDescendants() do
			if descendant:HasTag(Tags.LightFixture) then
				descendant:SetAttribute("Alert", alert)
			end
		end
	end
end

return EventTypes
