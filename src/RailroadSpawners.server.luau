local Players = game:GetService("Players")
local Market = game:GetService("MarketplaceService")
local Badges = game:GetService("BadgeService")
local Storage = game:GetService("ServerStorage")
local Stock = Storage:WaitForChild("RailroadStock")
local Fleet = require(script.Parent.RailFleet)
local LEAD_RANK = 250 -- The Last Spike, Development Team Leads

local function isLead(player)
	-- RankGUI resolves the highest role in group 445190 on the server.
	local rank = player:GetAttribute("RailroadRank")
	return typeof(rank) == "number" and rank >= LEAD_RANK
end

local function canAccess(player, template)
	return not (template:GetAttribute("EngineerV2") or template:GetAttribute("RailCoachSet")) or isLead(player)
end

local Factory = require(script.Parent:WaitForChild("StockFactory"))
local Preview = require(script.Parent:WaitForChild("StockPreview"))
local nextPreview = {}
local boards = workspace:WaitForChild("Spawners")
local pending, locked, nextRequest, menuByPlayer = {}, {}, {}, {}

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

-- Use the original track footprint. Visual meshes and inertial proxies can have
-- larger rotated bounds. The stored offset follows a moved or rotated template.
local function footprint(template)
	local relative = template:GetAttribute("StockSpawnFrame")
	local size = template:GetAttribute("StockSpawnSize")
	if typeof(relative) == "CFrame" and typeof(size) == "Vector3" then
		return template:GetPivot() * relative, size
	end
	return template:GetBoundingBox()
end

-- Extend the existing berth along the rails to cover long stock without blocking adjacent tracks.
local function region(sensor, template)
	local frame, size = sensor.CFrame, sensor.Size
	local cf, box = footprint(template)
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

local function entitled(player, template)
	local pass = template:FindFirstChild("GamepassID")
	local badge = template:FindFirstChild("BadgeID")
	if not pass and not badge then return true end
	if (player:GetAttribute("RailroadRank") or 0) >= 50 then return true end
	local unavailable = false
	if pass then
		local ok, has = pcall(Market.UserOwnsGamePassAsync, Market, player.UserId, pass.Value)
		if ok and has then return true end
		unavailable = not ok
	end
	if badge then
		local ok, has = pcall(Badges.UserHasBadgeAsync, Badges, player.UserId, badge.Value)
		if ok and has then return true end
		unavailable = unavailable or not ok
	end
	if unavailable then return false, "Try again" end
	return false, if pass then "Pass required" else "Badge required", pass and pass.Value
end

local function nearby(player, board)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return root and (root.Position - board.Position).Magnitude <= board.ClickDetector.MaxActivationDistance + 12
end

local function spawnFor(player, board, gui, template, guided)
	if guided and not isLead(player) then return "Unavailable" end
	local source,convert = Fleet.resolve(template,guided)
	if not source then return "Unavailable" end
	local sensor = getBerth(board, source)
	if not sensor then return "Unavailable" end
	local allowed, message, id = entitled(player, template)
	if not allowed then return message, id end
	if menuByPlayer[player] ~= gui or not nearby(player, board) then return "Move closer" end
	if locked[sensor] or occupied(sensor, source) then return "Track occupied" end

	local token = {}
	locked[sensor] = token
	task.delay(3, function()
		if locked[sensor] == token then locked[sensor] = nil end
	end)
	local model, failure = Factory.spawn(source, player, function()
		if menuByPlayer[player] ~= gui or not gui.Parent or not nearby(player, board) then return "Move closer" end
		if not canAccess(player, template) or (guided and not isLead(player)) then return "Unavailable" end
		if locked[sensor] ~= token or occupied(sensor, source) then return "Track occupied" end
		return nil
	end,convert)
	if not model then
		if locked[sensor] == token then locked[sensor] = nil end
		return failure or "Try again"
	end
	return "Spawned"
end

-- Coalesce selections from the same player and space work across the server.
-- One user cannot fill the entire queue by clicking several boards in a row.
local RunService = game:GetService("RunService")
local queue, queued = {}, {}
local draining = false
local function queuePreview(player, deliver)
	if not queued[player] then table.insert(queue, player) end
	queued[player] = deliver
	if draining then return end
	draining = true
	task.defer(function()
		while #queue > 0 do
			RunService.Heartbeat:Wait()
			local user = table.remove(queue, 1)
			local job = queued[user]
			queued[user] = nil
			if job then
				local ok, err = pcall(job)
				if not ok then warn("Preview delivery failed", err) end
			end
		end
		draining = false
	end)
end

