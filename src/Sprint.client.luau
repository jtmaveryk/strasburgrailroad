local input = game:GetService("UserInputService")
local guiService = game:GetService("GuiService")
local player = game:GetService("Players").LocalPlayer
local sprintSpeed = 32

local playerGui = player:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui")
gui.Name = "SprintControls"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Name = "SprintButton"
button.AnchorPoint = Vector2.new(0.5, 1)
button.Visible = false
button.Selectable = false
button.Font = Enum.Font.GothamBold
button.TextColor3 = Color3.new(1, 1, 1)
button.TextTransparency = 0.12
button.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0.5, 0)
corner.Parent = button
local ring = Instance.new("UIStroke")
ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
ring.Thickness = 1.5
ring.Transparency = 0.64
ring.Color = Color3.new(1, 1, 1)
ring.Parent = button

-- Follow Jump's upper-right corner, leaving the two touch targets separate.
local jumpButton
local function layout()
	local small = math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) <= 500
	local size = small and 50 or 62
	button.Size = UDim2.fromOffset(size, size)
	button.TextSize = small and 13 or 15
	if jumpButton and jumpButton.Parent and jumpButton.AbsoluteSize.X > 0 then
		local top = jumpButton.AbsolutePosition - gui.AbsolutePosition
		local x = math.min(top.X + jumpButton.AbsoluteSize.X, gui.AbsoluteSize.X - size / 2 - 6)
		button.Position = UDim2.fromOffset(x, top.Y - 6)
	else
		button.Position = UDim2.new(1, -50, 1, -216)
	end
end

local function watchJump(child)
	if child.Name ~= "JumpButton" or not child:IsA("GuiButton") then return end
	if not child:FindFirstAncestor("TouchGui") or child == jumpButton then return end
	jumpButton = child
	child:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
	child:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
playerGui.DescendantAdded:Connect(watchJump)
local touchGui = playerGui:FindFirstChild("TouchGui")
local jump = touchGui and touchGui:FindFirstChild("JumpButton", true)
if jump then watchJump(jump) end
layout()

local humanoid, previousSpeed
local holdingShift = false
local function updateButton()
	button.Visible = input.PreferredInput == Enum.PreferredInput.Touch
		and humanoid ~= nil and humanoid.Health > 0 and not humanoid.Sit
		and not player:GetAttribute("RailFreecamActive")
	button.Text = previousSpeed and "Walk" or "Sprint"
	button.BackgroundColor3 = previousSpeed and Color3.fromRGB(40, 71, 61) or Color3.fromRGB(12, 15, 19)
	button.BackgroundTransparency = previousSpeed and 0.32 or 0.55
end

local function release()
	local restore = previousSpeed
	previousSpeed = nil
	holdingShift = false
	if restore and humanoid.Parent and humanoid.WalkSpeed == sprintSpeed then
		humanoid.WalkSpeed = restore
	end
	updateButton()
end

local function sprint()
	if not humanoid or humanoid.Health <= 0 or humanoid.Sit then return end
	if input:GetFocusedTextBox() or guiService.MenuIsOpen or player:GetAttribute("RailFreecamActive") then return end
	if humanoid.WalkSpeed > 0 and humanoid.WalkSpeed < sprintSpeed then
		previousSpeed = humanoid.WalkSpeed
		humanoid.WalkSpeed = sprintSpeed
		updateButton()
	end
end

-- Keep Shift as a hold, including the existing processed-input check.
input.InputBegan:Connect(function(key, processed)
	if not processed and key.KeyCode == Enum.KeyCode.LeftShift then
		sprint()
		holdingShift = previousSpeed ~= nil
	end
end)
input.InputEnded:Connect(function(key)
	if holdingShift and key.KeyCode == Enum.KeyCode.LeftShift then release() end
end)

local context = Instance.new("InputContext")
context.Name = "SprintControls"
local toggle = Instance.new("InputAction")
toggle.Name = "ToggleSprint"
toggle.Parent = context
local stick = Instance.new("InputBinding")
stick.Name = "Gamepad"
stick.KeyCode = Enum.KeyCode.ButtonL3
stick.Parent = toggle
local touch = Instance.new("InputBinding")
touch.Name = "Touch"
touch.UIButton = button
touch.Parent = toggle
toggle.Pressed:Connect(function()
	if previousSpeed then release() else sprint() end
end)
context.Parent = game:GetService("ReplicatedStorage")

local connections = {}
local function clearCharacter()
	for _, connection in connections do connection:Disconnect() end
	table.clear(connections)
	release()
	humanoid = nil
	button.Visible = false
end

local function trackCharacter(character)
	local body = character:WaitForChild("Humanoid")
	if character ~= player.Character then return end
	clearCharacter()
	humanoid = body
	connections.sit = body:GetPropertyChangedSignal("Sit"):Connect(release)
	connections.died = body.Died:Connect(release)
	connections.speed = body:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
		-- A different script can slow or immobilize the player during a sprint.
		if body == humanoid and previousSpeed and body.WalkSpeed ~= sprintSpeed then release() end
	end)
	updateButton()
end

input:GetPropertyChangedSignal("PreferredInput"):Connect(updateButton)
input.WindowFocusReleased:Connect(release)
input.GamepadDisconnected:Connect(release)
guiService.MenuOpened:Connect(release)
player:GetAttributeChangedSignal("RailFreecamActive"):Connect(release)
player.CharacterRemoving:Connect(clearCharacter)
player.CharacterAdded:Connect(trackCharacter)
if player.Character then trackCharacter(player.Character) end
