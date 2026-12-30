-- ATS 1.4A
--------------------------------------------------------------------------------------------------
local P = script.Parent
local body = P.Parent
local car = body.Parent

-- Suspend this parked truck only after its weld and suspension scripts have settled.
-- Watch the driver and all passenger seats. Wake before network ownership is assigned.
local Players = game:GetService("Players")
local truck = car.Parent
local parked = {}
local seats = {}
local quietSince, quietPosition
local function wake()
	quietSince, quietPosition = nil, nil
	for root in parked do
		if root.Parent and root:IsDescendantOf(truck) then root.Anchored = false end
	end
	table.clear(parked)
end

local function nearby()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - P.Position).Magnitude < 320 then return true end
	end
	for _, seat in seats do
		if seat.Parent and (seat.Occupant or seat:FindFirstChild("SeatWeld")) then return true end
	end
	return false
end

local function stationary()
	if quietPosition and (P.Position - quietPosition).Magnitude > 0.1 then return false end
	return P.AssemblyLinearVelocity.Magnitude <= 0.03 and P.AssemblyAngularVelocity.Magnitude <= 0.02
end

local function tryPark()
	local candidates = {}
	for _, part in truck:GetDescendants() do
		if not part:IsA("BasePart") or part.Anchored then continue end
		if (part:IsA("Seat") or part:IsA("VehicleSeat")) and (part.Occupant or part:FindFirstChild("SeatWeld")) then return end
		local root = part.AssemblyRootPart
		if not root or not root:IsDescendantOf(truck) then return end
		if not candidates[root] then
			if root.AssemblyLinearVelocity.Magnitude > 0.03 or root.AssemblyAngularVelocity.Magnitude > 0.02 then return end
			candidates[root] = true
		end
	end
	for root in candidates do
		parked[root] = true
		root.Anchored = true
	end
end

local function watchParking()
	local params = OverlapParams.new()
	params.FilterDescendantsInstances = {truck}
	local function obstruction()
		for _, part in workspace:GetPartBoundsInBox(CFrame.new(P.Position), Vector3.new(200, 72, 200), params) do
			if not part.Anchored then return true end
		end
		return false
	end
	for _, seat in truck:GetDescendants() do
		if seat:IsA("Seat") or seat:IsA("VehicleSeat") then
			table.insert(seats, seat)
			seat:GetPropertyChangedSignal("Occupant"):Connect(wake)
		end
	end
	while truck.Parent and P:IsDescendantOf(workspace) do
		task.wait(0.4)
		if not P:IsDescendantOf(workspace) then break end
		if script:GetAttribute("AutoPark") == false or nearby() or not stationary() or obstruction() then
			wake()
		elseif not next(parked) then
			if not quietSince then
				quietPosition, quietSince = P.Position, os.clock()
			end
			if os.clock() - quietSince >= 8 then
				quietSince = nil
				tryPark()
				if not next(parked) then quietPosition = nil end
			end
		end
	end
end

for i,v in pairs(script:GetChildren()) do
	if (v:FindFirstChild("Car")) and (v.Car:IsA("ObjectValue")) then
		v.Car.Value = car
	end
end

P:GetPropertyChangedSignal("Occupant"):Connect(function()
	wake()
	local humanoid = P.Occupant
	if (humanoid) then
		local player = game:GetService("Players"):GetPlayerFromCharacter(humanoid.Parent)
		if (player) then
			for i,v in pairs(script:GetChildren()) do
				-- Check if player doesn't already have the stuff.
				local found = player.PlayerGui:FindFirstChild(v.Name)
				if (found) then found:Destroy() end
				-- Copy new stuff over.
				v:Clone().Parent = player.PlayerGui
			end
			P:SetNetworkOwner(player)
		end
	else
		P:SetNetworkOwnershipAuto()
	end
end)

P.ChildAdded:Connect(function(child)
	if (child.Name == "SeatWeld") then
		wake()
		child.C0 = CFrame.new(0,P.Size.y*2,0) * CFrame.Angles(0,-math.pi/2,0)
		child.C1 = CFrame.new(0, 1, 0)
	end
end)

task.defer(watchParking)
