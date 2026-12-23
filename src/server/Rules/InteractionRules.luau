--!strict
-- O que o servidor exige para aceitar uma interação.
local InteractionRules = {}

export type Request = {
	IsEnabled: boolean,
	Distance: number,
	MaxDistance: number,
	HasSight: boolean,
	HoldSeconds: number,
	HeldFor: number,
}

export type Tolerance = {
	read DistanceTolerance: number,
	read HoldTolerance: number,
}

-- Retorna nil quando a interação é válida, ou o motivo da recusa.
function InteractionRules.getRefusal(request: Request, tolerance: Tolerance): string?
	if not request.IsEnabled then
		return "Disabled"
	end
	-- Escrito como "não está dentro" para que NaN também seja recusado.
	if not (request.Distance <= request.MaxDistance + tolerance.DistanceTolerance) then
		return "TooFar"
	end
	if not request.HasSight then
		return "Blocked"
	end
	if not (request.HeldFor >= request.HoldSeconds - tolerance.HoldTolerance) then
		return "HoldTooShort"
	end
	return nil
end

return InteractionRules
