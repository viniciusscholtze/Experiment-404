-- Posturas das criaturas, quadro a quadro. Uso, na raiz do projeto: lune run tests/poses
local load = require("./loader")
local Report = require("./report")
local test, equal = Report.test, Report.equal

local CombatRules = load("src/server/Rules/CombatRules.luau")
local CrawlerPose = load("src/shared/Modules/CrawlerPose.luau")
local CreatureRigs = load("src/shared/Modules/CreatureRigs.luau")
local ExperimentConfig = load("src/shared/Configurations/ExperimentConfig.luau")
local ObserverPose = load("src/shared/Modules/ObserverPose.luau")

do
	local Vector3 = require("@lune/roblox").Vector3
	local POSES = {
		"Sleeping", "Patrolling", "Returning", "Investigating", "Suspicious", "Searching", "Chasing",
		"Attacking", "Stunned", "Down", "Rising",
	}
	-- Leva o corpo pela postura, a 60 quadros por segundo, e entrega cada quadro.
	local function play(pose, speed, seconds, visit, body, every)
		body = body or ObserverPose.new()
		for index = 0, math.floor(seconds * 60) do
			ObserverPose.step(body, { Pose = pose, Elapsed = index / 60, Clock = 1.7e9 + index / 60, Speed = speed }, 1 / 60)
			-- Com every, entrega só um quadro a cada tantos.
			if not every or index % every == 0 then
				visit(ObserverPose.solve(body), index)
			end
		end
		return body
	end
	local function eachPose(visit)
		for _, pose in POSES do
			for _, speed in { 0, 9, 19, 23 } do
				play(pose, speed, 2, function(frames)
					visit(frames, `{pose} a {speed}`)
				end, nil, 3)
			end
		end
	end

	test("Observador: em toda postura, os ossos mantêm o comprimento e nenhum valor é inválido", function()
		local links = { { "UpperArm", "Elbow" }, { "ForeArm", "Hand" }, { "Thigh", "Knee" }, { "Shin", "Foot" } }
		eachPose(function(frames, label)
			for name, frame in frames do
				for _, value in { frame:GetComponents() } do
					assert(value == value and math.abs(value) < 20, `{label}: {name}`)
				end
			end
			for _, side in { "Left", "Right" } do
				for _, link in links do
					local from, to = side .. link[1], side .. link[2]
					local rest = (ObserverPose.Rest[to] - ObserverPose.Rest[from]).Magnitude
					local length = (frames[to].Position - frames[from].Position).Magnitude
					assert(math.abs(length - rest) < 0.01, `{label}: {from} mede {length}, e não {rest}`)
				end
			end
		end)
	end)

	test("Observador: passa pelas portas, fica sobre o chão e não atravessa o próprio lugar", function()
		eachPose(function(frames, label)
			local head = frames.Head * Vector3.new(0, 0.85, -0.1)
			assert(head.Y < 8, `{label}: cabeça a {head.Y}`)
			for name, frame in frames do
				assert(frame.Position.Y > -0.35, `{label}: {name} a {frame.Position.Y}`)
			end
			local eye = ObserverPose.getEye(frames).Position
			assert(math.abs(eye.X) < 1.6 and eye.Z < 0 and eye.Z > -4, `{label}: olho em {eye}`)
		end)
	end)

	test("Observador: ao andar, o pé apoiado acompanha o chão, sem escorregar", function()
		for _, speed in { 9, 14, 19, 23 } do
			local previous, slip, count = nil, 0, 0
			play("Chasing", speed, 3, function(frames, index)
				local foot = frames.LeftToes.Position
				-- Apoiado: dedos rentes ao chão nos dois quadros.
				if index > 60 and previous and foot.Y < 0.1 and previous.Y < 0.1 then
					slip += math.abs((foot.Z - previous.Z) * 60 - speed)
					count += 1
				end
				previous = foot
			end)
			assert(count > 10, `a {speed}, o pé quase não toca o chão: {count}`)
			assert(slip / count < speed * 0.15, `a {speed}, escorrega {slip / count} studs por segundo`)
		end
	end)

	test("Observador: mudar de postura não faz o corpo saltar", function()
		for _, from in POSES do
			for _, to in POSES do
				local previous = nil
				local body = play(from, 0, 0.6, function(frames)
					previous = frames
				end, nil, 36)
				play(to, 0, 0.7, function(frames)
					for _, name in { "Pelvis", "Chest", "Head", "LeftHand", "RightHand", "LeftKnee", "RightKnee" } do
						local jump = (frames[name].Position - previous[name].Position).Magnitude
						assert(jump < 1.7, `de {from} para {to}: {name} salta {jump}`)
					end
					previous = frames
				end, body)
			end
		end
	end)

	test("Observador: servidor e cliente, em ritmos diferentes, põem o olho no mesmo lugar", function()
		for _, pose in POSES do
			local slow, fast = ObserverPose.new(), ObserverPose.new()
			local function advance(body, rate)
				for index = 1, 2 * rate do
					local at = index / rate
					ObserverPose.step(body, { Pose = pose, Elapsed = at, Clock = 1.7e9 + at, Speed = 0 }, 1 / rate)
				end
				return ObserverPose.getEye(ObserverPose.solve(body)).Position
			end
			local apart = (advance(slow, 5) - advance(fast, 60)).Magnitude
			assert(apart < 0.15, `{pose}: {apart}`)
		end
	end)

	test("Observador: o olho fica exposto de frente e coberto por trás", function()
		for _, pose in { "Patrolling", "Suspicious", "Searching", "Chasing", "Investigating" } do
			local seen, total = 0, 0
			play(pose, 0, 3, function(frames)
				local eye = ObserverPose.getEye(frames)
				local body = { Capsules = ObserverPose.getCapsules(frames), WeakSpot = eye.Position, WeakRadius = 0.55 }
				local front = eye * Vector3.new(0, 0, -25)
				local hit = CombatRules.trace(front, (eye.Position - front).Unit, 100, body)
				total += 1
				seen += if hit and hit.IsWeakSpot then 1 else 0
				local back = eye * Vector3.new(0, 0, 25)
				local behind = CombatRules.trace(back, (eye.Position - back).Unit, 100, body)
				assert(behind and not behind.IsWeakSpot, `{pose}: atingido por trás`)
			end)
			assert(seen / total > 0.9, `{pose}: exposto em {seen} de {total} quadros`)
		end
	end)
