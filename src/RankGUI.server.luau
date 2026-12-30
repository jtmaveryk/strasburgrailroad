local Players = game:GetService("Players")
local Groups = game:GetService("GroupService")

local function setup(player)
	local stats = player:FindFirstChild("leaderstats") or Instance.new("Folder")
	stats.Name = "leaderstats"
	stats.Parent = player
	local title = stats:FindFirstChild("Rank") or Instance.new("StringValue")
	title.Name = "Rank"
	title.Value = "Guest"
	title.Parent = stats

	local function display(character)
		local head = character:WaitForChild("Head", 10)
		if not head or player.Character ~= character or head:FindFirstChild("Rank") then return end
		local badge = script.Rank:Clone()
		badge.Adornee = head
		badge.Frame.TextLabel.Text = title.Value
		badge.Frame.Name1.Text = player.Name
		badge.Frame.Name1.TextColor3 = Color3.new(1,1,1)
		badge.Parent = head
	end
	player.CharacterAdded:Connect(display)
	player.CharacterAppearanceLoaded:Connect(display)
	if player.Character then task.spawn(display, player.Character) end

	for attempt = 1, 3 do
		if player.Parent ~= Players then return end
		local ok, membership = pcall(Groups.GetRolesInGroupAsync, Groups, player.UserId, 445190)
		if ok then
			local rank, name = 0, "Guest"
			for _, role in membership.Roles or {} do
				if role.Rank > rank then rank, name = role.Rank, role.Name end
			end
			if player.Parent ~= Players then return end
			player:SetAttribute("RailroadRank", rank)
			title.Value = name
			local head = player.Character and player.Character:FindFirstChild("Head")
			local badge = head and head:FindFirstChild("Rank")
			if badge then badge.Frame.TextLabel.Text = name end
			return
		end
		task.wait(attempt * 2)
	end
	warn("Group rank unavailable for", player.UserId)
end

Players.PlayerAdded:Connect(setup)
for _, player in Players:GetPlayers() do task.spawn(setup, player) end
