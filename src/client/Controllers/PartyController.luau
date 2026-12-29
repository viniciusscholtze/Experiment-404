--!strict
--[[
	Painel de missões da base: grupos abertos, integrantes, escolha da missão e partida. Desenha o
	que está em ReplicatedStorage.Parties e envia pedidos; quem decide é o servidor.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local AgentController = require(script.Parent.AgentController)
local Button = require(script.Parent.Parent.UI.Button)
local ClassConfig = require(ReplicatedStorage.Configurations.ClassConfig)
local ClassStats = require(ReplicatedStorage.Modules.ClassStats)
local Create = require(script.Parent.Parent.UI.Create)
local GameConfig = require(ReplicatedStorage.Configurations.GameConfig)
local MissionConfig = require(ReplicatedStorage.Configurations.MissionConfig)
local Network = require(script.Parent.Parent.Core.Network)
local NotificationController = require(script.Parent.NotificationController)
local Panel = require(script.Parent.Parent.UI.Panel)
local Screen = require(script.Parent.Parent.UI.Screen)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local ShopController = require(script.Parent.ShopController)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

local COLUMN = 300
-- À direita do nome de cada integrante: líder, pronto ou aguardando.
local STATUS_WIDTH = 86

local PartyController = {}

local localPlayer = Players.LocalPlayer
local folder = ReplicatedStorage.Parties
local screen: Screen.Screen
local isRefreshing = false

local function splitIds(text: any): { number }
	local ids = {}
	for id in string.gmatch(if type(text) == "string" then text else "", "%-?%d+") do
		table.insert(ids, tonumber(id) :: number)
	end
	return ids
end

local function getName(userId: number): string
	local player = Players:GetPlayerByUserId(userId)
	return if player then player.DisplayName else "?"
end

-- O nome e, se ele já escolheu, a classe.
local function describe(userId: number): string
	local player = Players:GetPlayerByUserId(userId)
	local classId, level = nil :: string?, 0
	if player then
		classId, level = ClassStats.getClass(player)
	end
	return if classId then `{getName(userId)}  ·  {ClassConfig.Classes[classId].Name} {level}` else getName(userId)
end

local function getOwnParty(): Instance?
	for _, party in folder:GetChildren() do
		if table.find(splitIds(party:GetAttribute("Members")), localPlayer.UserId) then
			return party
		end
	end
	return nil
end

local function heading(text: string, order: number): TextLabel
	local label = Panel.line(text, 14, Theme.LightMuted)
	label.LayoutOrder = order
	return label
end

local function paragraph(text: string, order: number, height: number): TextLabel
	return Create("TextLabel", {
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, height),
		FontFace = Theme.Body,
		TextSize = 16,
		TextColor3 = Theme.Light,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = text,
	})
end

local function column(name: string, position: UDim2, size: UDim2, children: { Instance })
	table.insert(
		children,
		Create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder })
	)
	Create("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		Position = position,
		Size = size,
		Parent = screen.Body,
	}, children)
end

local function invite()
	local wasShown = pcall(function()
		assert(SocialService:CanSendGameInviteAsync(localPlayer), "convites indisponíveis")
		SocialService:PromptGameInvite(localPlayer)
	end)
	if not wasShown then
		NotificationController.show("InviteUnavailable")
	end
end

-- Sem grupo: a lista dos abertos e o botão de criar.
local function drawLobby()
	local children: { Instance } = { heading(Texts.Party.OpenParties, 1) }
	for index, party in folder:GetChildren() do
		local members = splitIds(party:GetAttribute("Members"))
		local mission = MissionConfig.Missions[party:GetAttribute("MissionId") :: string]
		local isClosed = #members >= GameConfig.MaxPlayersPerMission or party:GetAttribute("IsStarting") == true
		table.insert(
			children,
			Button({
				Text = `{getName(members[1])}   ·   {mission.Title}   ·   {#members}/{GameConfig.MaxPlayersPerMission}`,
				LayoutOrder = 10 + index,
				IsDisabled = isClosed,
				OnActivated = function()
					Network.fire("JoinParty", tonumber(party.Name))
				end,
			})
		)
	end
	if #folder:GetChildren() == 0 then
		table.insert(children, paragraph(Texts.Party.NoParties, 2, 24))
	end
	table.insert(
		children,
		Button({
			Text = Texts.Party.Create,
			LayoutOrder = 100,
			IsPrimary = true,
			OnActivated = function()
				Network.fire("CreateParty")
			end,
		})
	)
	column("OpenParties", UDim2.new(), UDim2.fromScale(1, 1), children)
end

