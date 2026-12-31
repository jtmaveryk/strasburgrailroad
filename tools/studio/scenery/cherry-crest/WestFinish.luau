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
local stats = { groups = 0, panels = 0, ends = 0, bad = 0, blue = 0, unanchored = 0, signs = 0, mesh = 0 }
for _, m in workspace.Scenery:GetChildren() do
	if m:GetAttribute("WestBarnyardSet") then
		stats.groups += 1
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				if not p.Anchored then
					stats.unanchored += 1
				end
				if p:IsA("MeshPart") then
					if p.MeshId == sourceFence.MeshId or p.MeshId == endpoint.MeshId then
						local src = if p.MeshId == sourceFence.MeshId then sourceFence else endpoint
						p.DoubleSided = true
						if src == sourceFence then
							stats.panels += 1
						else
							stats.ends += 1
						end
						if
							p.Color ~= src.Color
							or p.Material ~= src.Material
							or math.abs(p.Size.Y - src.Size.Y) > 0.001
							or math.abs(p.Size.Z - src.Size.Z) > 0.001
						then
							stats.bad += 1
						end
					elseif p.MeshId == sourceSeat.MeshId then
						stats.blue += 1
					elseif p:GetAttribute("BlenderSource") then
						stats.mesh += 1
						if p.Name == "stack_0" or p.Name == "hayhut_0" then
							p.Material = Enum.Material.Grass
						end
						if
							p.Name == "byre_0"
							or p.Name == "raceBarn_0"
							or p.Name == "loadBay_0"
							or p.Name == "cornShed_0"
							or p.Name == "stands_0"
							or p.Name == "loft_0"
							or p.Name == "stage_0"
						then
							p.Material = Enum.Material.Wood
						end
					end
				elseif p.Name == "net" and m.Name == "Cherry Crest | Barnyard Jump" then
					p.Transparency = 0.36
					p.Color = Color3.fromRGB(85, 92, 96)
					p.CastShadow = true
					p.Material = Enum.Material.Fabric
				elseif p:FindFirstChildOfClass("SurfaceGui") then
					stats.signs += 1
					if p.Color.R > p.Color.B then
						p.Color = Color3.fromRGB(100, 32, 24)
						p.Material = Enum.Material.Wood
					end
				end
			end
		end
	end
end
game.ChangeHistoryService:SetWaypoint("Cherry Crest west final materials and fence check")
return stats
