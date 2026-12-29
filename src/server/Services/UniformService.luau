--!strict
--[[
	O uniforme da A.R.C. sobre o avatar de cada jogador. Tira roupas e enfeites do corpo, deixa rosto,
	cabelo e chapéu, tinge o corpo e solda colete, ombreiras, mochila e proteções, medidos por cada parte
	do corpo: servem em avatares de qualquer tamanho. A cor e o número diferenciam os colegas; o tecido é o
	uniforme que cada um escolheu na loja.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AgentConfig = require(ReplicatedStorage.Configurations.AgentConfig)
local AgentNumbers = require(ServerScriptService.Rules.AgentNumbers)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)

local FOLDER_NAME = "Uniform"
local LABEL_FONT = Font.fromEnum(Enum.Font.RobotoMono)

-- O que o jogador escolheu para o rosto continua: é como os amigos o reconhecem.
local KEPT_ACCESSORIES = {
	[Enum.AccessoryType.Hat] = true,
	[Enum.AccessoryType.Hair] = true,
	[Enum.AccessoryType.Face] = true,
	[Enum.AccessoryType.Eyebrow] = true,
	[Enum.AccessoryType.Eyelash] = true,
}
-- Enfeites antigos não dizem o tipo; o encaixe mostra onde ficam.
local KEPT_ATTACHMENTS = { "HatAttachment", "HairAttachment", "FaceFrontAttachment", "FaceCenterAttachment" }

type Tone = "Accent" | "Armor" | "Plate" | "Suit"

type Piece = {
	-- Parte do corpo que a sustenta.
	Part: string,
	-- Tamanho e posição, em relação ao tamanho da parte. Nos membros, o Y segue o osso.
	Size: Vector3,
	Offset: Vector3,
	-- Accent é a cor do agente.
	Tone: Tone,
	Material: Enum.Material?,
	-- Texto e face em que aparece; "#" é o número do agente.
	Text: string?,
	Face: Enum.NormalId?,
}

local TORSO, HIPS = "UpperTorso", "LowerTorso"

local function piece(part: string, size: Vector3, offset: Vector3, tone: Tone, extra: { [string]: any }?): Piece
	local built = { Part = part, Size = size, Offset = offset, Tone = tone } :: any
	for name, value in extra or {} :: { [string]: any } do
		built[name] = value
	end
	return built
end

local PIECES: { Piece } = {
	-- Colete: corpo, placas da frente e das costas, alças e bolsos.
	piece(TORSO, Vector3.new(0.9, 0.62, 1.1), Vector3.new(0, -0.04, 0), "Armor"),
	piece(TORSO, Vector3.new(0.68, 0.4, 0.14), Vector3.new(0, 0.1, -0.58), "Plate", { Text = "A.R.C.", Face = Enum.NormalId.Front }),
	piece(TORSO, Vector3.new(0.68, 0.05, 0.16), Vector3.new(0, -0.13, -0.585), "Accent"),
	piece(TORSO, Vector3.new(0.18, 0.17, 0.2), Vector3.new(-0.25, -0.26, -0.6), "Plate"),
	piece(TORSO, Vector3.new(0.18, 0.17, 0.2), Vector3.new(0, -0.26, -0.6), "Plate"),
	piece(TORSO, Vector3.new(0.18, 0.17, 0.2), Vector3.new(0.25, -0.26, -0.6), "Plate"),
	piece(TORSO, Vector3.new(0.13, 0.32, 1.08), Vector3.new(-0.27, 0.36, 0), "Armor"),
	piece(TORSO, Vector3.new(0.13, 0.32, 1.08), Vector3.new(0.27, 0.36, 0), "Armor"),
	-- Mochila, com o número e uma tira que se vê no escuro.
	piece(TORSO, Vector3.new(0.6, 0.62, 0.36), Vector3.new(0, 0.05, 0.72), "Plate"),
	piece(TORSO, Vector3.new(0.5, 0.4, 0.06), Vector3.new(0, 0, 0.92), "Armor", { Text = "#", Face = Enum.NormalId.Back }),
	piece(TORSO, Vector3.new(0.5, 0.045, 0.06), Vector3.new(0, 0.26, 0.9), "Accent", { Material = Enum.Material.Neon }),
	piece(TORSO, Vector3.new(0.12, 0.34, 0.26), Vector3.new(-0.36, -0.04, 0.7), "Accent"),
	-- Cinto.
	piece(HIPS, Vector3.new(1.02, 0.4, 1.08), Vector3.new(0, 0.14, 0), "Armor"),
	piece(HIPS, Vector3.new(0.18, 0.46, 0.2), Vector3.new(0.36, 0, -0.52), "Plate"),
	piece(HIPS, Vector3.new(0.18, 0.46, 0.2), Vector3.new(-0.36, 0, -0.52), "Plate"),
}
for _, side in { "Left", "Right" } do
	for _, limb in
		{
			piece("UpperArm", Vector3.new(1.06, 0.32, 1.1), Vector3.new(0, 0.28, 0), "Accent"),
			piece("UpperArm", Vector3.new(1.1, 0.07, 1.14), Vector3.new(0, 0.08, 0), "Armor"),
			piece("LowerArm", Vector3.new(1.12, 0.34, 1.12), Vector3.new(0, 0.05, 0), "Plate"),
			piece("LowerArm", Vector3.new(1.16, 0.1, 1.16), Vector3.new(0, -0.24, 0), "Accent"),
			piece("LowerLeg", Vector3.new(1.08, 0.46, 1.08), Vector3.new(0, -0.2, 0), "Armor"),
			piece("LowerLeg", Vector3.new(0.78, 0.26, 0.24), Vector3.new(0, 0.34, -0.5), "Plate"),
			piece("UpperLeg", Vector3.new(1.06, 0.1, 1.06), Vector3.new(0, 0.12, 0), "Armor"),
		}
	do
		limb.Part = side .. limb.Part
		table.insert(PIECES, limb)
	end
end

-- As juntas que ficam nas pontas de cada membro.
local LIMB_ENDS: { [string]: { string } } = {
	UpperArm = { "ShoulderRigAttachment", "ElbowRigAttachment" },
	LowerArm = { "ElbowRigAttachment", "WristRigAttachment" },
	UpperLeg = { "HipRigAttachment", "KneeRigAttachment" },
	LowerLeg = { "KneeRigAttachment", "AnkleRigAttachment" },
}

local UniformService = {}

local numbers = AgentNumbers.new()

local function isKept(accessory: Accessory): boolean
	if accessory.AccessoryType ~= Enum.AccessoryType.Unknown then
		return KEPT_ACCESSORIES[accessory.AccessoryType] == true
	end
	local handle = accessory:FindFirstChild("Handle")
	for _, name in KEPT_ATTACHMENTS do
		if handle and handle:FindFirstChild(name) then
			return true
		end
	end
	return false
end

local function isStreetwear(child: Instance): boolean
	return child:IsA("Clothing")
		or child:IsA("ShirtGraphic")
		or (child:IsA("Accessory") and not isKept(child))
end

local function paint(part: BasePart, color: Color3, isFabric: boolean)
	part.Color = color
	-- Com material plástico, o Roblox pinta o corpo todo de uma cor só e ignora a de cada parte.
	part.Material = if isFabric then Enum.Material.Leather else Enum.Material.Rubber
	if part:IsA("MeshPart") then
		part.TextureID = ""
	end
	local surface = part:FindFirstChildOfClass("SurfaceAppearance")
	if surface then
		surface:Destroy()
	end
end

-- O tom do uniforme em cada parte do corpo; nil na cabeça.
local function getBodyTone(name: string): ("Glove" | "Armor" | "Suit")?
	if string.find(name, "Hand") then
		return "Glove"
	elseif string.find(name, "Foot") then
		return "Armor"
	elseif string.find(name, "Torso") or string.find(name, "Arm") or string.find(name, "Leg") then
		return "Suit"
	end
	return nil
end

local function addText(part: BasePart, face: Enum.NormalId, text: string, color: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Label"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.LightInfluence = 0.6
	gui.MaxDistance = 90
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = LABEL_FONT
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	if face == Enum.NormalId.Front then
		label.Position, label.Size = UDim2.fromScale(0.08, 0.2), UDim2.fromScale(0.84, 0.6)
	else
		label.Position, label.Size = UDim2.fromScale(0.05, 0.02), UDim2.fromScale(0.9, 0.96)
	end
	label.Parent = gui
	gui.Parent = part
end

-- As juntas de cima e de baixo de um membro, no quadro da própria parte.
local function getEnds(character: Model, side: string, limb: string): (Vector3?, Vector3?)
	local ends = LIMB_ENDS[limb]
	local body = character:FindFirstChild(side .. limb)
	local top = body and body:FindFirstChild(side .. ends[1])
	local bottom = body and body:FindFirstChild(side .. ends[2])
	if top and bottom and top:IsA("Attachment") and bottom:IsA("Attachment") then
		return top.Position, bottom.Position
	end
	return nil, nil
end

--[[
	O quadro e as medidas de uma parte do corpo. Em muitos avatares o braço é modelado inclinado, e o
	tamanho da peça não diz nem a direção nem a grossura dele: vale a linha entre as juntas. No avatar
	padrão, porém, a junta do ombro fica fora do braço; a direção dele sai então do antebraço.
]]
local function measure(character: Model, body: BasePart): (CFrame, Vector3)
	local side, limb = string.match(body.Name, "^(%u%l+)(%u%l+%u%l+)$")
	if not (side and limb and LIMB_ENDS[limb]) then
		return CFrame.identity, body.Size
	end
	local top, bottom = getEnds(character, side, limb)
	local axisTop, axisBottom = getEnds(character, side, if limb == "UpperArm" then "LowerArm" else limb)
	if not (top and bottom and axisTop and axisBottom) or (axisTop - axisBottom).Magnitude < 0.1 then
		return CFrame.identity, body.Size
	end
	local up = (axisTop - axisBottom).Unit
	local length = (top - bottom):Dot(up)
	local right = up:Cross(Vector3.zAxis).Unit
	local thickness = math.min(body.Size.X, body.Size.Z)
	return CFrame.fromMatrix(bottom + up * length / 2, right, up),
		Vector3.new(thickness, math.max(length, body.Size.Y * 0.7), thickness)
end

local function addPiece(character: Model, folder: Folder, body: BasePart, piece: Piece, number: number, suit: AgentConfig.Suit)
	local accent = AgentConfig.getColor(number)
	local frame, size = measure(character, body)
	local place = frame * CFrame.new(size * piece.Offset)
	local part = Instance.new("Part")
	part.Name = piece.Part
	part.Size = size * piece.Size
	part.CFrame = body.CFrame * place
	part.Color = if piece.Tone == "Accent" then accent else (suit :: any)[piece.Tone]
	part.Material = piece.Material or Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	-- A sombra do corpo basta.
	part.CastShadow = false
	part.Massless = true
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1 = body, part
	weld.C0 = place
	weld.Parent = part
	if piece.Text and piece.Face then
		addText(part, piece.Face, if piece.Text == "#" then string.format("%02d", number) else piece.Text, accent)
	end
	part.Parent = folder
end

-- Veste um personagem. Pode ser chamado de novo: troca o uniforme anterior. Sem suitId, o padrão.
function UniformService.dress(character: Model, number: number, suitId: string?)
	local suit = AgentConfig.getSuit(suitId)
	local previous = character:FindFirstChild(FOLDER_NAME)
	if previous then
		previous:Destroy()
	end
	for _, child in character:GetChildren() do
		if isStreetwear(child) or child:IsA("BodyColors") then
			child:Destroy()
		elseif child:IsA("BasePart") then
			local tone = getBodyTone(child.Name)
			if tone then
				paint(child, (suit :: any)[tone], tone == "Suit")
			end
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	for _, piece in PIECES do
		local body = character:FindFirstChild(piece.Part)
		if body and body:IsA("BasePart") then
			addPiece(character, folder, body, piece, number, suit)
		end
	end
	folder.Parent = character
end

local function dressAs(player: Player, character: Model)
	UniformService.dress(
		character,
		player:GetAttribute(SessionAttributes.AgentNumber) :: number,
		player:GetAttribute(SessionAttributes.Suit) :: string?
	)
end

local function onCharacterAdded(player: Player, character: Model)
	-- Uma peça de roupa pode chegar depois do corpo.
	character.ChildAdded:Connect(function(child)
		if isStreetwear(child) then
			-- O motor não aceita retirar um objeto no instante em que ele entra.
			task.defer(child.Destroy, child)
		end
	end)
	dressAs(player, character)
end

local function onPlayerAdded(player: Player)
	if player:GetAttribute(SessionAttributes.AgentNumber) then
		return
	end
	player:SetAttribute(SessionAttributes.AgentNumber, AgentNumbers.take(numbers, player.UserId))
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	-- A aparência troca as partes do corpo e desfaz as soldas: veste de novo.
	player.CharacterAppearanceLoaded:Connect(function(character)
		dressAs(player, character)
	end)
	-- Trocou na loja, ou o progresso terminou de carregar com o personagem já em campo.
	player:GetAttributeChangedSignal(SessionAttributes.Suit):Connect(function()
		if player.Character then
			dressAs(player, player.Character)
		end
	end)
	if player.Character then
		onCharacterAdded(player, player.Character)
	end
end

function UniformService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		AgentNumbers.release(numbers, player.UserId)
	end)
end

return UniformService
