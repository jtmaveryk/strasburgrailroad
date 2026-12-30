-- Run in Studio Server Play, using a detached copy of the road signal controller.
local rs=game:GetService("RunService")
assert(rs:IsStudio() and rs:IsRunning() and rs:IsServer() and game.PlaceId==5690559708)
local folder=Instance.new("Folder")
folder.Name="TemporaryRoadTest"
local function fixture()
	local scriptCopy=workspace["Man Made Objects"].Signal.MasterScript.BlinkScript:Clone()
	assert(#scriptCopy:GetChildren()==0)
	scriptCopy.Parent=folder
	local lamp=Instance.new("Part")
	lamp.Anchored=true lamp.CFrame=CFrame.new(0,4100,0)
	lamp.Parent=folder
	local on=Instance.new("SurfaceLight",lamp)
	on.Name="On" on.Enabled=false
	local off=Instance.new("SurfaceLight",lamp)
	off.Name="Off"
	local bulb=Instance.new("SurfaceLight",lamp)
	bulb.Enabled=false
	folder.Parent=workspace
	task.wait(.15)
	assert(not on.Enabled and off.Enabled and not bulb.Enabled,"Idle")
	local request=Instance.new("ObjectValue")
	request.Value=lamp request.Parent=scriptCopy
	task.wait(.12)
	assert(on.Enabled and not off.Enabled and bulb.Enabled and bulb.Range==30,"Requested")
	task.wait(.5)
	assert(not on.Enabled and off.Enabled and not bulb.Enabled,"Phase")
	task.wait(.5)
	assert(on.Enabled and not off.Enabled and bulb.Enabled,"Repeating")
	request:Destroy()
	task.wait(.12)
	assert(not on.Enabled and off.Enabled and not bulb.Enabled,"Stopped")
end
local ok,why=pcall(fixture)
folder:Destroy()
return game.HttpService:JSONEncode({passed=ok,reason=why})
