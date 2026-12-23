--!strict
--[[
	Geometria das portas de correr, usada pelo servidor e pelo cliente.
	Cada folha é um Model chamado "Leaf". Atributos: SlideOffset (para onde desliza, no espaço da
	folha) e ClosedPivot (gravado pelo servidor).
]]
local DoorMotion = {}

function DoorMotion.getLeaves(door: Instance): { Model }
	local leaves = {}
	for _, child in door:GetChildren() do
		if child:IsA("Model") and child.Name == "Leaf" then
			table.insert(leaves, child)
		end
	end
	return leaves
end

-- openness: 0 = fechada, 1 = aberta.
function DoorMotion.pose(leaf: Model, openness: number)
	local closed = leaf:GetAttribute("ClosedPivot")
	local offset = leaf:GetAttribute("SlideOffset")
	if typeof(closed) == "CFrame" and typeof(offset) == "Vector3" then
		leaf:PivotTo(closed * CFrame.new(offset * openness))
	end
end

return DoorMotion