local function bind(board)
	local detector = board:FindFirstChildOfClass("ClickDetector")
	local source = detector and detector:FindFirstChild("Script")
	local original = source and source:FindFirstChild("ScreenGui")
	if not original then return end
	local allowed = {}
	for _, ref in original:GetDescendants() do
		if ref:IsA("ObjectValue") and ref.Name == "Model" and ref.Value and ref.Value:IsA("Model") then
			local id = ref:GetAttribute("StockId")
			if id and ref.Value.Parent == Stock and ref.Value:GetAttribute("StockId") == id
				and not ref.Value:GetAttribute("EngineerV2") and not ref.Value:GetAttribute("RailCoachSet") then
				allowed[id] = ref.Value
			end
		end
	end
	detector.MouseClick:Connect(function(player)
		local container = player:FindFirstChildOfClass("PlayerGui")
		if not container or pending[player] or not nearby(player, board) then return end
		local previous = menuByPlayer[player]
		if previous and previous.Parent == container and previous:GetAttribute("Board") == board.Name then return end
		for _, open in container:GetChildren() do
			if open:IsA("ScreenGui") and open.Name == "RailroadSpawner" then open:Destroy() end
		end
		local gui = original:Clone()
		local choices = allowed
		if isLead(player) then
			gui:SetAttribute("PhysicsSelector",true)
			gui:SetAttribute("RailDrive",player:GetAttribute("RailDrivePreference")~=false)
			-- 765 has no entry on the original public board.
			if board.Name=="Engine spawner" then
				choices=table.clone(allowed)
				local button=Storage.Rail765Button:Clone()
				local engine=button.Model.Value
				button.Text="NKP 765"
				button.Name="NKP765"
				button:SetAttribute("EngineerCaption",button.Text)
				choices[engine:GetAttribute("StockId")]=engine
				button.Parent=gui.Free
			end
			local connection = player:GetAttributeChangedSignal("RailroadRank"):Connect(function()
				if menuByPlayer[player] == gui and not isLead(player) then
					menuByPlayer[player] = nil
					gui:Destroy()
				end
			end)
			gui.Destroying:Once(function() connection:Disconnect() end)
		end
		gui.Name = "RailroadSpawner"
		gui.Enabled = false
		gui:SetAttribute("Board", board.Name)
		menuByPlayer[player] = gui
		local delivery = Instance.new("Folder")
		delivery.Name = "PreviewDelivery"
		delivery.Parent = gui
		local remote = gui.Spawn
		local previewRequest, scheduled
		local function deliver()
			scheduled = false
			if gui ~= menuByPlayer[player] or not gui.Parent or not nearby(player, board) then return end
			local request = previewRequest
			if not request or not canAccess(player, request.template) then return end
			nextPreview[player] = os.clock() + 0.45
			local ok, model = pcall(Preview.get, request.template)
			if not ok then
				warn("Preview failed", request.template.Name, model)
				return
			end
			if previewRequest ~= request or gui ~= menuByPlayer[player] or not gui.Parent
				or not nearby(player, board) or not canAccess(player, request.template) then
				model:Destroy()
				return
			end
			delivery:ClearAllChildren()
			model:SetAttribute("Request", request.revision)
			model.Parent = delivery
		end
		remote.OnServerEvent:Connect(function(sender, action, id, revision, guided)
			if sender ~= player or gui ~= menuByPlayer[player] then return end
			if action == "close" then
				menuByPlayer[player] = nil
				gui:Destroy()
				return
			end
			if pending[player] then return end
			if action=="physics" then
				if gui:GetAttribute("PhysicsSelector") and isLead(player) and typeof(id)=="boolean" and nearby(player,board) then
					player:SetAttribute("RailDrivePreference",id)
				end
				return
			end
			if guided~=nil and typeof(guided)~="boolean" then return end
			if guided and (not isLead(player) or not gui:GetAttribute("PhysicsSelector")) then return end
			local template = type(id) == "string" and choices[id]
			if template and not canAccess(player, template) then return end
			if action == "preview" then
				if not template or type(revision) ~= "number" or revision % 1 ~= 0
					or revision <= 0 or revision > 1000000 or not nearby(player, board) then return end
				previewRequest = { template = template, revision = revision }
				if not scheduled then
					scheduled = true
					task.delay(math.max(0, (nextPreview[player] or 0) - os.clock()), function()
						if gui == menuByPlayer[player] and gui.Parent then queuePreview(player, deliver) end
					end)
				end
				return
			end
			if action ~= "spawn" then return end
			if not template or not nearby(player, board) then
				remote:FireClient(player, "Move closer")
				return
			end
			if (nextRequest[player] or 0) > os.clock() then
				remote:FireClient(player, "Please wait")
				return
			end
			nextRequest[player] = os.clock() + 1
			previewRequest = nil
			pending[player] = true
			local ok, status, pass = pcall(spawnFor, player, board, gui, template, guided==true)
			pending[player] = nil
			if not ok then
				warn("Spawn failed", status)
				status = "Try again"
			end
			if gui ~= menuByPlayer[player] or not gui.Parent then return end
			if status == "Spawned" then
				menuByPlayer[player] = nil
				gui:Destroy()
			else
				remote:FireClient(player, status, pass)
			end
		end)
		gui.Parent = container
	end)
end

Players.PlayerRemoving:Connect(function(player)
	queued[player] = nil
	pending[player], nextRequest[player], menuByPlayer[player], nextPreview[player] = nil, nil, nil, nil
end)
for _, board in boards:GetChildren() do bind(board) end
