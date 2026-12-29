-- Lado do cliente do teste com vários jogadores: cumpre as ordens de MultiTest.
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local Players = game:GetService("Players")
local clientController = script.Parent.Parent:WaitForChild("ClientController")
local Harness = require(script.Parent:WaitForChild("Harness"))
local Network = require(clientController:WaitForChild("Core"):WaitForChild("Network"))
local Session = require(clientController.Core:WaitForChild("Session"))

local function findTarget(name)
	local best, bestDistance = nil, math.huge
	local root = Players.LocalPlayer.Character.HumanoidRootPart
	for _, target in
		Harness.findTargets(function(target)
			return (target:GetAttribute("ItemId") or target:GetAttribute("Kind") or target:GetAttribute("Label")) == name
		end)
	do
		local distance = (Harness.getAnchor(target).Position - root.Position).Magnitude
		if distance < bestDistance then
			best, bestDistance = target, distance
		end
	end
	return assert(best, `{name} não encontrado`)
end

local prompt
local playerGui = Players.LocalPlayer.PlayerGui
local ORDERS = {
	-- Segura o socorro do colega com este nome.
	revive = function(name)
		local target = Players:FindFirstChild(name).Character:WaitForChild("ReviveTarget", 10)
		Harness.trigger(Harness.focus(target))
	end,
	look = function(position)
		Harness.lookAt(position)
	end,
	useItem = function(slot)
		Network.fire("UseItem", slot)
	end,
	fire = function()
		Network.fire("FireWeapon", workspace.CurrentCamera.CFrame.LookVector)
	end,
	-- Estado de vida de um jogador como este cliente o vê.
	life = function(expected)
		return Harness.waitForFrames(function()
			return Players:FindFirstChild(expected.Name):GetAttribute("LifeState") == expected.State
		end, 90)
	end,
	-- A classe de um jogador como este cliente a vê.
	class = function(expected)
		return Harness.waitForFrames(function()
			local other = Players:FindFirstChild(expected.Name)
			return other:GetAttribute("Class") == expected.Class and other:GetAttribute("ClassLevel") == expected.Level
		end, 90)
	end,
	-- Há marcas de uma habilidade na tela?
	reveals = function(isExpected)
		return Harness.waitForFrames(function()
			return (playerGui:FindFirstChild("Reveal") ~= nil) == isExpected
		end, 60)
	end,
	-- O corpo do jogador aparece deitado (ou de pé) neste cliente?
	lying = function(expected)
		local character = Players:FindFirstChild(expected.Name).Character
		local height = 0
		local isRight = Harness.waitForFrames(function()
			height = character.Head.Position.Y - character.HumanoidRootPart.Position.Y
			return (height < -1) == expected.IsLying and (height > 0.5) == not expected.IsLying
		end, 90)
		return if isRight then "true" else `cabeça a {height}`
	end,
	gui = function(expected)
		return Harness.waitForFrames(function()
			return playerGui[expected.Name].Enabled == expected.Enabled
		end, 90)
	end,
	-- O marcador sobre um derrubado, e a linha dele na lista da equipe.
	marker = function(isExpected)
		return Harness.waitForFrames(function()
			return (playerGui:FindFirstChild("DownedMarker") ~= nil) == isExpected
		end, 90)
	end,
	teamText = function(text)
		return Harness.waitForFrames(function()
			for _, descendant in playerGui.TeamHUD:GetDescendants() do
				if descendant:IsA("TextLabel") and descendant.Visible and string.find(descendant.Text, text, 1, true) then
					return true
				end
			end
			return false
		end, 90)
	end,
	message = function(text)
		return Harness.waitForFrames(function()
			return string.find(playerGui.Notifications.Message.Text, text, 1, true) ~= nil
		end, 90)
	end,
	-- A câmera segue o personagem deste jogador?
	watching = function(name)
		return Harness.waitForFrames(function()
			local subject = workspace.CurrentCamera.CameraSubject
			local character = Players:FindFirstChild(name).Character
			return character ~= nil and subject == character:FindFirstChildOfClass("Humanoid")
				and (workspace.CurrentCamera.CFrame.Position - character.HumanoidRootPart.Position).Magnitude < 16
		end, 90)
	end,
	isFirstPerson = function()
		return Harness.waitForFrames(function()
			local character = Players.LocalPlayer.Character
			local head = character and character:FindFirstChild("Head")
			return head ~= nil and (workspace.CurrentCamera.CFrame.Position - head.Position).Magnitude < 2.5
		end, 90)
	end,
	resultsText = function(text)
		return Harness.waitForFrames(function()
			for _, descendant in playerGui.Results:GetDescendants() do
				if playerGui.Results.Enabled and descendant:IsA("TextLabel") and string.find(descendant.Text, text, 1, true) then
					return true
				end
			end
			return false
		end, 90)
	end,
	focus = function(name)
		prompt = Harness.focus(findTarget(name))
	end,
	trigger = function(at)
		while workspace:GetServerTimeNow() < at do
			task.wait()
		end
		Harness.trigger(prompt)
	end,
	drop = function(slot)
		Network.fire("DropItem", slot)
	end,
	send = function(remote)
		Network.fire(remote)
	end,
	join = function(partyId)
		Network.fire("JoinParty", partyId)
	end,
	ready = function(isReady)
		Network.fire("SetReady", isReady)
	end,
	objectives = function(expected)
		return Harness.waitForFrames(function()
			return #game:GetService("ReplicatedStorage").Objectives:GetChildren() == expected
		end, 90)
	end,
	-- Estado de uma porta como este cliente a vê.
	openDoor = function(name)
		local door = findTarget(name)
		local leaf = door:FindFirstChild("Leaf")
		local offset = leaf:GetAttribute("SlideOffset").Magnitude
		return Harness.waitForFrames(function()
			local shift = (leaf:GetPivot().Position - leaf:GetAttribute("ClosedPivot").Position).Magnitude
			return door:GetAttribute("Open") == true and math.abs(shift - offset) < 0.05
		end, 90)
	end,
	items = function(expected)
		return Harness.waitForFrames(function()
			return #workspace.DynamicObjects:GetChildren() == expected
		end, 90)
	end,
	slots = function(expected)
		return Harness.waitForFrames(function()
			return Players:FindFirstChild(expected.Name):GetAttribute("Inventory") == expected.Inventory
		end, 90)
	end,
}

Session.waitForServer()
-- A tela inicial cobre a base e prende os controles.
task.delay(3, function()
	require(clientController.Controllers.TitleController).close()
end)
Network.on("TestOrder", function(id, name, argument)
	local ok, result = pcall(ORDERS[name], argument)
	Network.fire("TestReply", id, ok, string.sub(tostring(result), 1, 400))
end)
Harness.waitUntilSmooth()
Network.fire("TestReply", 0, true, "")
