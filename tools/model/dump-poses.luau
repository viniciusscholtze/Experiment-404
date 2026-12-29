local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local load = require("../../tests/loader")
local Pose = load("src/shared/Modules/ObserverPose.luau")
local out = {}
local function sample(label, pose, speed, times, before)
	local body = Pose.new()
	local clock = 100
	for _ = 1, 30 do Pose.step(body, { Pose = before or pose, Elapsed = 9, Clock = clock, Speed = speed }, 1 / 30) clock += 1 / 30 end
	local t = 0
	for _, at in times do
		while t < at do t += 1 / 60 clock += 1 / 60 Pose.step(body, { Pose = pose, Elapsed = t, Clock = clock, Speed = speed }, 1 / 60) end
		local frames = Pose.solve(body, true)
		local bones = {}
		for name, f in frames do bones[name] = { f:GetComponents() } end
		local caps = {}
		for _, c in Pose.getCapsules(frames) do table.insert(caps, { c.A.X, c.A.Y, c.A.Z, c.B.X, c.B.Y, c.B.Z, c.Radius }) end
		table.insert(out, { Label = `{label} {at}`, Bones = bones, Capsules = caps, Eye = { Pose.getEye(frames):GetComponents() } })
	end
end
for _, spec in serde.decode("json", process.args[2]) do sample(spec[1], spec[2], spec[3], spec[4], spec[5]) end
local rest = {}
for name, v in Pose.Rest do rest[name] = { v.X, v.Y, v.Z } end
fs.writeFile(process.args[1], serde.encode("json", { Rest = rest, Samples = out }))
