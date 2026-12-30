local gui = script.Parent
local player = game:GetService("Players").LocalPlayer
local content = game:GetService("ContentProvider")
local closed = false
local function close()
	if closed then return end
	closed = true
	gui:Destroy()
end

gui.TextButton.Activated:Connect(close)
task.delay(12, close)
gui.TextButton.ZIndex = 12
gui.Enabled = true
local title = gui.Bar
local fill = title.Bar
fill.Position = title.Frame.Position
local function stage(message, amount)
	title.Text = message
	fill.Size = UDim2.fromScale(title.Frame.Size.X.Scale * amount, 1)
end

local ok, err = pcall(function()
	stage("Joining Strasburg Railroad", 0.15)
	if not game:IsLoaded() then game.Loaded:Wait() end
	if closed then return end
	stage("Loading interface", 0.5)
	local images = {}
	for _, child in gui:GetChildren() do
		if child:IsA("ImageLabel") then table.insert(images, child) end
	end
	content:PreloadAsync(images)
	if closed then return end
	stage("Waiting for character", 0.8)
	local character = player.Character or player.CharacterAdded:Wait()
	character:WaitForChild("HumanoidRootPart", 8)
	if closed then return end
	stage("Welcome to Strasburg", 1)
	task.wait(0.15)
end)
if not ok then warn("Loading screen:", err) end
close()
