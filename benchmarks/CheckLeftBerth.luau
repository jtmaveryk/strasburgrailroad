local run=game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsRunning() and run:IsServer() and run:IsStudio())
local lib=game.ServerStorage.RailroadStock
local factory=require(game.ServerScriptService.StockFactory)
for _,m in workspace:GetChildren() do assert(not m:GetAttribute("StockId"),"Clear tracks first") end
local model=factory.spawn(lib["PRR 7002 1902"],game.Players:GetPlayers()[1])
task.wait(3.4)
local function check()
local paradise = {
	["Empty FlatCar Freight Set Paradise"] = "Paradise 1",
	["Mixed Freight Set Paradise"] = "Paradise 2",
	["FlatCar Freight Set Paradise"] = "Paradise 3",
}

local function getBerth(board, template)
	if board.Name == "Paradise Freight Spawner" then
		local key = paradise[template.Name]
		return key and board.Parent:FindFirstChild(key)
	end
	local track = template:FindFirstChild("Track")
	local selector = board.ClickDetector.Script.ScreenGui.ViewportFrame.Script
	local ref = track and selector:FindFirstChild(track.Value)
	return ref and ref:IsA("ObjectValue") and ref.Value
end

-- Extend the existing berth along the rails to cover long stock without blocking adjacent tracks.
local function region(sensor, template)
	local frame, size = sensor.CFrame, sensor.Size
	local cf, box = template:GetBoundingBox()
	local alongX = size.X > size.Z
	local axis = if alongX then frame.RightVector else -frame.LookVector
	local half = (math.abs(axis:Dot(cf.RightVector)) * box.X
		+ math.abs(axis:Dot(cf.UpVector)) * box.Y
		+ math.abs(axis:Dot(cf.LookVector)) * box.Z) / 2
	local offset = axis:Dot(cf.Position - frame.Position)
	local extent = math.max(size.X, size.Z) / 2
	local low = math.min(-extent, offset - half)
	local high = math.max(extent, offset + half)
	local length = high - low
	local dims = if alongX then Vector3.new(length, size.Y, size.Z) else Vector3.new(size.X, size.Y, length)
	return frame + axis * ((low + high) / 2), dims
end

-- Spatial queries can return stale broad-phase hits from neighboring assemblies.
local function overlaps(frame, size, part)
	local box, extent = part.CFrame, part.Size
	local delta = box.Position - frame.Position
	for index, axis in {frame.RightVector, frame.UpVector, frame.LookVector} do
		local span = math.abs(axis:Dot(box.RightVector)) * extent.X
			+ math.abs(axis:Dot(box.UpVector)) * extent.Y
			+ math.abs(axis:Dot(box.LookVector)) * extent.Z
		local width = if index == 1 then size.X elseif index == 2 then size.Y else size.Z
		if math.abs(axis:Dot(delta)) * 2 > width + span then return false end
	end
	return true
end

local function occupied(sensor, template)
	local frame, size = region(sensor, template)
	for _, part in workspace:GetPartBoundsInBox(frame, size) do
		if not overlaps(frame, size, part) then continue end
		if not part.Anchored then return true end
		local model = part:FindFirstAncestorOfClass("Model")
		while model and model ~= workspace do
			local track = model:FindFirstChild("Track")
			if track and track:IsA("StringValue") then return true end
			model = model:FindFirstAncestorOfClass("Model")
		end
	end
	return false
end
local results={tested=0,blocked={},invalid={},mapped={}}
for _,board in workspace.Spawners:GetChildren() do
	if not board:FindFirstChild("ClickDetector") then continue end
	for _,ref in board.ClickDetector.Script.ScreenGui:GetDescendants() do
		if ref:IsA("ObjectValue") and ref.Name=="Model" and ref.Value then
			local sensor=getBerth(board,ref.Value)
			if not sensor then table.insert(results.invalid,ref.Value.Name) continue end
			results.mapped[sensor.Name]=(results.mapped[sensor.Name] or 0)+1
			if occupied(sensor,ref.Value) then results.blocked[sensor.Name]=(results.blocked[sensor.Name] or 0)+1 end
			results.tested+=1
			if results.tested%12==0 then task.wait() end
		end
	end
end
return game.HttpService:JSONEncode(results)
end
local ok,r=pcall(check)
model:Destroy()
assert(ok,r)
return r
