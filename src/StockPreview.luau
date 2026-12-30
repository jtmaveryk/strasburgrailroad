-- Only the selected preview is ever parented to a player's GUI.
local Preview = {}
local MAX_PARTS = 340
local MAX_CACHE = 6
local cache = {}
local recent = {}

-- The shared queue serializes cold requests. Yield while building a detached
-- model, then update the cache without yielding so entries are never partial.
local RunService = game:GetService("RunService")
local function simplify(source, pause)
	local start = os.clock()
	local function budget()
		if os.clock() - start >= 0.004 then
			if pause then pause() else RunService.Heartbeat:Wait() end
			start = os.clock()
		end
	end
	-- Mesh section bounds can extend well past the painted surface. Use the
	-- full train's original side view, relative to its current placement.
	local offset = source:GetAttribute("StockPreviewFrame")
	local size = source:GetAttribute("StockPreviewSize")
	local prepared = typeof(offset) == "CFrame" and typeof(size) == "Vector3"
	local list = {}
	for index, part in source:GetDescendants() do
		if index % 100 == 0 then budget() end
		if not part:IsA("BasePart") or part.Transparency >= 0.98
			or part:IsA("Seat") or part:IsA("VehicleSeat")
			or part:FindFirstAncestor("GUI Drive") or part.Name == "Delete" then continue end
		local s = part.Size
		local area = s.X*s.Y + s.Y*s.Z + s.X*s.Z
		if part:FindFirstChildWhichIsA("Decal") then area *= 3 end
		if part:IsA("MeshPart") or part:IsA("PartOperation") then area *= 1.4 end
		table.insert(list, {part, area})
	end
	budget()
	table.sort(list, function(a,b) return a[2] > b[2] end)
	budget()

	local model = Instance.new("Model")
	model.Name = "Preview"
	local count = 0
	for i = 1, math.min(#list, MAX_PARTS) do
		if i % 16 == 0 then budget() end
		local part = list[i][1]:Clone()
		if not part then continue end
		for _, child in part:GetChildren() do
			if child:IsA("DataModelMesh") or child:IsA("Decal") or child:IsA("SurfaceAppearance") then
				child:ClearAllChildren()
				for _, tag in child:GetTags() do child:RemoveTag(tag) end
				for key in child:GetAttributes() do child:SetAttribute(key, nil) end
			else
				child:Destroy()
			end
		end
		for _, tag in part:GetTags() do part:RemoveTag(tag) end
		for key in part:GetAttributes() do part:SetAttribute(key, nil) end
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Parent = model
		count += 1
	end
	assert(count > 0, "Empty preview")
	-- A new model inherits the largest component's local axes. Instead, fit an upright
	-- side view along the rail alignment, including the angled tracks at Paradise.
	budget()
	local frame
	if prepared then
		frame = source:GetPivot() * offset
	else
		local meanX, meanZ = 0, 0
		for _, part in model:GetChildren() do
			meanX += part.Position.X
			meanZ += part.Position.Z
		end
		meanX /= count
		meanZ /= count
		local xx, xz, zz = 0, 0, 0
		for _, part in model:GetChildren() do
			local x = part.Position.X - meanX
			local z = part.Position.Z - meanZ
			xx += x*x
			xz += x*z
			zz += z*z
		end
		local angle = math.atan2(2*xz, xx-zz) / 2
		if math.abs(angle) < 0.15 then angle = 0 end
		local along = Vector3.new(math.cos(angle), 0, math.sin(angle))
		model.WorldPivot = CFrame.fromMatrix(Vector3.new(meanX, 0, meanZ), along, Vector3.yAxis)
		frame, size = model:GetBoundingBox()
	end
	-- Center near the origin for precision, even for Paradise's distant models.
	model.WorldPivot = frame
	model:PivotTo(CFrame.identity)
	model:SetAttribute("Bounds", size)
	model:SetAttribute("PartCount", count)
	model:SetAttribute("StockId", source:GetAttribute("StockId"))
	return model
end

function Preview.get(template, pause)
	local original = cache[template]
	if original then
		table.remove(recent, table.find(recent, template))
	else
		original = simplify(template, pause)
		cache[template] = original
	end
	table.insert(recent, template)
	if #recent > MAX_CACHE then
		local expired = table.remove(recent, 1)
		cache[expired]:Destroy()
		cache[expired] = nil
	end
	return original:Clone()
end

return Preview
