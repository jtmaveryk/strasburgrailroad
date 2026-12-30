-- Only stock registered by StockFactory is eligible. External couplings block removal in either direction.
local Players = game:GetService("Players")
local autoRetire = game.PrivateServerId == ""
local Retirement = {}
local records = {}
local TTL = 15 * 60
local running = false

local function trainOf(part)
	while part and part.Parent ~= workspace do part = part.Parent end
	return part and records[part]
end

-- A coupled consist may have been working long after its idle time expired.
-- Refresh existing timers on both ends before the last external link goes
-- away. Never-boarded stock keeps its owner-leave policy.
function Retirement.uncoupled(port, mate)
	local now = os.clock()
	local first, second = trainOf(port), trainOf(mate)
	if first and first.left then first.left = now end
	if second and second ~= first and second.left then second.left = now end
end

local function observeRiders(now)
	-- Also count someone walking on a car without using a seat.
	local aboard = {}
	local cast = RaycastParams.new()
	cast.FilterType = Enum.RaycastFilterType.Exclude
	for _, player in Players:GetPlayers() do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then continue end
		cast.FilterDescendantsInstances = {char}
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -7, 0), cast)
		local record = hit and trainOf(hit.Instance)
		if record then aboard[record] = true end
	end
	for model, record in records do
		if model:GetAttribute("RemoteEngineer") then aboard[record] = true end
		if record.rider and not aboard[record] then record.left = now end
		record.rider = aboard[record]
	end
end

local function external(link, model)
	local a, b
	if link:IsA("Constraint") then
		a, b = link.Attachment0, link.Attachment1
	elseif link:IsA("JointInstance") or link:IsA("WeldConstraint") then
		a, b = link.Part0, link.Part1
	elseif link:IsA("ObjectValue") and link.Name == "CoupledTo" then
		a = link.Value
	end
	return (a and not a:IsDescendantOf(model)) or (b and not b:IsDescendantOf(model))
end

local function linked(obj, model)
	if obj:IsA("Attachment") then
		for _, constraint in obj:GetConstraints() do
			if external(constraint, model) then return true end
		end
	elseif obj:IsA("BasePart") then
		for _, joint in obj:GetJoints() do
			if external(joint, model) then return true end
		end
	else
		return external(obj, model)
	end
	return false
end

local function protected(model, record)
	if model:GetAttribute("RailMoving") then return true end
	-- Check known couplings before inspecting a whole train.
	for _, obj in record.links do
		if obj.Parent and linked(obj, model) then return true end
	end
	local roots = {}
	for _, obj in model:GetDescendants() do
		if obj:IsA("BasePart") then
			if obj:IsA("Seat") or obj:IsA("VehicleSeat") then
				if obj.Occupant or obj:FindFirstChild("SeatWeld") then return true end
			end
			local root = obj.AssemblyRootPart or obj
			if not roots[root] then
				roots[root] = true
				if not root:IsDescendantOf(model) or root.AssemblyLinearVelocity.Magnitude > 0.5
					or root.AssemblyAngularVelocity.Magnitude > 0.25 then return true end
			end
			if (obj.Name == "Connect" or obj.Name == "Coupler") and linked(obj, model) then return true end
		elseif linked(obj, model) then
			return true
		end
	end
	return false
end

function Retirement.sweep(now)
	observeRiders(now)
	for model, record in records do
		if model.Parent ~= workspace then
			records[model] = nil
		elseif record.left and now - record.left >= TTL and not record.rider
			and now >= record.nextCheck and not next(record.seated) then
			record.nextCheck = now + 5
			local ok, hold = pcall(protected, model, record)
			if not ok then
				if not record.warned then
					record.warned = true
					warn("Retaining train after validation error", model.Name, hold)
				end
			elseif not hold then
				records[model] = nil
				model:Destroy()
			end
			-- Check at most one expired consist per frame.
			return true
		end
	end
	return false
end

function Retirement.tracked(model)
	return records[model] ~= nil
end

function Retirement.track(model, player, objects)
	-- Private and reserved servers keep stock for the session, even after its owner leaves.
	if not autoRetire or records[model] then return end
	local record = {owner = player and player.UserId, seated = {}, links = {}, nextCheck = 0}
	records[model] = record
	for _, seat in objects or model:GetDescendants() do
		if not seat.Parent then continue end
		local name = seat.Name
		if name == "Connect" or name == "Coupler" or name == "CoupledTo"
			or seat:IsA("RopeConstraint") or (seat:IsA("Attachment") and seat.Parent.Name == "Connect") then
			table.insert(record.links, seat)
		end
		if not (seat:IsA("VehicleSeat") or seat:IsA("Seat")) then continue end
		local function vacate()
			if record.seated[seat] then
				record.seated[seat] = nil
				record.left = os.clock()
			end
		end
		local function changed()
			if seat.Occupant then record.seated[seat] = true else vacate() end
		end
		seat:GetPropertyChangedSignal("Occupant"):Connect(changed)
		seat.Destroying:Connect(vacate)
		changed()
	end
	model.Destroying:Connect(function() records[model] = nil end)
	if running then return end
	running = true
	task.spawn(function()
		local again = false
		while next(records) do
			task.wait(if again then 0 else 2)
			again = Retirement.sweep(os.clock())
		end
		running = false
	end)
end

if autoRetire then
	Players.PlayerRemoving:Connect(function(player)
		-- Never-boarded freight only starts aging out when its owner leaves the server.
		for _, record in records do
			if record.owner == player.UserId and not record.left then record.left = os.clock() end
		end
	end)
end

return Retirement
