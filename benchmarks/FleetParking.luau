-- Play Server only. Sample ten stationary spawns at the engine-house character position.
-- Repeat with automatic set to true, false, true, false, true. End Play after the series.
local automatic = true
local rs = game:GetService("RunService")
assert(game.PlaceId == 5690559708 and rs:IsStudio() and rs:IsRunning() and rs:IsServer())
local players = game.Players:GetPlayers()
assert(#players == 1)
local truck = workspace.Roads["Amish Truck"]
local seat = truck["2018 Kenworth W900"].Body.VehicleSeat
local control = seat.ATSGiver
local function anchors()
	local count = 0
	for _, obj in truck:GetDescendants() do
		-- The fixed Button1 is a separate roadside interaction and is always anchored.
		if obj:IsA("BasePart") and obj ~= truck:FindFirstChild("Button1") and obj.Anchored then count += 1 end
		if obj:IsA("VehicleSeat") or obj:IsA("Seat") then assert(not obj.Occupant) end
	end
	return count
end
assert((players[1].Character.HumanoidRootPart.Position - seat.Position).Magnitude > 400)
local before = anchors()
control:SetAttribute("AutoPark", automatic)
local start = os.clock()
repeat
	task.wait(0.2)
until (anchors() > 0) == automatic or os.clock() - start >= 13
local elapsed = os.clock() - start
task.wait(1.5)
local after = anchors()
return game.HttpService:JSONEncode({automatic=automatic, before=before, after=after, elapsed=elapsed, reached=(after > 0)==automatic})
