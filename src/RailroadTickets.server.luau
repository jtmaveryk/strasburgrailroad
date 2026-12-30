local Players = game:GetService("Players")
local market = game:GetService("MarketplaceService")
local storage = game:GetService("ServerStorage")
local passes = {
	[12050469] = "Presidents_Car_Ticket",
	[12050582] = "First_Class_Ticket",
}

local owned = {}
local function grant(player, id)
	local character = player.Character
	if not character or not passes[id] then return end
	local backpack = player:WaitForChild("Backpack", 10)
	local name = passes[id]
	if not backpack or player.Character ~= character then return end
	if backpack:FindFirstChild(name) or character:FindFirstChild(name) then return end
	local template = storage:FindFirstChild(name)
	if template and template:IsA("Tool") then
		template:Clone().Parent = backpack
	end
end

local function setup(player)
	local cache = {}
	owned[player] = cache
	local function spawnTickets()
		for id in cache do task.spawn(grant, player, id) end
	end
	player.CharacterAdded:Connect(spawnTickets)
	for id in passes do
		task.spawn(function()
			for attempt = 1, 3 do
				if owned[player] ~= cache then return end
				local ok, has = pcall(market.UserOwnsGamePassAsync, market, player.UserId, id)
				if ok then
					if has and owned[player] == cache then
						cache[id] = true
						grant(player, id)
					end
					return
				end
				task.wait(attempt * 2)
			end
			warn("Ticket ownership check unavailable", player.UserId, id)
		end)
	end
end

Players.PlayerRemoving:Connect(function(player) owned[player] = nil end)
market.PromptGamePassPurchaseFinished:Connect(function(player, id, bought)
	if bought and passes[id] and owned[player] then
		owned[player][id] = true
		grant(player, id)
	end
end)
Players.PlayerAdded:Connect(setup)
for _, player in Players:GetPlayers() do setup(player) end

-- Doors on spawned coaches use the same server-owned pass state as the two tools.
-- A character's cooldown exists only for the short interval after an actual touch.
local tags = game:GetService("CollectionService")
local connections = {}
local function bindDoor(door)
	if connections[door] or not door:IsA("BasePart") or not door:IsDescendantOf(workspace) then return end
	local id = door:GetAttribute("TicketPass")
	if not passes[id] then return end
	local recent = {}
	connections[door] = door.Touched:Connect(function(part)
		local character = part.Parent
		local player = character and Players:GetPlayerFromCharacter(character)
		local access = player and owned[player]
		if not access or not access[id] or recent[player] then return end
		local human = character:FindFirstChildOfClass("Humanoid")
		if not human or human.Health <= 0 or human.SeatPart then return end
		recent[player] = true
		task.delay(0.3, function() recent[player] = nil end)
		local bottom = door.Position - Vector3.yAxis * (door.Size.Y / 2)
		local forward = door.CFrame.LookVector
		local side = if (part.Position - bottom):Dot(forward) < 0 then 1 else -1
		character:MoveTo(bottom + forward * (3 * side))
	end)
end
tags:GetInstanceAddedSignal("RailTicketDoor"):Connect(bindDoor)
tags:GetInstanceRemovedSignal("RailTicketDoor"):Connect(function(door)
	if connections[door] then connections[door]:Disconnect() connections[door] = nil end
end)
for _, door in tags:GetTagged("RailTicketDoor") do bindDoor(door) end
