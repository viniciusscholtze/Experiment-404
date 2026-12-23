--!strict
--[[
	Equipamentos defensivos. As baterias vão de 0 à carga do item em ItemConfig, em pontos por
	segundo; descarregada, uma bateria só volta a funcionar a partir de MinToStart.
]]
export type Battery = {
	read DrainPerSecond: number,
	read RechargePerSecond: number,
	read MinToStart: number,
}

local Flashlight: Battery = { DrainPerSecond = 0.4, RechargePerSecond = 0.8, MinToStart = 8 }
local MotionDetector: Battery = { DrainPerSecond = 1.6, RechargePerSecond = 1, MinToStart = 15 }

return table.freeze({
	Batteries = table.freeze({ Flashlight = Flashlight, MotionDetector = MotionDetector }) :: { [string]: Battery },

	Detector = table.freeze({
		Range = 60,
		PingSeconds = 0.8,
		-- Só aparece quem se mexe mais rápido que isto, em studs por segundo.
		MinSpeed = 1.5,
	}),
	Shield = table.freeze({
		-- Só bloqueia golpes vindos de dentro deste ângulo à frente do jogador.
		BlockAngle = 130,
		-- Quem bate no escudo fica atordoado por este tempo.
		StunSeconds = 1.6,
	}),
	NoiseMaker = table.freeze({
		ThrowDistance = 24,
		Seconds = 10,
		RepeatSeconds = 1,
	}),
})
