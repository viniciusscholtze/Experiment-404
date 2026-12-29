--!strict
--[[
	Toca os sons de SoundConfig, todos neste cliente. Um som com lugar no mundo enfraquece com a distância e
	sai abafado quando há uma parede ou porta fechada no caminho: dá para saber se o passo vem do seu
	corredor ou da sala ao lado.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sight = require(ReplicatedStorage.Modules.Sight)
local SoundConfig = require(ReplicatedStorage.Configurations.SoundConfig)

-- Um lugar: uma peça, que o som acompanha, um ponto fixo ou nenhum, para sons da interface.
export type Place = BasePart | Vector3 | nil

export type Options = {
	-- Multiplicam os de SoundConfig.
	Volume: number?,
	Speed: number?,
}

type Tracked = { Sound: Sound, Volume: number, Take: SoundConfig.Take, Muffler: EqualizerSoundEffect, IsMuffled: boolean, FadeUntil: number }

local Audio = {}

-- Sons curtos tocando ao mesmo tempo; os que passam disso não tocam.
local MAX_SHOTS = 40
local MAX_SECONDS, FADE_OUT_SECONDS = 12, 0.6
-- Como os picos de SoundConfig foram medidos, e o que conta como um som forte.
local MEASURED_VOLUME, STRONG_PEAK = 0.4, 100
local OCCLUSION_SECONDS = 0.25
local SOURCE_RADIUS = 1.2
-- Atrás de uma parede.
local MUFFLED_VOLUME = 0.55
local MUFFLED_HIGH, MUFFLED_MID = -22, -7

local random = Random.new()
local groups: { [string]: SoundGroup } = {}
-- Quanto as opções do jogador deixam passar de cada grupo, de 0 a 1.
local levels: { [string]: number } = {}
local shots = 0
-- Sons contínuos, que mudam de lugar ou de vizinhança enquanto tocam.
local tracked: { [Sound]: Tracked } = {}

local function getGroup(name: string): SoundGroup
	local group = groups[name]
	if not group then
		group = Instance.new("SoundGroup")
		group.Name = name
		group.Volume = SoundConfig.Groups[name] * (levels[name] or 1)
		group.Parent = SoundService
		groups[name] = group
	end
	return group
end

local function getPosition(sound: Sound): Vector3?
	local parent = sound.Parent
	if parent and parent:IsA("BasePart") then
		return parent.Position
	elseif parent and parent:IsA("Attachment") then
		return parent.WorldPosition
	end
	return nil
end

local function isBlocked(position: Vector3): boolean
	local camera = workspace.CurrentCamera
	if not camera then
		return false
	end
	local eye = camera.CFrame.Position
	local offset = position - eye
	-- Para um pouco antes: o som de uma porta ou parede sai de dentro dela, e ela mesma não o abafa.
	local reach = offset.Magnitude - SOURCE_RADIUS
	return reach > 0 and not Sight.isClear(eye, eye + offset.Unit * reach, camera)
end

local function setMuffled(entry: Tracked, isMuffled: boolean)
	entry.IsMuffled = isMuffled
	entry.Muffler.Enabled = isMuffled
	if os.clock() > entry.FadeUntil then
		entry.Sound.Volume = entry.Volume * (if isMuffled then MUFFLED_VOLUME else 1)
	end
end

-- O Volume da propriedade para uma gravação soar no nível pedido.
local function getVolume(level: number, take: SoundConfig.Take): number
	return level * math.min(SoundConfig.MaxGain, MEASURED_VOLUME * STRONG_PEAK / take.Peak)
end

-- Cria o som no lugar, sem tocar. Também devolve o que apagar com ele e a gravação sorteada.
local function create(name: string, place: Place, options: Options): (Sound, Instance, SoundConfig.Take)
	local config = SoundConfig.Sounds[name]
	assert(config, `som desconhecido: {name}`)
	local sound = Instance.new("Sound")
	sound.Name = name
	local take = config.Takes[random:NextInteger(1, #config.Takes)]
	sound.SoundId = `rbxassetid://{take.Id}`
	sound.Volume = getVolume(config.Volume * (options.Volume or 1), take)
	local spread = config.Spread or 0
	sound.PlaybackSpeed = (config.Speed or 1) * (options.Speed or 1) * (1 + random:NextNumber(-spread, spread))
	sound.SoundGroup = getGroup(config.Group)
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = config.Near or 8
	sound.RollOffMaxDistance = config.Range or 80
	local holder: Instance = sound
	if typeof(place) == "Vector3" then
		local attachment = Instance.new("Attachment")
		attachment.Name = "SoundPlace"
		attachment.WorldPosition = place
		attachment.Parent = workspace.Terrain
		sound.Parent = attachment
		holder = attachment
	else
		sound.Parent = place or SoundService
	end
	return sound, holder, take
end

local function addMuffler(sound: Sound): EqualizerSoundEffect
	local muffler = Instance.new("EqualizerSoundEffect")
	muffler.Name = "Muffler"
	muffler.HighGain, muffler.MidGain, muffler.LowGain = MUFFLED_HIGH, MUFFLED_MID, 0
	muffler.Enabled = false
	muffler.Parent = sound
	return muffler
end

-- Toca uma vez. Fora do alcance de quem ouve, não faz nada.
function Audio.play(name: string, place: Place, options: Options?): Sound?
	local config = SoundConfig.Sounds[name]
	assert(config, `som desconhecido: {name}`)
	local camera = workspace.CurrentCamera
	local position = if typeof(place) == "Vector3" then place elseif place then place.Position else nil
	if shots >= MAX_SHOTS or not camera then
		return nil
	elseif position and (position - camera.CFrame.Position).Magnitude > (config.Range or 80) then
		return nil
	end
	local sound, holder, take = create(name, place, options or {})
	if position and isBlocked(position) then
		addMuffler(sound).Enabled = true
		sound.Volume *= MUFFLED_VOLUME
	end
	shots += 1
	local isDone = false
	local function finish()
		if not isDone then
			isDone = true
			shots -= 1
			holder:Destroy()
		end
	end
	sound.Ended:Once(finish)
	sound.Destroying:Once(finish)
	-- Um som que não carrega nunca termina; e de uma gravação longa só interessa o começo.
	local seconds = config.Seconds or MAX_SECONDS
	task.delay(seconds, finish)
	if config.Seconds then
		task.delay(seconds - FADE_OUT_SECONDS, function()
			TweenService:Create(sound, TweenInfo.new(FADE_OUT_SECONDS), { Volume = 0 }):Play()
		end)
	end
	sound.TimePosition = take.Start or 0
	sound:Play()
	return sound
end

-- Toca sem parar, até Audio.stop. Começa mudo se volume for 0.
function Audio.loop(name: string, place: Place, options: Options?): Sound
	local sound, _, take = create(name, place, options or {})
	sound.Looped = true
	tracked[sound] = { Sound = sound, Volume = sound.Volume, Take = take, Muffler = addMuffler(sound), IsMuffled = false, FadeUntil = 0 }
	sound.Destroying:Once(function()
		tracked[sound] = nil
	end)
	sound:Play()
	return sound
end

-- Leva um som contínuo a uma fração do volume dele, aos poucos.
function Audio.fade(sound: Sound, level: number, seconds: number)
	local entry = tracked[sound]
	if not entry then
		return
	end
	local volume = getVolume(SoundConfig.Sounds[sound.Name].Volume * level, entry.Take)
	if math.abs(volume - entry.Volume) < 1e-3 then
		return
	end
	entry.Volume = volume
	entry.FadeUntil = os.clock() + seconds
	TweenService:Create(sound, TweenInfo.new(seconds, Enum.EasingStyle.Sine), {
		Volume = volume * (if entry.IsMuffled then MUFFLED_VOLUME else 1),
	}):Play()
end

function Audio.stop(sound: Sound?, seconds: number?)
	if not sound or not tracked[sound] then
		return
	end
	local parent = sound.Parent
	local holder: Instance = if parent and parent.Name == "SoundPlace" then parent else sound
	if seconds then
		Audio.fade(sound, 0, seconds)
		task.delay(seconds, holder.Destroy, holder)
	else
		holder:Destroy()
	end
end

-- Regula um grupo inteiro, também para o que já está tocando.
function Audio.setGroupLevel(name: string, level: number)
	levels[name] = level
	local group = groups[name]
	if group then
		group.Volume = SoundConfig.Groups[name] * level
	end
end

-- Quantos sons curtos estão tocando agora.
function Audio.countShots(): number
	return shots
end

function Audio.start()
	while true do
		task.wait(OCCLUSION_SECONDS)
		for _, entry in tracked do
			local position = getPosition(entry.Sound)
			if position and entry.Volume > 0.01 then
				setMuffled(entry, isBlocked(position))
			end
		end
	end
end

return Audio
