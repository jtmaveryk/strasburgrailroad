local Retirement = require(script.Parent:WaitForChild("StockRetirement"))
local Controls = require(script.Parent:WaitForChild("StockControls"))
local Rig = require(script.Parent:WaitForChild("StockRig"))
local Rerail = require(script.Parent:WaitForChild("RerailService"))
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
			assert(model.Parent == workspace and cars[1].Parent == model, "Train removed during registration")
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
	local mode=if model:GetAttribute("RailDrive") then "Rail Drive" else "Legacy Physics"
	local name=(model:GetAttribute("RailDisplayName") or model.Name):gsub(" %(Rail Drive%)$",""):gsub(" · Rail Drive$","")
	-- Keep paint revisions distinct without conflating them with the driving mode.
	if model:GetAttribute("RailDrive") then
		name=name:gsub("GMR V2","GMR (2)"):gsub("Yellow V2 89","Yellow 89 (2)")
	end
	if model:GetAttribute("StockId")=="stock-103" then name="SRC 90 Present Day" end
	if model:GetAttribute("StockId")=="stock-765" then name="NKP 765" end
	-- The cab and spawn menu already distinguish Rail Drive. Keep the
	-- Legacy label for the original equipment and keep both mode attributes.
	local display=if mode=="Rail Drive" then name else name.." ("..mode..")"
	model:SetAttribute("PhysicsMode",mode)
	model:SetAttribute("TrainDisplayName",display)
	local drive=model:FindFirstChild("Drive",true)
	if drive and drive:IsA("VehicleSeat") then
		drive:SetAttribute("PhysicsMode",mode)
		if drive:FindFirstChild("NameOfTrain") then drive.NameOfTrain.Value=display end
		if drive:GetAttribute("EngineerV2") then drive:SetAttribute("CabRailroad",display) end
	end
	if player then model:SetAttribute("SpawnedBy", player.UserId) end
	if model:GetAttribute("RailCoachSet") then require(script.Parent.RailCoaches).assemble(model) end
	local objects = model:GetDescendants()
	if drive and not model:GetAttribute("RailDrive") then require(script.Parent.RailRig).legacy(model) end
	Controls.bind(model, objects)
	-- Clone and physics registration are both expensive. Avoid paying for both in one frame.
	if #objects > 1100 then task.wait() task.wait() end
	if confirm then
		local reason = confirm()
		if reason then return reason end
	end
	local registeredAt = register(model, player, objects)
	if not model:GetAttribute("RailDrive") then
		Rig.assemble(model, objects, registeredAt)
		local saved, issue = pcall(Rerail.register, model, objects)
		if not saved then warn("Rerail registration skipped", model.Name, issue) end
	end
	if model:GetAttribute("UsesStockMouse") and not workspace:GetAttribute("RailStockMouse") then
		workspace:SetAttribute("RailStockMouse", true)
	end
	local smoke = model:FindFirstChild("Idle_Smoke", true)
	local sound = smoke and smoke:FindFirstChild("Loop")
	if sound and sound:IsA("Sound") and sound.SoundId ~= "" then sound:Play() end
end

function Factory.spawn(template, player, confirm, convert)
	local model = template:Clone()
	local ok, reason = pcall(function()
		if convert then require(script.Parent.RailFleet).prepare(model) end
		return activate(model,player,confirm)
	end)
	if not ok or reason then
		model:Destroy()
		if not ok then error(reason) end
		return nil, reason
	end
	return model
end

return Factory
