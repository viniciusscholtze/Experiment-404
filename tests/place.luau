-- Verifica o arquivo montado pelo Rojo, sem abrir o Studio.
-- Uso, depois de montar o jogo: lune run tests/place
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Report = require("./report")
local InteractionConfig = require("../src/shared/Configurations/InteractionConfig")
local ItemConfig = require("../src/shared/Configurations/ItemConfig")
local Tags = require("../src/shared/Shared/Tags")
local test, equal = Report.test, Report.equal

local game = roblox.deserializePlace(fs.readFile("build/Experiment404.rbxl"))

local function find(path)
	local parts = string.split(path, "/")
	local current = game:GetService(parts[1])
	for index = 2, #parts do
		current = current:FindFirstChild(parts[index])
		assert(current, `falta {path}`)
	end
	return current
end

test("a hierarquia prevista existe, com os tipos certos", function()
	for path, className in
		{
			["ReplicatedStorage/Shared/RemoteDefinitions"] = "ModuleScript",
			["ReplicatedStorage/Modules/Lifecycle"] = "ModuleScript",
			["ReplicatedStorage/Configurations/GameConfig"] = "ModuleScript",
			["ReplicatedStorage/Remotes"] = "Folder",
			["ReplicatedStorage/Assets"] = "Folder",
			["ReplicatedStorage/SessionState"] = "Configuration",
			["ServerScriptService/Main"] = "Script",
			["ServerScriptService/Core/Network"] = "ModuleScript",
			["ServerScriptService/Services/SessionService"] = "ModuleScript",
			["ServerStorage/MapModules"] = "Folder",
			["ServerStorage/Experiments"] = "Folder",
			["ServerStorage/Weapons"] = "Folder",
			["ServerStorage/Equipment"] = "Folder",
			["ServerStorage/MissionAssets"] = "Folder",
			["StarterPlayer/StarterPlayerScripts/ClientController"] = "LocalScript",
			["StarterPlayer/StarterPlayerScripts/ClientController/Core/Network"] = "ModuleScript",
			["StarterPlayer/StarterCharacterScripts/Health"] = "Script",
			["ServerScriptService/Rules/EnergyModel"] = "ModuleScript",
			["Workspace/Lobby/Spawn"] = "SpawnLocation",
			["Workspace/ActiveMission"] = "Folder",
			["Workspace/DynamicObjects"] = "Folder",
		}
	do
		equal(find(path).ClassName, className)
	end
end)

test("o arquivo principal abre como base e com streaming", function()
	equal(find("ServerScriptService"):GetAttribute("StudioServerRole"), "Lobby")
	equal(game:GetService("Workspace").StreamingEnabled, true)
end)

test("o chat é o atual do Roblox: o antigo não funciona mais", function()
	equal(game:GetService("TextChatService").ChatVersion, roblox.Enum.ChatVersion.TextChatService)
end)

test("a câmera é travada em primeira pessoa", function()
	equal(game:GetService("StarterPlayer").CameraMode, roblox.Enum.CameraMode.LockFirstPerson)
end)

test("toda zona de contaminação é uma peça atravessável com a taxa definida", function()
	local count = 0
	for _, descendant in game:GetService("Workspace"):GetDescendants() do
		if descendant:HasTag(Tags.ContaminationZone) then
			count += 1
			assert(descendant:IsA("BasePart") and not descendant.CanCollide, descendant:GetFullName())
			local rate = descendant:GetAttribute("ContaminationPerSecond")
			assert(type(rate) == "number" and rate ~= 0, descendant:GetFullName())
		end
	end
	equal(count, 2)
end)

