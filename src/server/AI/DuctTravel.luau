--!strict
--[[
	Uma viagem pelos dutos, do momento em que a criatura entra pela grade até sair por outra. Diz a cada
	instante qual é a postura e onde fica a raiz; quem a move é o ExperimentAgent.

	Fases: Entering, Hidden, Rattling (a grade de saída treme, como aviso) e Emerging.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CrawlerPose = require(ReplicatedStorage.Modules.CrawlerPose)

local RATTLE_SECONDS = 1.6
local MIN_HIDDEN_SECONDS = 1.2
-- Acima do teto, onde ninguém a vê; o detector de movimento ainda a percebe.
local DUCT_HEIGHT = 14

export type Phase = "Entering" | "Hidden" | "Rattling" | "Emerging"

export type Trip = {
	Phase: Phase,
	PhaseAt: number,
	-- Sem saída definida, ela está escondida, e a escolhe quando for hora.
	Entry: CFrame,
	Exit: CFrame?,
	HiddenSeconds: number,
}

local DuctTravel = {}

local function getSeconds(trip: Trip): number
	if trip.Phase == "Hidden" then
		return trip.HiddenSeconds
	end
	return if trip.Phase == "Rattling" then RATTLE_SECONDS else CrawlerPose.PASS_SECONDS
end

-- Com uma saída, a viagem dura o que a distância pede; sem ela, hideSeconds.
function DuctTravel.enter(entry: CFrame, exit: CFrame?, speed: number, hideSeconds: number, now: number): Trip
	local seconds = if exit then (exit.Position - entry.Position).Magnitude / speed else hideSeconds
	return { Phase = "Entering", PhaseAt = now, Entry = entry, Exit = exit, HiddenSeconds = math.max(MIN_HIDDEN_SECONDS, seconds) }
end

-- Já está dentro, prestes a sair por exit.
function DuctTravel.arrive(exit: CFrame, now: number): Trip
	return { Phase = "Rattling", PhaseAt = now, Entry = exit, Exit = exit, HiddenSeconds = 0 }
end

-- Avança a viagem. chooseExit confirma ou troca a saída no fim do trajeto. Retorna false quando acaba.
function DuctTravel.step(trip: Trip, now: number, chooseExit: (CFrame?) -> CFrame): boolean
	if now - trip.PhaseAt < getSeconds(trip) then
		return true
	end
	trip.PhaseAt = now
	if trip.Phase == "Entering" then
		trip.Phase = "Hidden"
	elseif trip.Phase == "Hidden" then
		trip.Exit = chooseExit(trip.Exit)
		trip.Phase = "Rattling"
	elseif trip.Phase == "Rattling" then
		trip.Phase = "Emerging"
	else
		return false
	end
	return true
end

-- A grade por onde ela passa agora.
function DuctTravel.getMouth(trip: Trip): CFrame
	return if trip.Phase == "Entering" or trip.Phase == "Hidden" then trip.Entry else trip.Exit or trip.Entry
end

-- Onde a criatura fica, no chão, antes de entrar em um duto e ao sair dele.
function DuctTravel.getFront(duct: CFrame): CFrame
	return duct * CFrame.new(0, 0, -CrawlerPose.DUCT_FRONT)
end

-- Onde fica o chão dela agora: escondida, corre por cima do teto.
function DuctTravel.getFloor(trip: Trip, now: number): CFrame
	if trip.Phase == "Hidden" then
		local exit = trip.Exit or trip.Entry
		local through = math.clamp((now - trip.PhaseAt) / trip.HiddenSeconds, 0, 1)
		return CFrame.new(trip.Entry.Position:Lerp(exit.Position, through) + Vector3.new(0, DUCT_HEIGHT, 0))
	end
	return CrawlerPose.getDuctFloor(DuctTravel.getMouth(trip), trip.Phase, now - trip.PhaseAt)
end

function DuctTravel.isMoving(trip: Trip): boolean
	return trip.Phase == "Hidden" and trip.Exit ~= nil
end

return DuctTravel
