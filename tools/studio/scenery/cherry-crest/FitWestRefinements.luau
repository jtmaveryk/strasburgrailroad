local assets = game:GetService("AssetService")
local scen = workspace.Scenery
local ready = {}
local edits = {}
local counts = { boards = 0, wood = 0 }
local function get(rec)
	if not ready[rec.key] then
		local mesh = assets:CreateMeshPartAsync(
			Content.fromUri("rbxassetid://" .. rec.id),
			{ CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
		)
		mesh.DoubleSided = true
		mesh.Anchored = true
		mesh.CanCollide = false
		mesh.CanTouch = false
		ready[rec.key] = mesh
	end
	return ready[rec.key]
end
local function lookup(p)
	for _, rec in changes do
		if
			rec.part
			and rec.part == p.Name
			and p:IsA("MeshPart")
			and p:GetAttribute("BlenderSource")
			and not p:GetAttribute("WestWood")
		then
			if rec.prev then
				assert(p.MeshId:find(rec.prev, 1, true), p.Name .. " mesh changed")
			end
			return rec
		elseif
			rec.sign
			and rec.sign == p.Name
			and p:FindFirstChildOfClass("SurfaceGui")
			and math.abs(p.Size.X - rec.w) < 0.03
		then
			return rec
		end
	end
end
for _, m in scen:GetChildren() do
	if m:GetAttribute("WestBarnyardSet") then
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") then
				local rec = lookup(p)
				if rec then
					local mesh = get(rec)
					if rec.sign then
						assert(
							math.abs(mesh.Size.X - rec.w) < 0.03 and math.abs(mesh.Size.Y - rec.h) < 0.05,
							rec.sign .. " " .. tostring(mesh.Size)
						)
					else
						assert((mesh.Size - p.Size).Magnitude < 0.022, rec.key .. " dimensions changed")
					end
					table.insert(edits, { p, rec, mesh })
				end
			end
		end
	end
end
for _, v in edits do
	local p, rec, mesh = table.unpack(v)
	if rec.sign then
		local new = mesh:Clone()
		new.Name = p.Name
		new.Material = Enum.Material.SmoothPlastic
		new.Color = Color3.fromRGB(162, 158, 151)
		new:SetAttribute("BlenderSource", "CherryCrestWestRefined.blend")
		new:SetAttribute("PaintedSign", rec.key)
		new:SetAttribute("Triangles", rec.tri)
		local offset = if p.Name == "Restrooms"
			then CFrame.new(0, -0.98, 1.28)
			elseif p.Name == "Women" or p.Name == "Men" then CFrame.new(0, -0.29, 0)
			else CFrame.identity
		new.CFrame = p.CFrame * offset
		new.Parent = p.Parent
		p:Destroy()
		counts.boards += 1
	else
		local cf, sz = p.CFrame, p.Size
		p:SetAttribute("WestWood", p.MeshId)
		p:ApplyMesh(mesh)
		p.Size = sz
		p.CFrame = cf
		p.DoubleSided = true
		counts.wood += 1
	end
end
for _, p in ready do
	p:Destroy()
end
game:GetService("ChangeHistoryService"):SetWaypoint("West farm • raised signs and darker timber")
return counts
