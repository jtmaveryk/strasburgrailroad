-- Share one interaction module. On 90 the two handles are baked into
-- the cab mesh. Register their centers and bounds in seat coordinates.
local storage=game.ServerStorage
local stock=storage.RailroadStock
local s=stock["90 (Engineer V2)"]:FindFirstChild("Drive",true)
local frame=stock["765"]["GUI Drive"].Drive.Car.Frame
assert(not game:GetService("RunService"):IsRunning() and game.PlaceId==5690559708)
local shared=storage.EngineerV2Cab
if not shared:FindFirstChild("CabControls") then frame.CabControls.Parent=shared end
local function grip(name,offset,size)
	local a=s:FindFirstChild(name) or Instance.new("Attachment")
	a.Name=name
	a.CFrame=offset
	a:SetAttribute("Size",size)
	a.Parent=s
end
grip("ThrottleGrip",CFrame.new(-.99,4.43,-3.31)*CFrame.Angles(0,-.08,-.18),Vector3.new(.61,.16,.16))
grip("ReverseGrip",CFrame.new(-.70,3.46,-3.09),Vector3.new(.22,.40,.20))
return shared.CabControls:GetFullName()
