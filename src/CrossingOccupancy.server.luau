-- One server sampler for both fleets and all public roads. The line runs
-- east toward -X here, then doubles back well outside the Z corridors.
local tags = game:GetService("CollectionService")
local sites, ends = {}, {}
local running = false
local CLEARANCE = 10

local function protect(site, now)
	site.release = now + CLEARANCE
	site.state.Value = true
end

local function sample(now)
	for port, history in ends do
		if not port:IsDescendantOf(workspace) then
			ends[port] = nil
			continue
		end
		local p = port.Position
		local dx = p.X - (history.x or p.X)
		local speed = math.abs(dx) / math.max(.05, now - (history.time or now))
		for _, site in sites do
			local delta = p.X - site.x
			local distance = math.abs(delta)
			local reach = if delta < 0 then site.x - site.minX else site.maxX - site.x
			-- Include preflash, full travel and a margin on short approaches.
			reach = math.max(reach, math.min(1450, speed * 15))
			if p.Z < site.minZ - 125 or p.Z > site.maxZ + 125
				or math.abs(p.Y - site.y) > 45 or distance > 1550 then
				history[site] = nil
			elseif distance <= 100 then
				history[site] = true
			elseif not history.x or math.abs(dx) > .002 then
				history[site] = (not history.x or delta * dx < 0) and (distance <= reach or history[site])
			end
			if history[site] then protect(site, now) end
		end
		history.x, history.time = p.X, now
	end

	local pending = next(ends) ~= nil
	for _, site in sites do
		-- Older equipment without tagged couplers still operates the treadles.
		for root, touch in site.touches do
			local p = root.Position
			local vehicle = touch.vehicle
			if not root:IsDescendantOf(vehicle) or not vehicle:IsDescendantOf(workspace)
				or (p.X - site.x) * touch.side < -100
				or p.X < site.minX - 100 or p.X > site.maxX + 100
				or p.Z < site.minZ - 125 or p.Z > site.maxZ + 125 or math.abs(p.Y - site.y) > 45 then
				site.touches[root] = nil
			else
				protect(site, now)
			end
		end
		if site.release then
			if now >= site.release then
				site.release = nil
				site.state.Value = site.manual
			else
				pending = true
			end
		end
	end
	return pending
end

local function wake()
	if running then return end
	running = true
	task.defer(function()
		while sample(os.clock()) do task.wait(.1) end
		running = false
	end)
end

local function approach(site, hit)
	local root = hit.AssemblyRootPart or hit
	if root.Anchored or site.touches[root] then return end
	local side = math.sign(root.Position.X - site.x)
	-- Outbound wheels on the opposite treadle must not start a second warning.
	if side * root.AssemblyLinearVelocity.X > .5 then return end
	local model = hit.Parent
	while model and model ~= workspace do
		local track = model:FindFirstChild("Track")
		if model:IsA("Model") and track and track:IsA("StringValue") then
			site.touches[root] = {vehicle = model, side = side}
			protect(site, os.clock())
			wake()
			return
		end
		model = model.Parent
	end
end

for _, crossing in tags:GetTagged("StrasburgCrossing") do
	if not crossing:IsDescendantOf(workspace) then continue end
	local box = crossing.ControlBox
	local center = crossing.Signals:GetAttribute("Center")
	local site = {
		state = box.IsOn, manual = false, touches = {},
		x = center.X, y = center.Y, minX = center.X, maxX = center.X,
		minZ = center.Z, maxZ = center.Z,
	}
	table.insert(sites, site)
	for _, sensor in crossing:GetChildren() do
		if sensor.Name ~= "Activate" or not sensor:IsA("BasePart") then continue end
		local p = sensor.Position
		site.minX, site.maxX = math.min(p.X, site.minX), math.max(p.X, site.maxX)
		site.minZ, site.maxZ = math.min(p.Z, site.minZ), math.max(p.Z, site.maxZ)
		sensor.Touched:Connect(function(hit) approach(site, hit) end)
	end
	box.Down.ClickDetector.MouseClick:Connect(function()
		site.manual = true
		site.state.Value = true
	end)
	box.Up.ClickDetector.MouseClick:Connect(function()
		site.manual = false
		site.state.Value = site.release ~= nil
	end)
end

local function register(port)
	if port:IsA("BasePart") and port:IsDescendantOf(workspace) then
		ends[port] = {}
		wake()
	end
end
for _, name in {"MovingCoupler", "LegacyCrossingCoupler"} do
	tags:GetInstanceAddedSignal(name):Connect(register)
	tags:GetInstanceRemovedSignal(name):Connect(function(port) ends[port] = nil end)
	for _, port in tags:GetTagged(name) do register(port) end
end
