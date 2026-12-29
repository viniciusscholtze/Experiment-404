--!strict
--[[
	Onde as mãos seguram cada item em primeira pessoa, na escala do modelo e a partir do centro dele.
	No quadro de uma mão, a barra segurada segue o Y, os dedos dobram pela frente (-Z) e o pulso fica
	atrás. Todo item de ItemConfig precisa de uma entrada.
]]
export type Grip = { read Right: CFrame, read Left: CFrame? }

local function at(x: number, y: number, z: number, pitch: number?, roll: number?): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(roll or 0)) * CFrame.Angles(math.rad(pitch or 0), 0, 0)
end

local Grips: { [string]: Grip } = {
	ContainmentPistol = { Right = at(0, -0.36, 0.3, 14) },
	ExperimentalRifle = { Right = at(0, -0.5, 0.52, 16), Left = at(0, -0.42, -0.26, -8) },
	-- Deitada, com o polegar para o lado da lente e o pulso por baixo, à direita.
	Flashlight = { Right = at(0, 0, 0.35, -90, -120) },
	MotionDetector = { Right = at(0.3, -0.2, 0.02) },
	PortableShield = { Right = at(0, 0, 0.42, 0, 90) },
	MedicalKit = { Right = at(0.62, -0.15, 0.14), Left = at(-0.62, -0.15, 0.14) },
	RevivalKit = { Right = at(0.62, -0.05, 0.34), Left = at(-0.62, -0.05, 0.34) },
	Decontaminant = { Right = at(0.08, -0.05, 0.08) },
	PistolCell = { Right = at(0.1, -0.12, 0) },
	RifleCell = { Right = at(0.06, -0.1, 0.05) },
	NoiseMaker = { Right = at(0.2, -0.05, 0.12) },
	BioSample = { Right = at(0.06, -0.1, 0.05) },
}

return Grips
