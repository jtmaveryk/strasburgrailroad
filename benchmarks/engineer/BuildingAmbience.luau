-- Studio Play client. A stationary camera in a disposable room, including
-- a non-collidable roof, clear glazing and an invisible door trigger.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsClient())
local cam=workspace.CurrentCamera
local before,mode=cam.CFrame,cam.CameraType
local room=Instance.new("Model",workspace)
local origin=CFrame.new(0,3000,0)
local function panel(x,y,z,sx,sy,sz)
	local p=Instance.new("Part")
	p.Anchored,p.CanCollide,p.CanTouch=true,false,false
	p.Size=Vector3.new(sx,sy,sz)
	p.CFrame=origin*CFrame.new(x,y,z)
	p.Parent=room
	return p
end
local bus=game.SoundService.EngineerV2Audio
local readings={}
local function sample(name)
	task.wait(if name=="sealed" then 5 else 2.8)
	local high=bus.CoachWalls.HighGain
	local field=bus.FieldWind.Volume
	table.insert(readings,string.format("%s: %.1f dB, wind %.3f",name,high,field))
	return high,field
end
local function test()
	cam.CameraType=Enum.CameraType.Scriptable
	run:BindToRenderStep("BuildingAudioCheck",3000,function() cam.CFrame=origin end)
	local outside,air=sample("outdoors")
	assert(outside==0 and air>.1)
	local roof=panel(0,8,0,25,1,25)
	local north=panel(0,0,-12,25,18,1)
	panel(0,0,12,25,18,1)
	panel(-12,0,0,1,18,25)
	panel(12,0,-7.5,1,18,9)
	panel(12,0,7.5,1,18,9)
	panel(12,0,0,1,18,6).Transparency=1
	local door=panel(12,0,0,1,18,6)
	door.Material=Enum.Material.Glass
	door.Transparency=.8
	local sealed,quiet=sample("sealed")
	assert(sealed<=-17 and quiet==0 and not bus.FieldWind.IsPlaying)
	door:Destroy()
	local gap,leak=sample("door open")
	assert(gap>sealed and gap<0 and leak>0 and leak<air)
	north:Destroy()
	local shed=sample("open side")
	assert(shed>gap and shed<0)
	roof:Destroy()
	local sky=sample("no roof")
	assert(sky==0 and bus.FieldWind.IsPlaying)
end
local ok,err=pcall(test)
run:UnbindFromRenderStep("BuildingAudioCheck")
cam.CFrame,cam.CameraType=before,mode
room:Destroy()
assert(ok,tostring(err).."\n"..table.concat(readings,"\n"))
return table.concat(readings,"\n")
