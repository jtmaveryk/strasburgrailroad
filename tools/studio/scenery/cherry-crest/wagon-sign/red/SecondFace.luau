assert(game.PlaceId == 5690559708 and not game:GetService("RunService"):IsRunning())
local s = workspace.Scenery["Cherry Crest | Farm Tour Wagon Ride"]
local p = s.PaintedPlanks
local f = s.TourRelief
assert(f.MeshId == "rbxassetid://92722273167727" and p.MeshId == "rbxassetid://74649844250276")
assert(not s:FindFirstChild("TourReliefBack"))
local cf = p.CFrame
local h = game:GetService("ChangeHistoryService")
local r = f:Clone()
r.Name = "TourReliefBack"
r.CFrame = cf * CFrame.Angles(0, math.pi, 0) * CFrame.new(Vector3.new(0.08085, 0.1109387, -0.1431) * s:GetScale())
r.CanCollide = false
r.CanTouch = false
r.CanQuery = false
r.Anchored = true
h:SetWaypoint("Before second Farm Tour face")
r.Parent = s
h:SetWaypoint("Make Farm Tour readable from both sides")
return game.HttpService:JSONEncode({
	tostring(s:GetPivot()),
	f.CFrame.LookVector:Dot(r.CFrame.LookVector),
	tostring(cf:ToObjectSpace(r.CFrame)),
	s:GetPivot() == cf,
})
