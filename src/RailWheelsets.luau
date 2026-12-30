-- The current visual meshes combine rotating axles and fixed frames.
-- Recover only their geometry, in the original mesh coordinates. Keep the
-- installed contact parts, weights, seats, controls and port references.
-- See tools/studio/RecoverWheelsets.luau for the 6105 library build.
local library=game.ServerStorage:FindFirstChild("RailTruckParts")
if not library then warn("RailTruckParts missing, keeping original truck meshes") end
local extra={
	["86077721451884"]="128965751113134", -- N5b, wheels
	["78490440478720"]="87125155285049", -- Cinder Catcher, other half
}
local function key(p)
	return p.MeshId:match("^rbxassetid://(%d+)")
end

local function unbundle(mesh,kit,other)
	if (kit:GetAttribute("AnchorSize")-mesh.Size).Magnitude>.03 then return end
	local base=mesh.CFrame
	local parent=mesh.Parent
	for _,p in kit:GetChildren() do
		local part=p:Clone()
		part.CFrame=base*p.CFrame
		if p.Name=="Side frame" then
			-- RBOX, N5b and the lounge car had no individual truck models.
			local truck=Instance.new("Model")
			truck.Name="Truck"
			part.Parent=truck
			truck.Parent=parent
		else
			part.Parent=parent
		end
	end
	if other then other:Destroy() end
	mesh:Destroy()
end

return function(unit)
	if not library then return end
	local parts=unit:GetDescendants()
	for _,mesh in parts do
		if not mesh:IsA("MeshPart") or not mesh.Parent then continue end
		local id=key(mesh)
		local kit=id and library:FindFirstChild(id)
		if not kit then continue end
		local other
		if extra[id] then
			for _,p in mesh.Parent:GetChildren() do
				if p:IsA("MeshPart") and key(p)==extra[id] then other=p break end
			end
			if not other then continue end
		end
		unbundle(mesh,kit,other)
	end
end
