--!strict
--[[
	O cálculo de postura de cada criatura, pelo nome do modelo. Todos têm as mesmas funções: new, step,
	flinch, solve, getEye e getCapsules.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CrawlerPose = require(ReplicatedStorage.Modules.CrawlerPose)
local ObserverPose = require(ReplicatedStorage.Modules.ObserverPose)

export type Body = ObserverPose.Body
export type Frames = ObserverPose.Frames
export type Rig = {
	new: () -> Body,
	step: (body: Body, input: ObserverPose.Input, dt: number) -> (),
	flinch: (body: Body) -> (),
	solve: (body: Body, withFingers: boolean?) -> Frames,
	getEye: (frames: Frames) -> CFrame,
	getCapsules: (frames: Frames) -> { ObserverPose.Capsule },
}

local CreatureRigs: { [string]: Rig } = {
	Observer = (ObserverPose :: any) :: Rig,
	Crawler = (CrawlerPose :: any) :: Rig,
}

return CreatureRigs
