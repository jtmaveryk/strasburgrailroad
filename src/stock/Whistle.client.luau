local gui = script.Parent
local ref = gui:WaitForChild("Seat")
local deadline = os.clock() + 5
while not ref.Value and os.clock() < deadline do task.wait(0.1) end
local seat = ref.Value
if not seat then gui:Destroy() return end
local remote = seat:WaitForChild("RemoteEvent")
local frame = gui:WaitForChild("Frame")
local button = frame:WaitForChild("Whistle")
local air = frame:WaitForChild("Air")
local key = gui:GetAttribute("WhistleKey")
local held

local function release()
	if not held then return end
	held = nil
	air.Visible = false
	remote:FireServer({[key] = false})
end

button.InputBegan:Connect(function(input)
	if held or (input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch) then return end
	held = input
	air.Visible = true
	remote:FireServer({[key] = true})
end)
game:GetService("UserInputService").InputEnded:Connect(function(input)
	if held == input then release() end
end)
game:GetService("UserInputService").WindowFocusReleased:Connect(release)
local speedometer = frame:FindFirstChild("Speedometer")
if speedometer then
	local needle = speedometer:WaitForChild("Needle")
	while gui.Parent and seat.Parent do
		local angle = math.round(math.abs(seat.CFrame:VectorToObjectSpace(seat.AssemblyLinearVelocity).Z) * 3.6) - 180
		if needle.Rotation ~= angle then needle.Rotation = angle end
		task.wait(1/20)
	end
end
