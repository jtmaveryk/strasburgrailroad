-- Run on a Studio Play client with CoachAmbience installed. Synthetic
-- speed and camera positions exercise the actual listener and asset graph.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsClient())
local cam=workspace.CurrentCamera
local before,mode=cam.CFrame,cam.CameraType
local set=Instance.new("Model")
set.Name="Coach audio check"
set:SetAttribute("RailDrive",true)
set:SetAttribute("RailCoachSet",true)
local unit=Instance.new("Model",set)
local body=Instance.new("Part",unit)
body.Name="RailBody"
body.Transparency=1
body.CanCollide,body.CanQuery,body.CanTouch=false,false,false
body.Anchored=true
body.Position=Vector3.new(0,3000,0)
body:SetAttribute("CoachHalfLength",42)
body:SetAttribute("RailSpeed",36)
body:SetAttribute("OpenAir",true)
set.Parent=workspace
unit:AddTag("RailCoach")
local height=10
local function test()
	cam.CameraType=Enum.CameraType.Scriptable
	run:BindToRenderStep("CoachAudioCheck",3000,function()
		cam.CFrame=body.CFrame*CFrame.new(0,height,0)
	end)
	local bus=game.SoundService:WaitForChild("EngineerV2Audio",5)
	local floor=assert(bus:WaitForChild("CoachFloor",4))
	local wind=assert(bus:WaitForChild("CoachSlipstream",4))
	local walls=bus.CoachWalls
	local timeout=os.clock()+10
	repeat task.wait(.1) until (floor.IsPlaying and wind.IsPlaying) or os.clock()>timeout
	task.wait(1.7)
	assert(floor.IsPlaying and wind.IsPlaying and wind.Volume>.05 and wind.Volume<.075 and walls.HighGain==0,"open")
	local cruise=wind.Volume
	body:SetAttribute("RailSpeed",12)
	task.wait(1.8)
	local slow=wind.Volume
	assert(wind.IsPlaying and slow>.006 and slow<cruise*.35,"low speed")
	body:SetAttribute("RailSpeed",85)
	task.wait(2)
	local fast=wind.Volume
	assert(wind.IsPlaying and fast>cruise and fast<.135 and bus.CoachSlipstreamTone.HighGain<=-7,"fast")
	body:SetAttribute("RailSpeed",36)
	task.wait(1.6)
	print(string.format("Slipstream at 12, 36, 85 studs/s: %.4f %.4f %.4f",slow,cruise,fast))
	local normal=floor.PlaybackSpeed
	body:SetAttribute("OpenAir",false)
	task.wait(1.8)
	assert(floor.IsPlaying and wind.Volume<.005 and walls.HighGain<=-17,"closed")
	body:SetAttribute("RailSpeed",-12)
	task.wait(.7)
	assert(floor.IsPlaying and floor.PlaybackSpeed<normal,"reverse")
	body:SetAttribute("RailSpeed",0)
	task.wait(2)
	assert(not floor.IsPlaying and not wind.IsPlaying and walls.HighGain<=-17,"stationary")
	body:SetAttribute("RailSpeed",36)
	task.wait(.8)
	assert(floor.IsPlaying,"restart")
	height=28
	task.wait(2)
	assert(walls.HighGain==0 and not floor.IsPlaying and not wind.IsPlaying,"exterior")
	height=10
	task.wait(1.3)
	assert(walls.HighGain<=-17 and floor.IsPlaying,"return")
	unit:RemoveTag("RailCoach")
	task.wait(2)
	assert(walls.HighGain==0 and not floor.IsPlaying and not wind.IsPlaying,"unload")
end
local ok,err=pcall(test)
run:UnbindFromRenderStep("CoachAudioCheck")
cam.CFrame,cam.CameraType=before,mode
set:Destroy()
assert(ok,err)
return "Coach ambience passed open, closed, reverse, stop, restart, exterior, return and unload"
