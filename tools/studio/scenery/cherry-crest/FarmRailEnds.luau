local cf = CFrame.new(-12632.1934, 15.4361086, 1605.91162) * CFrame.Angles(0, math.rad(-60), 0)
local s = 1
local function pos(x, z, y)
	return cf * Vector3.new(x * s, y or 0, z * s)
end
local q = RaycastParams.new()
q.FilterType = Enum.RaycastFilterType.Include
q.FilterDescendantsInstances = { workspace.Terrain }
local function gr(x, z)
	return workspace:Raycast(pos(x, z, 55), Vector3.new(0, -100, 0), q)
end
local function vstr(p)
	return string.format("%.2f,%.2f,%.2f", p.X, p.Y, p.Z)
end
local function loc(p)
	return cf:PointToObjectSpace(p) / s
end

local V = Vector3.new
local function site(x, y, z)
	return cf * V(y, z - 15.4361086, x)
end
local function height(x, y)
	local h = workspace:Raycast(site(x, y, 160), V(0, -240, 0), q)
	assert(h, "No ground")
	return h.Position.Y
end
local function world(x, y, z, a)
	return CFrame.new(site(x, y, z)) * cf.Rotation * CFrame.Angles(0, math.rad(a - 90), 0)
end
local mill = workspace.Scenery["Cherry Crest | Feed Mill Playground"]
local sourceFence = mill:FindFirstChild("Split rail 01", true)
local sourceSeat = mill:FindFirstChild("Blue picnic bench 01", true)
local endpoint = workspace.Scenery["Split rails"]:FindFirstChild("Tent opening | End post", true)
local results = {}
for _, m in workspace.Scenery:GetChildren() do
	if m:GetAttribute("WestBarnyardSet") then
		local starts, ends = {}, {}
		for _, p in m:GetDescendants() do
			if p:IsA("MeshPart") and p.MeshId == sourceFence.MeshId then
				local offset = p.CFrame.RightVector * (p.Size.X / 2.088)
				table.insert(starts, { p.Position - offset, p })
				table.insert(ends, p.Position + offset)
				p.Size = V(p.Size.X, sourceFence.Size.Y, sourceFence.Size.Z)
				p.Material = sourceFence.Material
				p.Color = sourceFence.Color
			elseif p:IsA("MeshPart") and p.MeshId == endpoint.MeshId then
				table.insert(ends, p.Position)
			elseif p:IsA("Part") and p:FindFirstChildOfClass("SurfaceGui") then
				if m.Name == "Cherry Crest | Apple Blasters" and p.Name == "Cherry Crest" then
					local a = m:FindFirstChild("APPLE")
					p.Size = a.Size
					p.CFrame = a.CFrame * CFrame.new(22, 0, 0)
				elseif p.Name == "Country Pig Races" and p.Size.X > 14 then
					p.Size = V(12.43, 0.19, 2.76)
					p.CFrame = p.CFrame * CFrame.new(0, -0.48, -0.079)
				elseif p.Name == "Cherry Crest" and p.Size.X > 7.8 then
					p.Size = V(7.12, 0.19, 1.39)
					p.CFrame = p.CFrame * CFrame.new(0, -0.72, -0.079)
				end
			end
		end
		local n = 0
		for _, start in starts do
			local a, p = table.unpack(start)
			local found = false
			for _, b in ends do
				if (b - a).Magnitude < 0.81 then
					found = true
					break
				end
			end
			if not found then
				local e = endpoint:Clone()
				e.CFrame = CFrame.new(a) * p.CFrame.Rotation
				e.Name = "Split rail | End post"
				e.Anchored = true
				e.Parent = m
				table.insert(ends, a)
				n += 1
			end
		end
		if #starts > 0 then
			table.insert(results, m.Name:sub(16) .. " " .. #starts .. " / " .. n)
		end
	end
end
game.ChangeHistoryService:SetWaypoint("Match west split rails and close exposed ends")
return table.concat(results, "\n")
