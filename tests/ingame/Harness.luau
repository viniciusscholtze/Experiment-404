-- Base dos testes que rodam dentro do jogo. O relatório sai no Output com o prefixo [TESTE].
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local MAX_ATTEMPTS = 3
-- Com quadros mais longos que isto, a física do Roblox passa a andar em câmera lenta.
local SLOW_FRAME_SECONDS = 0.1

local passed, failed = 0, 0

-- Outra janela aberta no PC pode tirar o foco do jogo, o que solta a corrida, ou travar os
-- quadros. Só nesses casos uma falha é repetida; a repetição sempre aparece no relatório.
local focusLosses, slowFrames, frames = 0, 0, 0
UserInputService.WindowFocusReleased:Connect(function()
	focusLosses += 1
end)
RunService.RenderStepped:Connect(function(dt)
	frames += 1
	if dt > SLOW_FRAME_SECONDS then
		slowFrames += 1
	end
end)

local Harness = {}

function Harness.test(name: string, body: () -> ())
	for attempt = 1, MAX_ATTEMPTS do
		local focusBefore, slowBefore = focusLosses, slowFrames
		local startedAt = os.clock()
		local ok, err = pcall(body)
		if ok then
			passed += 1
			print(`[TESTE] ok    {name} ({math.round(os.clock() - startedAt)} s)`)
			return
		end
		local lostFocus, stalled = focusLosses - focusBefore, slowFrames - slowBefore
		if attempt == MAX_ATTEMPTS or lostFocus + stalled == 0 then
			failed += 1
			warn(`[TESTE] FALHA {name}: {err}`)
			return
		end
		print(`[TESTE] repete {name}: {err} (perdas de foco: {lostFocus}, travadas: {stalled})`)
		task.wait(2)
	end
end

function Harness.equal(actual: any, expected: any)
	if actual ~= expected then
		error(`esperado {expected}, obtido {actual}`, 2)
	end
end

--[[
	Como waitUntil, mas o prazo só vence depois de o jogo ter desenhado quadros suficientes. Com
	várias janelas abertas em um PC com pouca memória, uma delas pode ficar segundos parada.
]]
function Harness.waitForFrames(condition: () -> boolean, minFrames: number): boolean
	local startedAt, framesBefore = os.clock(), frames
	while not condition() do
		local seconds = os.clock() - startedAt
		if seconds > 45 or (seconds > 4 and frames - framesBefore > minFrames) then
			return false
		end
		task.wait()
	end
	return true
end

-- Espera o jogo sair do carregamento e rodar: 30 quadros em 4 segundos. Janelas em segundo plano
-- ficam limitadas a cerca de 15 por segundo, então um limite maior pode nunca ser alcançado.
function Harness.waitUntilSmooth()
	repeat
		local before = frames
		task.wait(4)
	until frames - before >= 30
end

function Harness.waitUntil(condition: () -> boolean, timeout: number): boolean
	local deadline = os.clock() + timeout
	while not condition() do
		if os.clock() > deadline then
			return false
		end
		task.wait()
	end
	return true
end

-- Mantém o olhar em um ponto até ser chamada de novo; nil devolve a câmera ao jogador.
local gaze: Vector3? = nil
RunService:BindToRenderStep("HarnessGaze", Enum.RenderPriority.Camera.Value + 1, function()
	local camera = workspace.CurrentCamera
	if gaze then
		camera.CFrame = CFrame.lookAt(camera.CFrame.Position, gaze)
	end
end)

function Harness.lookAt(position: Vector3?)
	gaze = position
end

function Harness.getAnchor(target: Instance): BasePart
	return target:WaitForChild("PromptAnchor", 5) :: BasePart
end

function Harness.getPrompt(target: Instance): ProximityPrompt
	return Harness.getAnchor(target):WaitForChild("InteractionPrompt", 5) :: ProximityPrompt
end

-- Todo objeto interativo do mundo que passa no filtro.
function Harness.findTargets(filter: (Instance) -> boolean): { Instance }
	local found = {}
	for _, target in CollectionService:GetTagged("Interactable") do
		if target:IsDescendantOf(workspace) and filter(target) then
			table.insert(found, target)
		end
	end
	return found
end

local shownPrompt: ProximityPrompt? = nil
ProximityPromptService.PromptShown:Connect(function(prompt)
	shownPrompt = prompt
end)
ProximityPromptService.PromptHidden:Connect(function(prompt)
	if shownPrompt == prompt then
		shownPrompt = nil
	end
end)

function Harness.isShown(prompt: ProximityPrompt): boolean
	return shownPrompt == prompt
end

-- Olha para o alvo e espera o aviso dele aparecer.
function Harness.focus(target: Instance): ProximityPrompt
	local anchor = Harness.getAnchor(target)
	Harness.lookAt(anchor.Position)
	local prompt = Harness.getPrompt(target)
	local framesBefore = frames
	local isVisible = Harness.waitForFrames(function()
		return shownPrompt == prompt
	end, 90)
	if not isVisible then
		local eye = workspace.CurrentCamera.CFrame
		local onScreen = select(2, workspace.CurrentCamera:WorldToViewportPoint(anchor.Position))
		error(
			`o aviso de {target.Name} não apareceu; visível: {shownPrompt and shownPrompt.ObjectText}, `
				.. `alcance {prompt.MaxActivationDistance}, câmera a {(eye.Position - anchor.Position).Magnitude}, `
				.. `na tela: {onScreen}, no mundo: {target:IsDescendantOf(workspace)}, quadros: {frames - framesBefore}`
		)
	end
	return prompt
end

-- Como segurar a tecla pelo tempo do aviso, ou pelo tempo dado.
function Harness.trigger(prompt: ProximityPrompt, seconds: number?)
	prompt:InputHoldBegin()
	local hold = seconds or (if prompt.HoldDuration > 0 then prompt.HoldDuration + 0.3 else 0)
	if hold > 0 then
		task.wait(hold)
	end
	prompt:InputHoldEnd()
end

function Harness.hasText(root: Instance, text: string): boolean
	for _, descendant in root:GetDescendants() do
		if (descendant:IsA("TextLabel") or descendant:IsA("TextButton")) and string.find(descendant.Text, text, 1, true) then
			return true
		end
	end
	return false
end

-- Nenhum texto cortado e nada para fora do painel.
function Harness.checkLayout(gui: Instance, name: string)
	local body = gui:FindFirstChild("Body", true) :: Frame
	local bottom, right = body.AbsolutePosition.Y + body.AbsoluteSize.Y, body.AbsolutePosition.X + body.AbsoluteSize.X
	for _, descendant in body:GetDescendants() do
		if (descendant:IsA("TextLabel") or descendant:IsA("TextButton")) and descendant.Text ~= "" then
			assert(descendant.TextFits, `{name}: "{descendant.Text}" não cabe`)
			local farX = descendant.AbsolutePosition.X + descendant.AbsoluteSize.X
			local farY = descendant.AbsolutePosition.Y + descendant.AbsoluteSize.Y
			assert(farY <= bottom + 4, `{name}: "{descendant.Text}" passa {math.round(farY - bottom)} px do fim`)
			assert(farX <= right + 4, `{name}: "{descendant.Text}" passa {math.round(farX - right)} px do lado`)
		end
	end
end

function Harness.summary(): string
	return `fim: {passed} passaram, {failed} falharam`
end

return Harness