test("remotes só nascem do código, e nada de teste entrou no arquivo principal", function()
	equal(#find("ReplicatedStorage/Remotes"):GetChildren(), 0)
	for _, descendant in game:GetDescendants() do
		assert(not string.find(descendant.Name, "Test", 1, true), descendant:GetFullName())
	end
end)

local function tagged(root, tag)
	local found = {}
	for _, descendant in root:GetDescendants() do
		if descendant:HasTag(tag) then
			table.insert(found, descendant)
		end
	end
	return found
end

local function checkInteractable(target)
	local interactionType = target:GetAttribute("InteractionType")
	assert(InteractionConfig.Types[interactionType], `{target:GetFullName()}: tipo {interactionType}`)
	local anchor = target:FindFirstChild("PromptAnchor")
	assert(anchor and anchor:IsA("BasePart"), `{target:GetFullName()}: sem PromptAnchor`)
	if interactionType ~= "Item" then
		assert(target:GetAttribute("Label"), `{target:GetFullName()}: sem Label`)
	end
end

test("todo item tem modelo interativo, e todo modelo tem item", function()
	local models = find("ReplicatedStorage/Assets/Items"):GetChildren()
	local count = 0
	for itemId in ItemConfig do
		count += 1
		local model = find(`ReplicatedStorage/Assets/Items/{itemId}`)
		assert(model:HasTag(Tags.Interactable) and model.PrimaryPart, itemId)
		equal(model:GetAttribute("ItemId"), itemId)
		checkInteractable(model)
	end
	equal(#models, count)
end)

test("todo interativo do mapa está completo, e todo ponto de item aponta para um item", function()
	local map = game:GetService("Workspace")
	assert(#tagged(map, Tags.Interactable) > 0, "nenhum interativo")
	for _, target in tagged(map, Tags.Interactable) do
		checkInteractable(target)
	end
	for _, point in tagged(map, Tags.ItemSpawn) do
		assert(ItemConfig[point:GetAttribute("ItemId")], `{point:GetFullName()}: {point:GetAttribute("ItemId")}`)
	end
end)

test("os corpos das criaturas se mexem: só a raiz colide, e nada está ancorado", function()
	for _, model in find("ServerStorage/Experiments"):GetChildren() do
		assert(find(`ReplicatedStorage/Assets/Creatures/{model.Name}`), model.Name)
		assert(model:FindFirstChildOfClass("Humanoid") and model.PrimaryPart, model.Name)
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				assert(not part.Anchored, `{part:GetFullName()} ancorada`)
				assert(part == model.PrimaryPart or not part.CanCollide, `{part:GetFullName()} colide`)
			end
			-- A solda precisa guardar onde a peça fica em relação à raiz.
			if part:IsA("WeldConstraint") then
				error(`{part:GetFullName()}: use Weld, que guarda o encaixe`)
			elseif part:IsA("Weld") then
				local expected = part.Part0.CFrame:ToObjectSpace(part.Part1.CFrame)
				local actual = part.C0 * part.C1:Inverse()
				assert((expected.Position - actual.Position).Magnitude < 0.01, `{part:GetFullName()} fora do lugar`)
			end
		end
	end
end)

test("a base tem painel de missões, terminal do agente e loja", function()
	local terminals = {}
	for _, target in tagged(game:GetService("Workspace"), Tags.Interactable) do
		terminals[target:GetAttribute("InteractionType")] = true
	end
	assert(terminals.Terminal, "nenhum painel")
	assert(terminals.AgentTerminal, "nenhum terminal do agente")
	assert(terminals.ShopTerminal, "nenhuma loja")
end)

test("toda porta tem folhas que deslizam, e toda porta trancada tem um botão no mesmo canal", function()
	local map = game:GetService("Workspace")
	local channels = {}
	for _, target in tagged(map, Tags.Interactable) do
		if target:GetAttribute("InteractionType") == "Button" then
			channels[target:GetAttribute("Channel")] = true
		end
	end
	for _, door in tagged(map, Tags.Door) do
		local leaves = 0
		for _, child in door:GetChildren() do
			if child.Name == "Leaf" then
				leaves += 1
				assert(child.PrimaryPart and child:GetAttribute("SlideOffset"), door:GetFullName())
			end
		end
		equal(leaves, 2)
		local channel = door:GetAttribute("Channel")
		if door:GetAttribute("Locked") then
			assert(channel and channels[channel], `{door:GetAttribute("Label")}: sem botão`)
		end
	end
end)

test("toda peça do Rastejante segue um osso que existe", function()
	local CrawlerPose = require("./loader")("src/shared/Modules/CrawlerPose.luau")
	local body = CrawlerPose.new()
	CrawlerPose.step(body, { Pose = "Patrolling", Elapsed = 0, Clock = 0, Speed = 0 }, 0)
	local frames = CrawlerPose.solve(body)
	local glowing = 0
	for _, part in find("ReplicatedStorage/Assets/Creatures/Crawler"):GetChildren() do
		assert(frames[part:GetAttribute("Bone")], `{part.Name}: osso {part:GetAttribute("Bone")}`)
		assert(part.Anchored and not part.CanCollide and not part.CanQuery, part.Name)
		glowing += if part:GetAttribute("Glow") then 1 else 0
	end
	assert(glowing > 4, "faltam as fendas acesas")
end)

-- O Studio ignora a propriedade Position em arquivos montados pelo Rojo: sem CFrame, a peça vai
-- parar na origem.
test("as peças do cenário estão ancoradas e cada uma em seu lugar", function()
	local occupied = {}
	for _, descendant in game:GetService("Workspace"):GetDescendants() do
		if descendant:IsA("BasePart") then
			assert(descendant.Anchored, descendant:GetFullName())
			-- Detalhes de um mesmo móvel podem se cruzar; peças sólidas, não.
			local key = tostring(descendant.CFrame)
			if descendant.CanCollide then
				assert(not occupied[key], `{descendant:GetFullName()} está sobre {occupied[key]}`)
				occupied[key] = descendant:GetFullName()
			end
		end
	end
	local floors = 0
	for _, child in find("Workspace/Lobby"):GetChildren() do
		if child.Name == "Floor" then
			floors += 1
			equal(child.CFrame.Position.Y + child.Size.Y / 2, 0)
		end
	end
	equal(floors, 4)
end)

Report.finish()
