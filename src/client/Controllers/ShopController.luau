--!strict
--[[
	A loja da base: catálogo por categoria, detalhe do produto e, embaixo, o que o agente leva para a missão.
	Desenha o que o servidor enviou e pede para comprar, levar ou vestir; quem decide é ele.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AgentConfig = require(ReplicatedStorage.Configurations.AgentConfig)
local Button = require(script.Parent.Parent.UI.Button)
local Create = require(script.Parent.Parent.UI.Create)
local InterfaceSound = require(script.Parent.Parent.Core.InterfaceSound)
local InventoryConfig = require(ReplicatedStorage.Configurations.InventoryConfig)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local ItemModels = require(ReplicatedStorage.Modules.ItemModels)
local ItemSlot = require(script.Parent.Parent.UI.ItemSlot)
local ItemView = require(script.Parent.Parent.UI.ItemView)
local Layout = require(script.Parent.Parent.UI.Layout)
local Network = require(script.Parent.Parent.Core.Network)
local Profile = require(script.Parent.Parent.Core.Profile)
local Progression = require(ReplicatedStorage.Modules.Progression)
local RowButton = require(script.Parent.Parent.UI.RowButton)
local Screen = require(script.Parent.Parent.UI.Screen)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local ShopConfig = require(ReplicatedStorage.Configurations.ShopConfig)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

local WIDTH, HEIGHT = 980, 640
local CATEGORIES, LIST, GAP = 170, 300, 28
-- A faixa de baixo, com o que vai para a missão.
local STRIP = 100
local PREVIEW = 180
-- Graus por segundo da miniatura.
local SPIN = 24
-- O item de missão não se escolhe na loja.
local CHOSEN_SLOTS = { "Weapon", "Defensive", "Consumable", "Consumable" }
-- Um pouco de lado, do tamanho de um retrato.
local SUIT_VIEW = CFrame.Angles(0, math.rad(205), 0)

local ShopController = {}

local localPlayer = Players.LocalPlayer
local screen: Screen.Screen
local catalog: Frame
local slots: { ItemSlot.ItemSlot } = {}
-- O item de cada espaço da faixa.
local chosen: { string? } = {}
local category = ShopConfig.Categories[1]
local shownProduct = ShopConfig.Order[1]
-- Créditos na última vez que o progresso chegou, para saber quando uma compra deu certo.
local lastCredits: number? = nil

local function getName(productId: string): string
	local product = ShopConfig.Products[productId]
	if product.Kind == "Suit" then
		return AgentConfig.getSuit(productId).Name
	end
	return product.Name or ItemConfig[productId].Name
end

local function isOwned(profile: Profile.Snapshot, productId: string): boolean
	local product = ShopConfig.Products[productId]
	return product.Kind ~= "Supply"
		and ((product.Credits == 0 and product.ResearchData == 0) or table.find(profile.UnlockedEquipment, productId) ~= nil)
end

local function getPrice(product: ShopConfig.Product): string
	local parts = { string.format(Texts.Agent.CostCredits, product.Credits) }
	if product.ResearchData > 0 then
		table.insert(parts, string.format(Texts.Agent.CostData, product.ResearchData))
	end
	if product.AgentLevel > 1 then
		table.insert(parts, string.format(Texts.Agent.CostLevel, product.AgentLevel))
	end
	return table.concat(parts, "  ·  ")
end

-- A situação de um produto para este agente, e se ele está em uso.
local function getStatus(profile: Profile.Snapshot, productId: string): (string, boolean)
	local product = ShopConfig.Products[productId]
	if product.Kind == "Supply" then
		local stock = profile.Inventory[productId] or 0
		local isTaken = table.find(profile.Loadout, productId) ~= nil
		return if stock > 0 then string.format(Texts.Shop.Stock, stock) else string.format(Texts.Agent.CostCredits, product.Credits),
			isTaken and stock > 0
	elseif not isOwned(profile, productId) then
		return string.format(Texts.Agent.CostCredits, product.Credits), false
	elseif product.Kind == "Suit" then
		local isWorn = profile.Suit == productId
		return if isWorn then Texts.Shop.Worn else Texts.Shop.Owned, isWorn
	elseif product.Kind == "Upgrade" then
		return Texts.Shop.Installed, true
	end
	local isTaken = table.find(profile.Loadout, productId) ~= nil
	return if isTaken then Texts.Shop.Taken else Texts.Shop.Owned, isTaken
end

local function drawCategories(profile: Profile.Snapshot, draw: () -> ())
	local children: { Instance } = {}
	for index, id in ShopConfig.Categories do
		table.insert(
			children,
			Button({
				Text = Texts.Shop.Categories[id],
				LayoutOrder = index,
				IsSelected = id == category,
				OnActivated = function()
					category = id
					for _, productId in ShopConfig.Order do
						if ShopConfig.Products[productId].Category == id then
							shownProduct = productId
							break
						end
					end
					draw()
				end,
			})
		)
	end
	table.insert(children, Layout.spacer(2, 20))
	table.insert(children, Layout.heading(Texts.Agent.Credits, 21))
	table.insert(children, Layout.label(tostring(profile.Credits), 22, Theme.Light, 22))
	table.insert(children, Layout.heading(Texts.Agent.ResearchData, 23))
	table.insert(children, Layout.label(tostring(profile.ResearchData), 22, Theme.Light, 24))
	Layout.column(catalog, "Categories", 0, UDim.new(0, CATEGORIES), children)
end

local function drawProducts(profile: Profile.Snapshot, draw: () -> ())
	local children: { Instance } = {}
	for index, productId in ShopConfig.Order do
		if ShopConfig.Products[productId].Category ~= category then
			continue
		end
		local status, isActive = getStatus(profile, productId)
		table.insert(
			children,
			RowButton({
				Text = getName(productId),
				Status = status,
				LayoutOrder = index,
				IsSelected = productId == shownProduct,
				IsMuted = not isOwned(profile, productId) and (profile.Inventory[productId] or 0) == 0,
				IsActive = isActive,
				OnActivated = function()
					shownProduct = productId
					draw()
				end,
			})
		)
	end
	Layout.column(catalog, "Products", CATEGORIES + GAP, UDim.new(0, LIST), children)
end

-- O próprio personagem, com as cores do uniforme mostrado.
local function createSuitModel(suitId: string): Model?
	local character = localPlayer.Character
	if not character then
		return nil
	end
	local wasArchivable = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = wasArchivable
	local worn = AgentConfig.getSuit(localPlayer:GetAttribute(SessionAttributes.Suit) :: string?) :: any
	local new = AgentConfig.getSuit(suitId) :: any
	for _, descendant in copy:GetDescendants() do
		if descendant:IsA("LuaSourceContainer") or descendant:IsA("Sound") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			for _, tone in { "Suit", "Armor", "Plate", "Glove" } do
				if descendant.Color == worn[tone] then
					descendant.Color = new[tone]
					break
				end
			end
		end
	end
	return copy
end

local function drawPreview(product: ShopConfig.Product): Frame
	local holder: Frame = Create("Frame", {
		Name = "Preview",
		LayoutOrder = 1,
		BackgroundColor3 = Theme.Surface,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, PREVIEW),
	})
	local viewport = ItemView.new(UDim2.fromScale(1, 1))
	viewport.Parent = holder
	if product.Kind == "Suit" then
		ItemView.show(viewport, createSuitModel(shownProduct), SUIT_VIEW, 1.75)
	else
		ItemView.show(viewport, ItemModels.cloneForDisplay(shownProduct))
	end
	-- Depois de a tela se montar: antes disso, a miniatura ainda não está no jogo.
	task.defer(ItemView.spin, viewport, SPIN)
	return holder
end

local function drawDetail(profile: Profile.Snapshot)
	local productId = shownProduct
	local product = ShopConfig.Products[productId]
	local owned, stock = isOwned(profile, productId), profile.Inventory[productId] or 0
	local children: { Instance } = {
		Layout.label(getName(productId), 24, Theme.Light, 2),
		Layout.text(product.Text, 17, Theme.Light, 3),
	}
	if product.Kind ~= "Upgrade" then
		table.insert(children, drawPreview(product))
	end
	local function add(text: string, order: number, isPrimary: boolean, isDisabled: boolean, onActivated: () -> ())
		table.insert(
			children,
			Button({ Text = text, LayoutOrder = order, IsPrimary = isPrimary, IsDisabled = isDisabled, OnActivated = onActivated })
		)
	end

	if product.Kind == "Equipment" and owned then
		local isTaken = table.find(profile.Loadout, productId) ~= nil
		add(if isTaken then Texts.Shop.Leave else Texts.Shop.Take, 10, not isTaken, false, function()
			Network.fire("SetLoadoutItem", productId, not isTaken)
		end)
	elseif product.Kind == "Suit" and owned then
		local isWorn = profile.Suit == productId
		add(if isWorn then Texts.Shop.WornButton else Texts.Shop.Wear, 10, not isWorn, isWorn, function()
			Network.fire("WearSuit", productId)
		end)
	elseif product.Kind == "Upgrade" and owned then
		table.insert(children, Layout.text(Texts.Shop.InstalledHint, 16, Theme.Energy, 10))
	elseif product.Kind == "Supply" then
		local taken = 0
		for _, itemId in profile.Loadout do
			taken += if itemId == productId then 1 else 0
		end
		table.insert(children, Layout.text(string.format(Texts.Shop.StockDetail, stock, ShopConfig.MaxStock), 15, Theme.LightMuted, 9))
		add(Texts.Shop.Take, 10, stock > taken, stock <= taken, function()
			Network.fire("SetLoadoutItem", productId, true)
		end)
	end

	if not owned then
		local canPay = profile.Credits >= product.Credits
			and profile.ResearchData >= product.ResearchData
			and Progression.getLevel(profile.XP) >= product.AgentLevel
		local isFull = product.Kind == "Supply" and stock >= ShopConfig.MaxStock
		table.insert(children, Layout.text(getPrice(product), 15, if canPay then Theme.Light else Theme.Contamination, 11))
		add(if product.Kind == "Supply" then Texts.Shop.BuyOne else Texts.Shop.Buy, 12, stock == 0, not canPay or isFull, function()
			Network.fire("BuyProduct", productId)
		end)
	end
	local x = CATEGORIES + LIST + GAP * 2
	Layout.column(catalog, "Detail", x, UDim.new(1, -x), children)
end

-- Põe cada item da mochila no primeiro espaço da categoria dele.
local function drawLoadout(profile: Profile.Snapshot)
	table.clear(chosen)
	local used: { [string]: number } = {}
	for _, itemId in profile.Loadout do
		for index, slotCategory in CHOSEN_SLOTS do
			if slotCategory == ItemConfig[itemId].Category and not chosen[index] then
				chosen[index] = itemId
				break
			end
		end
	end
	for index, slot in slots do
		local itemId = chosen[index]
		slot:setItem(itemId)
		local isMissing = false
		if itemId and ShopConfig.Products[itemId].Kind == "Supply" then
			used[itemId] = (used[itemId] or 0) + 1
			isMissing = used[itemId] > (profile.Inventory[itemId] or 0)
		end
		slot:setCharge(if isMissing then Texts.Shop.Missing else "", isMissing)
	end
end

local function draw()
	catalog:ClearAllChildren()
	local profile = Profile.get()
	if not profile then
		Layout.text(Texts.Notifications.ProfileLoading, 18, Theme.Light, 1).Parent = catalog
		return
	end
	drawCategories(profile, draw)
	drawProducts(profile, draw)
	drawDetail(profile)
	drawLoadout(profile)
end

local function createStrip(): Frame
	local row: Frame = Create("Frame", {
		Name = "Slots",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 26),
		Size = UDim2.new(1, 0, 0, 68),
	}, {
		Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
	})
	for index, slotCategory in CHOSEN_SLOTS do
		assert(InventoryConfig.Slots[index] == slotCategory, "a loja não segue os espaços do inventário")
		local slot = ItemSlot.new(index, (Texts.Slots :: any)[slotCategory])
		slot.Button.Parent = row
		slot.Button.Activated:Connect(function()
			local itemId = chosen[index]
			if itemId then
				InterfaceSound.click()
				Network.fire("SetLoadoutItem", itemId, false)
			end
		end)
		slots[index] = slot
	end
	local hint = Layout.text(Texts.Shop.LoadoutHint, 15, Theme.LightMuted, 10)
	hint.AutomaticSize = Enum.AutomaticSize.None
	hint.Size = UDim2.new(1, -(66 + 8) * #CHOSEN_SLOTS - 12, 1, 0)
	hint.TextYAlignment = Enum.TextYAlignment.Center
	hint.Parent = row
	return Create("Frame", {
		Name = "Loadout",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, STRIP),
	}, { Layout.heading(Texts.Shop.Loadout, 1), row })
end

function ShopController.open()
	screen:open()
	draw()
end

-- Mostra um produto, na categoria dele.
function ShopController.show(productId: string)
	category, shownProduct = ShopConfig.Products[productId].Category, productId
	ShopController.open()
end

function ShopController.Init()
	screen = Screen.new("Shop", Texts.Shop.Title, WIDTH, HEIGHT)
	catalog = Create("Frame", {
		Name = "Catalog",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, -STRIP - 12),
		Parent = screen.Body,
	})
	createStrip().Parent = screen.Body
end

function ShopController.Start()
	Network.on("OpenShop", ShopController.open)
	Profile.Changed:connect(function()
		local profile = Profile.get()
		local credits = if profile then profile.Credits else nil
		if screen:isOpen() then
			if credits and lastCredits and credits < lastCredits then
				InterfaceSound.purchase()
			end
			draw()
		end
		lastCredits = credits
	end)
	ReplicatedStorage.SessionState
		:GetAttributeChangedSignal(SessionAttributes.ServerRole)
		:Connect(function()
			screen:close()
		end)
end

return ShopController
