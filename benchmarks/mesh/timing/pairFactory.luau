local Retirement = require(script.Parent:WaitForChild("StockRetirement"))
local Controls = require(script.Parent:WaitForChild("StockControls"))
local Rig = require(script.Parent:WaitForChild("StockRig"))
local Factory = {}

local RunService = game:GetService("RunService")
local coachCount = {["stock-026"] = 7, ["stock-029"] = 9, ["stock-056"] = 5}

-- Only complete, independent, anchored coach sets can enter the world in groups.
-- An unfamiliar layout keeps the normal single-pass registration.
local function getCoaches(model, objects)
	local expected = coachCount[model:GetAttribute("StockId")]
	if not expected or model:GetAttribute("RailMeshVersion") ~= 1 or model.PrimaryPart then return end
	local cars = {}
	for _, child in model:GetChildren() do
		if child:IsA("Model") then
			table.insert(cars, child)
		elseif child:IsA("BasePart") then
			return
		end
	end
	if #cars ~= expected then return end
	for _, part in objects do
		if part:IsA("BasePart") and (not part.Anchored or part:IsA("VehicleSeat")) then return end
	end
	return cars
end

local function register(model, player, objects)
	local cars = getCoaches(model, objects)
	if not cars then
		model.Parent = workspace
		Retirement.track(model, player, objects)
		return
	end

	-- The original berth is already reserved. Put every car in place before releasing
	-- any wheels. Keep the retirement hooks live from the first visible frame.
	local started = os.clock()
	local ok, reason = pcall(function()
		for i = 2, #cars do cars[i].Parent = nil end
		model.Parent = workspace
		Retirement.track(model, player, objects)
		for i = 2, #cars do
			if i % 2 == 0 then RunService.Heartbeat:Wait() end
			assert(model.Parent == workspace, "Train removed during registration")
			cars[i].Parent = model
		end
		for _, car in cars do
			assert(car.Parent == model, "Coach removed during registration")
		end
	end)
	if not ok then
		-- The caller destroys the parent. Also dispose copies still waiting to be added.
		for _, car in cars do
			if not car.Parent then car:Destroy() end
		end
		error(reason)
	end
	return started
end

local function activate(model, player, confirm)
	if player then model:SetAttribute("SpawnedBy", player.UserId) end
	local objects = model:GetDescendants()
	Controls.bind(model, objects)
	-- Clone and physics registration are both expensive. Avoid paying for both in one frame.
	if #objects > 1100 then task.wait() task.wait() end
	if confirm then
		local reason = confirm()
		if reason then return reason end
	end
	local registeredAt = register(model, player, objects)
	Rig.assemble(model, objects, registeredAt)
	if model:GetAttribute("UsesStockMouse") and not workspace:GetAttribute("RailStockMouse") then
		workspace:SetAttribute("RailStockMouse", true)
	end
	local smoke = model:FindFirstChild("Idle_Smoke", true)
	local sound = smoke and smoke:FindFirstChild("Loop")
	if sound and sound:IsA("Sound") and sound.SoundId ~= "" then sound:Play() end
end

function Factory.spawn(template, player, confirm)
	local model = template:Clone()
	local ok, reason = pcall(activate, model, player, confirm)
	if not ok or reason then
		model:Destroy()
		if not ok then error(reason) end
		return nil, reason
	end
	return model
end

return Factory