end

do
	local roblox = require("@lune/roblox")
	local Vector3, CFrame = roblox.Vector3, roblox.CFrame
	local POSES = {
		"Sleeping", "Patrolling", "Returning", "Investigating", "Suspicious", "Searching", "Chasing", "Attacking",
		"Dazzled", "Fleeing", "Stunned", "Down", "Rising", "Entering", "Emerging",
	}
	local UPPER, LOWER = CrawlerPose.LegLengths[1], CrawlerPose.LegLengths[2]
	local function play(pose, speed, seconds, visit, body, every)
		body = body or CrawlerPose.new()
		for index = 0, math.floor(seconds * 60) do
			CrawlerPose.step(body, { Pose = pose, Elapsed = index / 60, Clock = 1.7e9 + index / 60, Speed = speed }, 1 / 60)
			if not every or index % every == 0 then
				visit(CrawlerPose.solve(body), index)
			end
		end
		return body
	end
	local function getToe(frames, index)
		return frames[`Leg{index}Lower`] * Vector3.new(0, 0, -LOWER)
	end

	test("toda criatura tem um cálculo de postura completo", function()
		for name, profile in ExperimentConfig.Experiments do
			local rig = CreatureRigs[profile.Model]
			assert(rig, name)
			for _, method in { "new", "step", "flinch", "solve", "getEye", "getCapsules" } do
				equal(type(rig[method]), "function")
			end
		end
	end)

	test("Rastejante: em toda postura, as pernas mantêm o comprimento e nada sai do lugar", function()
		for _, pose in POSES do
			for _, speed in { 0, 11, 22 } do
				play(pose, speed, 1.5, function(frames)
					for name, frame in frames do
						for _, value in { frame:GetComponents() } do
							assert(value == value and math.abs(value) < 12, `{pose} a {speed}: {name}`)
						end
						assert(frame.Position.Y > 0 and frame.Position.Y < 5, `{pose} a {speed}: {name} a {frame.Position.Y}`)
					end
					for index = 1, 6 do
						local length = (frames[`Leg{index}Lower`].Position - frames[`Leg{index}Upper`].Position).Magnitude
						assert(math.abs(length - UPPER) < 0.01, `{pose}: perna {index} mede {length}`)
						local toe = getToe(frames, index)
						assert(toe.Y > -0.35, `{pose} a {speed}: pata {index} a {toe.Y}`)
						-- Caído ou se levantando, ele não passa por portas.
						local isMoving = pose ~= "Down" and pose ~= "Rising"
						assert(not isMoving or math.abs(toe.X) < 3, `{pose} a {speed}: pata {index} não cabe na porta: {toe.X}`)
					end
				end, nil, 4)
			end
		end
	end)

	test("Rastejante: ao correr, a pata apoiada acompanha o chão, sem escorregar", function()
		for _, speed in { 11, 17, 22 } do
			local previous, slip, count = nil, 0, 0
			play("Chasing", speed, 3, function(frames, index)
				local toe = getToe(frames, 3)
				if index > 60 and previous and toe.Y < 0.08 and previous.Y < 0.08 then
					slip += math.abs((toe.Z - previous.Z) * 60 - speed)
					count += 1
				end
				previous = toe
			end)
			assert(count > 10, `a {speed}, a pata quase não toca o chão: {count}`)
			assert(slip / count < speed * 0.2, `a {speed}, escorrega {slip / count} studs por segundo`)
		end
	end)

	test("Rastejante: mudar de postura não faz o corpo saltar", function()
		for _, from in POSES do
			for _, to in POSES do
				local previous = nil
				local body = play(from, 0, 0.6, function(frames)
					previous = frames
				end, nil, 36)
				play(to, 0, 0.5, function(frames)
					for _, name in { "Chest", "Head", "Abdomen", "Leg1Lower", "Leg6Lower" } do
						local jump = (frames[name].Position - previous[name].Position).Magnitude
						assert(jump < 1.9, `de {from} para {to}: {name} salta {jump}`)
					end
					previous = frames
				end, body)
			end
		end
	end)

	test("Rastejante: servidor e cliente, em ritmos diferentes, põem a boca no mesmo lugar", function()
		for _, pose in POSES do
			local function advance(rate)
				local body = CrawlerPose.new()
				for index = 1, 2 * rate do
					local at = index / rate
					CrawlerPose.step(body, { Pose = pose, Elapsed = at, Clock = 1.7e9 + at, Speed = 0 }, 1 / rate)
				end
				return CrawlerPose.getEye(CrawlerPose.solve(body)).Position
			end
			local apart = (advance(5) - advance(60)).Magnitude
			assert(apart < 0.15, `{pose}: {apart}`)
		end
	end)

	test("Rastejante: a boca fica exposta de frente e coberta por trás", function()
		local radius = ExperimentConfig.Experiments.Crawler.WeakRadius
		for _, pose in { "Patrolling", "Suspicious", "Chasing", "Investigating" } do
			local seen, total = 0, 0
			play(pose, 0, 3, function(frames)
				local mouth = CrawlerPose.getEye(frames)
				local body = { Capsules = CrawlerPose.getCapsules(frames), WeakSpot = mouth.Position, WeakRadius = radius }
				local front = mouth * Vector3.new(0, 0, -20)
				local hit = CombatRules.trace(front, (mouth.Position - front).Unit, 100, body)
				total += 1
				seen += if hit and hit.IsWeakSpot then 1 else 0
				local back = mouth * Vector3.new(0, 0, 20)
				local behind = CombatRules.trace(back, (mouth.Position - back).Unit, 100, body)
				assert(behind and not behind.IsWeakSpot, `{pose}: atingido por trás`)
			end, nil, 6)
			assert(seen / total > 0.9, `{pose}: exposta em {seen} de {total} quadros`)
		end
	end)

	test("Rastejante: quem está de pé acerta a boca quando ele caça, encara ou está atordoado", function()
		local radius = ExperimentConfig.Experiments.Crawler.WeakRadius
		for _, pose in { "Chasing", "Suspicious", "Stunned" } do
			for _, distance in { 5, 10, 25 } do
				local seen, total = 0, 0
				play(pose, 0, 3, function(frames, index)
					if index < 40 then
						return
					end
					local mouth = CrawlerPose.getEye(frames).Position
					local eye = Vector3.new(0, 4.5, -distance - 2)
					local body = { Capsules = CrawlerPose.getCapsules(frames), WeakSpot = mouth, WeakRadius = radius }
					local hit = CombatRules.trace(eye, (mouth - eye).Unit, 100, body)
					total += 1
					seen += if hit and hit.IsWeakSpot then 1 else 0
				end, nil, 5)
				assert(seen / total > 0.8, `{pose} a {distance}: {seen} de {total} quadros`)
			end
		end
	end)

	test("Rastejante: entra de cabeça no duto e sai de frente, terminando onde o servidor o põe", function()
		local duct = CFrame.new(10, 0, 5) * CFrame.Angles(0, 1, 0)
		local front = duct * CFrame.new(0, 0, -CrawlerPose.DUCT_FRONT)
		local function at(pose, elapsed)
			return CrawlerPose.getDuctFloor(duct, pose, elapsed)
		end
		assert((at("Entering", 0).Position - front.Position).Magnitude < 0.01, "não começa na frente")
		assert(at("Entering", 0).LookVector:Dot(duct.LookVector) < -0.99, "não entra de cabeça")
		assert((at("Emerging", 9).Position - front.Position).Magnitude < 0.01, "não termina na frente")
		assert(at("Emerging", 9).LookVector:Dot(duct.LookVector) > 0.99, "não sai de frente")
		-- Escondido, o corpo inteiro está atrás da parede.
		assert(duct:PointToObjectSpace(at("Rattling", 0).Position).Z > 3, "aparece antes da hora")
	end)
end

Report.finish()
