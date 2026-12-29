--!strict
--[[
	O corpo visível do Rastejante, só neste cliente: peças ancoradas, copiadas de
	ReplicatedStorage.Assets.Creatures e postas no lugar de uma vez a cada quadro. Também sacode e derruba
	a grade do duto por onde ele passa.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CrawlerPose = require(ReplicatedStorage.Modules.CrawlerPose)
local Tags = require(ReplicatedStorage.Shared.Tags)

-- Para onde vai uma peça que não deve ser vista.
local AWAY = CFrame.new(0, -400, 0)
-- Atrás do plano da grade, a peça está dentro da parede.
local MOUTH_DEPTH = 0.15
local GRATE_REACH = 1
local DUST_COUNT = 5
local DUST_SECONDS = 0.35

local GLOW: { [string]: Color3 } = {
	Default = Color3.fromRGB(110, 196, 146),
	Sleeping = Color3.fromRGB(40, 70, 54),
	Investigating = Color3.fromRGB(240, 186, 70),
	Suspicious = Color3.fromRGB(240, 186, 70),
	Searching = Color3.fromRGB(240, 186, 70),
	Chasing = Color3.fromRGB(236, 56, 40),
	Attacking = Color3.fromRGB(236, 56, 40),
	Stunned = Color3.fromRGB(110, 150, 220),
	Down = Color3.fromRGB(26, 28, 28),
}

type Grate = { Model: Model, Home: CFrame, Dust: ParticleEmitter? }

export type Puppet = {
	Model: Model,
	Parts: { BasePart },
	Offsets: { CFrame },
	Bones: { string },
	Frames: { CFrame },
	Glowing: { BasePart },
	Shadowed: { BasePart },
	Grate: Grate?,
	NextDust: number,
}

local CrawlerPuppet = {}

function CrawlerPuppet.new(): Puppet
	local model = ReplicatedStorage.Assets.Creatures.Crawler:Clone()
	model.Name = "CrawlerBody"
	local puppet: Puppet = {
		Model = model,
		Parts = {},
		Offsets = {},
		Bones = {},
		Frames = {},
		Glowing = {},
		Shadowed = {},
		Grate = nil,
		NextDust = 0,
	}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			table.insert(puppet.Parts, part)
			table.insert(puppet.Offsets, part.CFrame)
			table.insert(puppet.Bones, part:GetAttribute("Bone") :: string)
			if part:GetAttribute("Glow") then
				table.insert(puppet.Glowing, part)
			end
			if part.CastShadow then
				table.insert(puppet.Shadowed, part)
			end
			part.CFrame = AWAY
		end
	end
	model.Parent = workspace.CurrentCamera
	return puppet
end

function CrawlerPuppet.setShadow(puppet: Puppet, hasShadow: boolean)
	for _, part in puppet.Shadowed do
		part.CastShadow = hasShadow
	end
end

local function findGrate(duct: CFrame): Grate?
	for _, mouth in CollectionService:GetTagged(Tags.Duct) do
		if mouth:IsA("BasePart") and (mouth.Position - duct.Position).Magnitude < GRATE_REACH and mouth:IsDescendantOf(workspace) then
			local grate = mouth.Parent and mouth.Parent:FindFirstChild("Grate")
			if grate and grate:IsA("Model") then
				return { Model = grate, Home = grate:GetPivot(), Dust = mouth:FindFirstChildOfClass("ParticleEmitter") }
			end
		end
	end
	return nil
end

local function restoreGrate(puppet: Puppet)
	if puppet.Grate then
		puppet.Grate.Model:PivotTo(puppet.Grate.Home)
		puppet.Grate = nil
	end
end

-- Treme antes de ela sair e cai para a frente quando passa.
local function moveGrate(puppet: Puppet, duct: CFrame, pose: string, elapsed: number)
	local grate = puppet.Grate
	-- Os dois dutos de uma viagem têm grades diferentes.
	if grate and (grate.Home.Position - duct.Position).Magnitude > 4 then
		restoreGrate(puppet)
		grate = nil
	end
	if not grate then
		grate = findGrate(duct)
		puppet.Grate = grate
	end
	if not grate then
		return
	end
	local swing = CFrame.identity
	if pose == "Rattling" then
		local strength = 0.05 + 0.05 * math.min(1, elapsed)
		swing = CFrame.new(math.sin(elapsed * 61) * strength, 0, -math.abs(math.sin(elapsed * 43)) * strength)
		if elapsed >= puppet.NextDust or puppet.NextDust > elapsed + 1 then
			puppet.NextDust = elapsed + DUST_SECONDS
			if grate.Dust then
				grate.Dust:Emit(DUST_COUNT)
			end
		end
	elseif pose == "Entering" or pose == "Emerging" then
		local open = math.clamp(elapsed / 0.18, 0, 1) * math.clamp((CrawlerPose.PASS_SECONDS - elapsed) / 0.15, 0, 1)
		-- Gira pela borda de baixo, para dentro da sala.
		swing = CFrame.Angles(math.rad(-84 * open), 0, 0)
	end
	grate.Model:PivotTo(duct * swing * duct:ToObjectSpace(grate.Home))
end

-- Põe cada peça no lugar. duct só existe enquanto a criatura viaja; floor é o chão dela fora disso.
function CrawlerPuppet.update(
	puppet: Puppet,
	frames: CrawlerPose.Frames,
	floor: CFrame,
	state: string,
	pose: string,
	elapsed: number,
	duct: CFrame?
)
	local isHidden = pose == "Hidden" or pose == "Rattling"
	if duct then
		floor = CrawlerPose.getDuctFloor(duct, pose, elapsed)
		moveGrate(puppet, duct, pose, elapsed)
	else
		restoreGrate(puppet)
	end
	for index, bone in puppet.Bones do
		local place = if isHidden then AWAY else floor * frames[bone] * puppet.Offsets[index]
		if duct and not isHidden and duct:PointToObjectSpace(place.Position).Z > -MOUTH_DEPTH then
			place = AWAY
		end
		puppet.Frames[index] = place
	end
	workspace:BulkMoveTo(puppet.Parts, puppet.Frames, Enum.BulkMoveMode.FireCFrameChanged)
	local color = if pose == "Down" then GLOW.Down else GLOW[state] or GLOW.Default
	for _, part in puppet.Glowing do
		if part.Color ~= color then
			part.Color = color
		end
	end
end

function CrawlerPuppet.destroy(puppet: Puppet)
	restoreGrate(puppet)
	puppet.Model:Destroy()
end

return CrawlerPuppet
