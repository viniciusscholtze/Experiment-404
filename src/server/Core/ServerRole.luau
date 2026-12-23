--!strict
--[[
	Decide se este servidor é a base (Lobby) ou uma missão (Mission).
	Missões rodam em servidores reservados. Um servidor VIP também é privado, mas tem dono, e
	conta como base. No Studio não há servidor reservado: o papel vem do atributo
	StudioServerRole de ServerScriptService.
]]
local ServerRole = {}

export type Role = "Lobby" | "Mission"

export type ServerInfo = {
	IsStudio: boolean,
	StudioRole: any,
	PrivateServerId: string,
	PrivateServerOwnerId: number,
}

function ServerRole.resolve(info: ServerInfo): Role
	if info.IsStudio then
		if info.StudioRole == "Lobby" or info.StudioRole == "Mission" then
			return info.StudioRole
		end
		error(`StudioServerRole deve ser "Lobby" ou "Mission", e não "{info.StudioRole}"`, 0)
	end
	local isReserved = info.PrivateServerId ~= "" and info.PrivateServerOwnerId == 0
	return if isReserved then "Mission" else "Lobby"
end

return ServerRole
