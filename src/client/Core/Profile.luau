--!strict
-- O progresso do próprio jogador, como o servidor o enviou pela última vez.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Network = require(script.Parent.Network)
local Signal = require(ReplicatedStorage.Modules.Signal)

export type Snapshot = {
	XP: number,
	Credits: number,
	ResearchData: number,
	Classes: { [string]: number },
	SelectedClass: string?,
	DiscoveredExperiments: { string },
	Statistics: { [string]: number },
	-- Falso para um progresso provisório, que o servidor não vai gravar.
	IsSaved: boolean,
}

local Profile = {
	Changed = Signal.new(),
}

local current: Snapshot? = nil

-- nil enquanto o servidor não o enviou.
function Profile.get(): Snapshot?
	return current
end

function Profile.Start()
	Network.on("ProfileChanged", function(snapshot: Snapshot)
		current = snapshot
		Profile.Changed:fire()
	end)
end

return Profile