local function drawMembers(party: Instance, members: { number }, ready: { number }, isLeader: boolean)
	local isStarting = party:GetAttribute("IsStarting") == true
	local children: { Instance } = { heading(`{Texts.Party.YourParty}  {#members}/{GameConfig.MaxPlayersPerMission}`, 1) }
	local isEveryoneReady = true
	for index, userId in members do
		local status: string
		if index == 1 then
			status = Texts.Party.Leader
		elseif table.find(ready, userId) then
			status = Texts.Party.Ready
		else
			status = Texts.Party.NotReady
			isEveryoneReady = false
		end
		local statusLabel = Panel.line(status, 15, if status == Texts.Party.Ready then Theme.Energy else Theme.LightMuted)
		statusLabel.AnchorPoint = Vector2.new(1, 0)
		statusLabel.Position = UDim2.fromScale(1, 0)
		statusLabel.TextXAlignment = Enum.TextXAlignment.Right
		local nameLabel = Panel.line(describe(userId), 17, Theme.Light)
		nameLabel.AutomaticSize = Enum.AutomaticSize.None
		nameLabel.Size = UDim2.new(1, -STATUS_WIDTH, 0, 20)
		nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
		table.insert(
			children,
			Create("Frame", {
				LayoutOrder = 1 + index,
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 24),
			}, { nameLabel, statusLabel })
		)
	end

	local isReady = table.find(ready, localPlayer.UserId) ~= nil
	local mainText: string
	if isStarting then
		mainText = Texts.Party.Starting
	elseif isLeader then
		mainText = Texts.Party.Start
	else
		mainText = if isReady then Texts.Party.CancelReady else Texts.Party.ConfirmReady
	end
	table.insert(
		children,
		Button({
			Text = mainText,
			LayoutOrder = 20,
			IsPrimary = isLeader or not isReady,
			IsDisabled = isStarting or (isLeader and not isEveryoneReady),
			OnActivated = function()
				if isLeader then
					Network.fire("StartMission")
				else
					Network.fire("SetReady", not isReady)
				end
			end,
		})
	)
	table.insert(
		children,
		Create("Frame", { Name = "Prepare", LayoutOrder = 21, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40) }, {
			Create("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			Button({ Text = Texts.Party.ChooseClass, Width = (COLUMN - 8) / 2, LayoutOrder = 1, OnActivated = AgentController.open }),
			Button({ Text = Texts.Party.ChooseGear, Width = (COLUMN - 8) / 2, LayoutOrder = 2, OnActivated = ShopController.open }),
		})
	)
	table.insert(children, Button({ Text = Texts.Party.Invite, LayoutOrder = 22, OnActivated = invite }))
	table.insert(
		children,
		Button({
			Text = Texts.Party.Leave,
			LayoutOrder = 23,
			IsDisabled = isStarting,
			OnActivated = function()
				Network.fire("LeaveParty")
			end,
		})
	)
	column("Members", UDim2.new(), UDim2.new(0, COLUMN, 1, 0), children)
end

local function drawMission(party: Instance, isLeader: boolean)
	local missionId, size = party:GetAttribute("MissionId") :: string, party:GetAttribute("Size") :: string
	local isLocked = not isLeader or party:GetAttribute("IsStarting") == true
	local children: { Instance } = { heading(Texts.Party.Mission, 1) }
	for index, id in MissionConfig.Order do
		table.insert(
			children,
			Button({
				Text = MissionConfig.Missions[id].Title,
				LayoutOrder = 1 + index,
				IsSelected = id == missionId,
				IsDisabled = isLocked,
				OnActivated = function()
					Network.fire("SelectMission", id, size)
				end,
			})
		)
	end
	table.insert(children, paragraph(MissionConfig.Missions[missionId].Briefing, 10, 66))
	table.insert(children, heading(Texts.Party.Size, 11))
	local sizes: { Instance } = {
		Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	for index, option in MissionConfig.SizeOptions do
		table.insert(
			sizes,
			Button({
				Text = option.Title,
				Width = 110,
				LayoutOrder = index,
				IsSelected = option.Id == size,
				IsDisabled = isLocked,
				OnActivated = function()
					Network.fire("SelectMission", missionId, option.Id)
				end,
			})
		)
	end
	table.insert(
		children,
		Create("Frame", { LayoutOrder = 12, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40) }, sizes)
	)
	if not isLeader then
		table.insert(children, paragraph(Texts.Party.LeaderChooses, 13, 24))
	end
	column("Mission", UDim2.fromOffset(COLUMN + 40, 0), UDim2.new(1, -COLUMN - 40, 1, 0), children)
end

local function draw()
	screen.Body:ClearAllChildren()
	local party = getOwnParty()
	if not party then
		drawLobby()
		return
	end
	local members = splitIds(party:GetAttribute("Members"))
	local isLeader = members[1] == localPlayer.UserId
	drawMembers(party, members, splitIds(party:GetAttribute("Ready")), isLeader)
	drawMission(party, isLeader)
end

-- Várias mudanças chegam juntas; redesenha uma vez só.
local function refresh()
	if isRefreshing or not screen:isOpen() then
		return
	end
	isRefreshing = true
	task.defer(function()
		isRefreshing = false
		draw()
	end)
end

function PartyController.open()
	screen:open()
	draw()
end

function PartyController.Init()
	screen = Screen.new("Parties", Texts.Party.Title, 780, 520)
end

function PartyController.Start()
	local function watch(party: Instance)
		party.AttributeChanged:Connect(refresh)
		refresh()
	end
	folder.ChildAdded:Connect(watch)
	folder.ChildRemoved:Connect(refresh)
	for _, party in folder:GetChildren() do
		watch(party)
	end
	Players.PlayerRemoving:Connect(refresh)
	local function watchClass(player: Player)
		player:GetAttributeChangedSignal(SessionAttributes.Class):Connect(refresh)
		player:GetAttributeChangedSignal(SessionAttributes.ClassLevel):Connect(refresh)
	end
	Players.PlayerAdded:Connect(watchClass)
	for _, player in Players:GetPlayers() do
		watchClass(player)
	end
	Network.on("OpenTerminal", PartyController.open)
	ReplicatedStorage.SessionState
		:GetAttributeChangedSignal(SessionAttributes.ServerRole)
		:Connect(function()
			screen:close()
		end)
end

return PartyController
