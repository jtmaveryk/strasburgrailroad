-- Build rigid connections in short batches while the cars are anchored.
-- The saved axles and powered hinges already have their original axes and limits.
local RunService = game:GetService("RunService")
local Rig = {}

function Rig.assemble(model, objects)
	local groups, supports = {}, {}
	if model:GetAttribute("StockWeldRecipe") then table.insert(groups, model) end
	for _, obj in objects do
		if obj:IsA("Model") and obj:GetAttribute("StockWeldRecipe") then table.insert(groups, obj) end
		if obj.Name == "StockRigSupport" and obj:IsA("ObjectValue") then table.insert(supports, obj) end
	end
	if #groups == 0 then return end

	local function step()
		local dt = RunService.Heartbeat:Wait()
		assert(model.Parent == workspace, "Train removed during assembly")
		return dt
	end
	-- Large models otherwise register the chassis, welds and moving assemblies together.
	local large = #objects > 1100
	local heavy = #objects > 4000
	local paced = large and model:GetAttribute("RailMeshVersion") == 1
	local function settle(limit, after)
		if not large then step() return end
		if not paced then
			if after then step() end
			task.wait(limit)
			assert(model.Parent == workspace, "Train removed during assembly")
			if not after then step() end
			return
		end
		-- Give registration and release separate frames. Let slow servers use the full
		-- original delay. A run of healthy Heartbeats lets a quiet server proceed sooner.
		local deadline = os.clock() + limit
		local good = 0
		repeat
			local dt = step()
			good = if dt <= 1/45 then good + 1 else 0
		until good >= (if after then 4 else 5) or os.clock() >= deadline
	end
	settle(if heavy then 0.30 else 0.10)
	local started = os.clock()
	local count = 0
	local function weld(a, b, rigidChild, name)
		if a == b then return end
		local joint = Instance.new("Weld")
		joint.Name = name or b.Name
		joint.Part0, joint.Part1 = a, b
		joint.C1 = b.CFrame:ToObjectSpace(a.CFrame)
		joint.Parent = a
		if rigidChild and b.Anchored then b.Anchored = false end
		count += 1
		if count % (if paced then 50 else 100) == 0 and os.clock() - started > (if paced then 0.0014 else 0.0025) then
			step()
			started = os.clock()
		end
	end
	-- Some old decoration submodels have their own handle but no connection to the train.
	-- Match the explicit local frames before releasing any handles. Never weld a whole subtree.
	for _, link in supports do
		local a, b = link.Value, link.Parent
		assert(a and a:IsA("BasePart") and b and b:IsA("BasePart") and a ~= b
			and a:IsDescendantOf(model) and b:IsDescendantOf(model), "Invalid stock support")
		weld(a, b, true, "StockSupportWeld")
	end
	-- Recipe IDs match the legacy script fingerprints in tools/studio/BuildStock.
	-- Only 118 and 187 fall back to the previous handle and skip named subgroups.
	local function connect(group, recipe, previous)
		local handle = group:FindFirstChild("AHandle")
		if handle and previous and handle:FindFirstChild("WeldToRoot") then weld(handle, previous) end
		handle = handle or group:FindFirstChildWhichIsA("BasePart")
		if not handle and (recipe == 118 or recipe == 187) then handle = previous end
		for _, child in group:GetChildren() do
			if child:IsA("BasePart") then
				weld(handle, child, true)
			elseif child:IsA("Model") and not ((recipe == 118 and child.Name == "Coupler")
				or (recipe == 187 and child.Name == " ")) then
				connect(child, recipe, handle)
			end
		end
	end
	for _, group in groups do
		connect(group, group:GetAttribute("StockWeldRecipe"))
	end

	-- Each welded child is already held by its handle. Release the handles and skipped groups last.
	settle(if heavy then 0.15 else 0.20, true)
	local function release(group)
		for _, child in group:GetChildren() do
			if child:IsA("BasePart") and child.Anchored then
				child.Anchored = false
			elseif child:IsA("Model") then
				release(child)
			end
		end
	end
	for _, group in groups do release(group) end
end

return Rig
