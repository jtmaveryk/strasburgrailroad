-- One copy lives on the seated character. Watch this seat and occupant only.
local character = script.Parent
local humanoid = character:FindFirstChildOfClass("Humanoid")
local main = script:WaitForChild("Main", 3)
local reference = main and main:WaitForChild("Seat", 3)
if not humanoid or not reference then
	script:Destroy()
	return
end

-- Allow the seat and its weld to replicate when a coach streams in.
local deadline = os.clock() + 2
local weld, seat
repeat
	weld = reference.Value
	seat = humanoid.SeatPart
	if weld and seat and weld.Parent == seat then break end
	task.wait()
until not humanoid.Parent or os.clock() >= deadline
if not weld or not seat or weld.Parent ~= seat or not humanoid.Parent then
	script:Destroy()
	return
end

local done = false
local function release(resetCamera)
	if done then return end
	done = true
	local camera = workspace.CurrentCamera
	if resetCamera and camera and humanoid.Parent and humanoid.Health > 0
		and (not humanoid.SeatPart or humanoid.SeatPart == seat) then
		camera.CameraSubject = humanoid
		camera.CameraType = Enum.CameraType.Custom
	end
	script:Destroy()
end

local function checkSeat()
	if humanoid.SeatPart ~= seat or weld.Parent ~= seat or not seat:IsDescendantOf(workspace) then
		release(true)
	end
end

humanoid:GetPropertyChangedSignal("SeatPart"):Connect(checkSeat)
weld.AncestryChanged:Connect(checkSeat)
-- Let Roblox handle jump-to-exit even at speed. The seat change still restores the camera.
checkSeat()
