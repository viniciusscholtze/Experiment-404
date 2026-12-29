--!strict
--[[
	Interações do mundo, com autoridade do servidor.

	Todo objeto com a tag Interactable recebe um ProximityPrompt criado aqui. O acionamento é
	conferido (vida, distância, obstáculos, tempo e frequência) e só então chega ao serviço que
	registrou aquele tipo.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CharacterService = require(ServerScriptService.Services.CharacterService)
local ClassStats = require(ReplicatedStorage.Modules.ClassStats)
local InteractionConfig = require(ReplicatedStorage.Configurations.InteractionConfig)
local InteractionRules = require(ServerScriptService.Rules.InteractionRules)
local Log = require(ReplicatedStorage.Modules.Log)
local RateLimiter = require(ReplicatedStorage.Modules.RateLimiter)
local Sight = require(ReplicatedStorage.Modules.Sight)
local Tags = require(ReplicatedStorage.Shared.Tags)

-- Do centro do corpo até os olhos.
local EYE_OFFSET = Vector3.new(0, 1.5, 0)

export type Handler = {
	getActionText: (target: Instance) -> string,
	getObjectText: (target: Instance) -> string,
	interact: (player: Player, target: Instance) -> (),
}

type Binding = {
	Prompt: ProximityPrompt,
	Handler: Handler,
}

local InteractionService = {}

local log = Log.new("InteractionService")
local handlers: { [string]: Handler } = {}
local bindings: { [Instance]: Binding } = {}
-- Quando cada jogador começou a segurar a tecla, e em qual aviso.
local holds: { [Player]: { Prompt: ProximityPrompt, Since: number } } = {}
local limiter = RateLimiter.new(InteractionConfig.Rate)

local function getRefusal(player: Player, target: Instance, prompt: ProximityPrompt, maxDistance: number): string?
	local position = CharacterService.getPosition(player)
	if not position then
		return "NotAlive"
	elseif CharacterService.isDowned(player) then
		return "Downed"
	end
	if not limiter:allow(player.UserId) then
		return "TooFrequent"
	end
	local anchor = (prompt.Parent :: BasePart).Position
	local hold = holds[player]
	return InteractionRules.getRefusal({
		IsEnabled = prompt.Enabled,
		Distance = (position - anchor).Magnitude,
		MaxDistance = maxDistance,
		HasSight = Sight.isClear(position + EYE_OFFSET, anchor, target),
		-- O cliente encurta a espera conforme a classe; aqui a mesma conta decide se ela bastou.
		HoldSeconds = prompt.HoldDuration * ClassStats.getHoldFactor(
			player,
			target:GetAttribute("InteractionType") :: string,
			target:GetAttribute("Kind") :: string?
		),
		HeldFor = if hold and hold.Prompt == prompt then os.clock() - hold.Since else 0,
	}, InteractionConfig)
end

local function bind(target: Instance)
	-- GetTagged também devolve modelos guardados fora do mapa.
	if bindings[target] or not target:IsDescendantOf(workspace) then
		return
	end
	local interactionType = target:GetAttribute("InteractionType") :: string
	local typeConfig, handler = InteractionConfig.Types[interactionType], handlers[interactionType]
	local anchor = target:FindFirstChild("PromptAnchor")
	if not (typeConfig and handler and anchor and anchor:IsA("BasePart")) then
		log.warn(`{target:GetFullName()} ignorado: tipo "{interactionType}" ou PromptAnchor inválido`)
		return
	end

	local maxDistance = (target:GetAttribute("MaxDistance") or typeConfig.MaxDistance) :: number
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "InteractionPrompt"
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.MaxActivationDistance = maxDistance
	prompt.HoldDuration = (target:GetAttribute("HoldSeconds") or typeConfig.HoldSeconds) :: number
	-- A verificação do Roblox também é bloqueada por pessoas. No cliente, quem esconde o aviso
	-- atrás de paredes é o PromptSightController, com o alcance abaixo.
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Reach", maxDistance)
	prompt:SetAttribute("HoldSeconds", prompt.HoldDuration)

	prompt.PromptButtonHoldBegan:Connect(function(player)
		holds[player] = { Prompt = prompt, Since = os.clock() }
	end)
	prompt.PromptButtonHoldEnded:Connect(function(player)
		-- Uma folga: o acionamento chega junto com o fim.
		local hold = holds[player]
		task.delay(1, function()
			if holds[player] == hold then
				holds[player] = nil
			end
		end)
	end)
	local lastBy: Player?, lastAt = nil, 0
	prompt.Triggered:Connect(function(player)
		-- Um só toque na tecla pode chegar duas vezes. Em uma porta, o segundo desfaria o primeiro.
		local now = os.clock()
		if lastBy == player and now - lastAt < InteractionConfig.RepeatSeconds then
			log.info(`{player.Name} em {target.Name} ignorado: repetido em {math.round((now - lastAt) * 1000)} ms`)
			return
		end
		lastBy, lastAt = player, now
		local refusal = getRefusal(player, target, prompt, maxDistance)
		if refusal then
			log.info(`{player.Name} em {target.Name} recusado: {refusal}`)
			return
		end
		handler.interact(player, target)
	end)
	bindings[target] = { Prompt = prompt, Handler = handler }
	InteractionService.refresh(target)
	prompt.Parent = anchor
end

local function unbind(target: Instance)
	local binding = bindings[target]
	if binding then
		bindings[target] = nil
		binding.Prompt:Destroy()
	end
end

-- Chamado no Init do serviço responsável pelo tipo.
function InteractionService.registerHandler(interactionType: string, handler: Handler)
	assert(InteractionConfig.Types[interactionType], `tipo de interação sem configuração: {interactionType}`)
	assert(not handlers[interactionType], `tipo de interação já registrado: {interactionType}`)
	handlers[interactionType] = handler
end

-- Atualiza os textos depois que o estado do objeto muda.
function InteractionService.refresh(target: Instance)
	local binding = bindings[target]
	if binding then
		binding.Prompt.ActionText = binding.Handler.getActionText(target)
		binding.Prompt.ObjectText = binding.Handler.getObjectText(target)
	end
end

-- Quem, por perto, está segurando a tecla neste objeto. Segurar por mais que o necessário não conta.
function InteractionService.getHolder(target: Instance): Player?
	local binding = bindings[target]
	if not binding then
		return nil
	end
	local prompt = binding.Prompt
	local anchor = (prompt.Parent :: BasePart).Position
	local reach = (prompt:GetAttribute("Reach") :: number) + InteractionConfig.DistanceTolerance
	for player, hold in holds do
		local position = CharacterService.getPosition(player)
		if
			hold.Prompt == prompt
			and position
			and not CharacterService.isDowned(player)
			and (position - anchor).Magnitude <= reach
			and os.clock() - hold.Since <= prompt.HoldDuration + 1
		then
			return player
		end
	end
	return nil
end

function InteractionService.setEnabled(target: Instance, isEnabled: boolean)
	local binding = bindings[target]
	if binding then
		binding.Prompt.Enabled = isEnabled
	end
end

function InteractionService.Start()
	CollectionService:GetInstanceAddedSignal(Tags.Interactable):Connect(bind)
	CollectionService:GetInstanceRemovedSignal(Tags.Interactable):Connect(unbind)
	for _, target in CollectionService:GetTagged(Tags.Interactable) do
		bind(target)
	end
	Players.PlayerRemoving:Connect(function(player)
		limiter:forget(player.UserId)
		holds[player] = nil
	end)
end

return InteractionService
