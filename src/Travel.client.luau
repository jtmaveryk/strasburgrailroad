local player = game:GetService("Players").LocalPlayer
local menu = script.Parent
local playerGui = menu.Parent
local panel = playerGui:WaitForChild("Teleport")
local toggle = menu.Frame.ImageButton
local busy = false

toggle.Activated:Connect(function()
	panel.Enabled = not panel.Enabled
end)

-- The nine fixed destinations are between 1.4 and 24 studs above their walkable surfaces.
-- Streaming requests can time out without loading the floor. Never land on a moving consist.
local function waitForLanding(character, destination)
	local options = RaycastParams.new()
	options.FilterDescendantsInstances = {character}
	options.RespectCanCollide = true
	local start = destination + Vector3.yAxis * 0.2
	local deadline = os.clock() + 2
	repeat
		if character ~= player.Character then return false end
		local hit = workspace:Raycast(start, -Vector3.yAxis * 26, options)
		if hit and hit.Normal.Y >= 0.65 and hit.Material ~= Enum.Material.Water
			and (hit.Instance == workspace.Terrain or hit.Instance.Anchored) then
			return true
		end
		task.wait(0.1)
	until os.clock() >= deadline
	return false
end

local function travel(button, destination)
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if busy or not root or not hum or hum.Sit or hum.Health <= 0 then return end
	busy = true
	local label = button.Text
	button.Text = "Traveling…"
	local ok, err = pcall(function()
		if workspace.StreamingEnabled then
			player:RequestStreamAroundAsync(destination, 8)
		end
		if not waitForLanding(character, destination) then return false end
		if character ~= player.Character or root.Parent ~= character or hum.Parent ~= character
			or hum.SeatPart or hum.Sit or hum.Health <= 0 then return end
		root.CFrame = CFrame.new(destination)
		root.AssemblyLinearVelocity = Vector3.zero
		panel.Enabled = false
	end)
	if not ok or err == false then
		if not ok then warn("Travel unavailable:", err) end
		button.Text = "Try again"
		task.wait(1)
	end
	button.Text = label
	busy = false
end

for _, button in panel.Frame.ScrollingFrame:GetChildren() do
	if button:IsA("TextButton") then
		button.Activated:Connect(function()
			local source = button:FindFirstChild("LocalScript")
			local place = source and source:FindFirstChild("Place")
			if place and place:IsA("Vector3Value") then
				travel(button, place.Value)
			else
				warn("Missing travel destination", button.Name)
			end
		end)
	end
end
