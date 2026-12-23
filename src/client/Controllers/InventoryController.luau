--!strict
--[[
	Barra do inventário: escolha do espaço e pedidos de usar e largar. O conteúdo vem dos atributos
	Inventory e Charges, publicados pelo servidor, que também é avisado do espaço escolhido.
]]
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Create = require(script.Parent.Parent.UI.Create)
local InventoryConfig = require(ReplicatedStorage.Configurations.InventoryConfig)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local ItemSlot = require(script.Parent.Parent.UI.ItemSlot)
local Network = require(script.Parent.Parent.Core.Network)
local Panel = require(script.Parent.Parent.UI.Panel)
local Screen = require(script.Parent.Parent.UI.Screen)
local ScreenScale = require(script.Parent.Parent.UI.ScreenScale)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)
local WeaponConfig = require(ReplicatedStorage.Configurations.WeaponConfig)

local BOTTOM_MARGIN = 28
local NUMBER_KEYS = {
	Enum.KeyCode.One,
	Enum.KeyCode.Two,
	Enum.KeyCode.Three,
	Enum.KeyCode.Four,
	Enum.KeyCode.Five,
}

local InventoryController = {
	-- Mudou o espaço na mão, ou o que há nos espaços.
	SelectionChanged = Signal.new(),
}

local localPlayer = Players.LocalPlayer
local slots: { ItemSlot.ItemSlot } = {}
local selected = 1
local contents: { string } = {}
local charges: { number } = {}
local hint: TextLabel

local function getItem(index: number): string?
	local itemId = contents[index]
	return if itemId and ItemConfig[itemId] then itemId else nil
end

local function updateHint()
	local itemId = getItem(selected)
	if not itemId then
		hint.Text = ""
		return
	end
	local parts = { ItemConfig[itemId].Name }
	if UserInputService.KeyboardEnabled then
		if WeaponConfig[itemId] then
			table.insert(parts, Texts.Hud.FireHint)
			table.insert(parts, Texts.Hud.ReloadHint)
		elseif itemId == "Flashlight" then
			table.insert(parts, Texts.Hud.LightHint)
		elseif itemId == "PortableShield" then
			table.insert(parts, Texts.Hud.ShieldHint)
		elseif ItemConfig[itemId].Effect then
			table.insert(parts, Texts.Hud.UseHint)
		end
		table.insert(parts, Texts.Hud.DropHint)
	end
	hint.Text = table.concat(parts, "   ")
end

-- Os botões de toque só existem enquanto há o que usar ou largar.
local function updateActions()
	local itemId = getItem(selected)
	local function setAction(name: string, title: string, remote: string, isActive: boolean, ...: Enum.KeyCode | Enum.UserInputType)
		ContextActionService:UnbindAction(name)
		if not isActive then
			return
		end
		ContextActionService:BindAction(name, function(_, inputState: Enum.UserInputState)
			if inputState == Enum.UserInputState.Begin and not Screen.isAnyOpen() then
				Network.fire(remote, selected)
			end
			return Enum.ContextActionResult.Pass
		end, true, ...)
		ContextActionService:SetTitle(name, title)
	end
	local isUsable = itemId ~= nil and ItemConfig[itemId].Effect ~= nil
	setAction("UseItem", Texts.Hud.UseButton, "UseItem", isUsable, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
	setAction("DropItem", Texts.Hud.DropButton, "DropItem", itemId ~= nil, Enum.KeyCode.G, Enum.KeyCode.ButtonB)
end

function InventoryController.select(index: number)
	if index ~= selected then
		selected = index
		Network.fire("SelectSlot", index)
	end
	for position, slot in slots do
		slot:setSelected(position == index)
	end
	updateHint()
	updateActions()
	InventoryController.SelectionChanged:fire()
end

function InventoryController.getSelectedItem(): string?
	return getItem(selected)
end

function InventoryController.getSelectedCharge(): number
	return charges[selected] or 0
end

-- Em que espaço está o primeiro item deste tipo.
function InventoryController.findSlot(itemId: string): number?
	return table.find(contents, itemId)
end

local function cycle(step: number)
	InventoryController.select((selected - 1 + step) % #slots + 1)
end

local function refreshCharges()
	local encoded = localPlayer:GetAttribute(SessionAttributes.Charges) :: string?
	charges = {}
	for index, text in if encoded then string.split(encoded, ",") else {} do
		charges[index] = tonumber(text) or 0
	end
	for index, slot in slots do
		local itemId = getItem(index)
		local item = if itemId then ItemConfig[itemId] else nil
		local charge = charges[index] or 0
		if item and item.Charges then
			slot:setCharge(if item.IsBattery then `{charge}%` else tostring(charge), charge <= 0)
		else
			slot:setCharge("", false)
		end
	end
end

local function refresh()
	local previous = contents
	local encoded = localPlayer:GetAttribute(SessionAttributes.Inventory) :: string?
	contents = if encoded then string.split(encoded, ",") else {}
	local target = selected
	for index, slot in slots do
		local itemId = getItem(index)
		slot:setItem(itemId)
		-- Quem está com a mão vazia passa a segurar o que acabou de pegar.
		if itemId and previous[index] ~= itemId and not getItem(target) then
			target = index
		end
	end
	refreshCharges()
	InventoryController.select(target)
end

function InventoryController.Start()
	local row = Create("Frame", {
		Name = "Slots",
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
	}, {
		Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for index, category in InventoryConfig.Slots do
		local slot = ItemSlot.new(index, (Texts.Slots :: any)[category])
		slot.Button.Parent = row
		slot.Button.Activated:Connect(function()
			InventoryController.select(index)
		end)
		slots[index] = slot
	end
	hint = Panel.line("", 16, Theme.Light)
	hint.TextStrokeColor3 = Theme.Ink
	hint.TextStrokeTransparency = 0.5
	hint.LayoutOrder = 1
	hint.Name = "Hint"

	local panel = Create("Frame", {
		Name = "Inventory",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -BOTTOM_MARGIN),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
	}, {
		Create("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		hint,
		row,
	})
	ScreenScale.attach(panel)
	Create("ScreenGui", {
		Name = "InventoryUI",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = localPlayer:WaitForChild("PlayerGui"),
	}, { panel })

	local function updateVisibility()
		panel.Visible = localPlayer.Character ~= nil
	end
	localPlayer:GetPropertyChangedSignal("Character"):Connect(updateVisibility)
	updateVisibility()

	UserInputService.InputBegan:Connect(function(input, isHandled)
		local index = table.find(NUMBER_KEYS, input.KeyCode)
		if isHandled then
			return
		elseif index and slots[index] then
			InventoryController.select(index)
		elseif input.KeyCode == Enum.KeyCode.ButtonR1 then
			cycle(1)
		elseif input.KeyCode == Enum.KeyCode.ButtonL1 then
			cycle(-1)
		end
	end)
	UserInputService.InputChanged:Connect(function(input, isHandled)
		if input.UserInputType == Enum.UserInputType.MouseWheel and not isHandled then
			cycle(if input.Position.Z > 0 then -1 else 1)
		end
	end)

	localPlayer:GetAttributeChangedSignal(SessionAttributes.Inventory):Connect(refresh)
	localPlayer:GetAttributeChangedSignal(SessionAttributes.Charges):Connect(refreshCharges)
	refresh()
end

return InventoryController
