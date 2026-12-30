-- Studio solo client. Spawn one Rail Drive engine with StockFactory and
-- stream it to the player first. Only the client's speed input is simulated.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and run:IsRunning())
local models=game.CollectionService:GetTagged("RailGuided90")
assert(#models==1,"Stream exactly one engine")
local model=models[1]
local drive=model:FindFirstChild("Drive",true)
local engine,tender=model.RailEngine,model.RailTender
local cam=workspace.CurrentCamera
local before,mode,hour=cam.CFrame,cam.CameraType,game.Lighting.ClockTime
local speed,left,right=drive:GetAttribute("RailSpeed"),drive:GetAttribute("LeftWindowOpen"),drive:GetAttribute("RightWindowOpen")
assert(speed==0,"Use a parked engine")
local bus=game.SoundService.EngineerV2Audio
local wind,field=bus.CoachSlipstream,bus.FieldWind
local walls=bus.CoachWalls
local records={}
local pose
local function measure(name,part,offset,duration)
	pose=function() return part.CFrame*offset end
	task.wait(duration or 1.65)
	local high=walls.HighGain
	table.insert(records,string.format("%s EQ %.1f dB, wind %.3f, floor %.3f, field %.3f",
		name,high,wind.Volume,bus.CoachFloor.Volume,field.Volume))
	assert(field.IsPlaying and field.Wire.Connected)
	return wind.Volume,high
end
local function test()
	cam.CameraType=Enum.CameraType.Scriptable
	run:BindToRenderStep("OutdoorAudioCheck",3000,function()
		if pose then cam.CFrame=pose() end
	end)
	game.Lighting.ClockTime=12
	measure("trackside",engine,CFrame.new(0,7,13))
	-- The default locomotive berths are inside an open-ended shed.
	assert(bus.DistantBirds.IsPlaying and not wind.IsPlaying and walls.HighGain> -18)
	assert(field.Wire.TargetInstance.Wire.TargetInstance==walls)
	local cab=CFrame.new(drive:GetAttribute("CabEye") or Vector3.new(0,3.5,0))
	drive:SetAttribute("LeftWindowOpen",false)
	drive:SetAttribute("RightWindowOpen",false)
	drive:SetAttribute("RailSpeed",36)
	local closed,loss=measure("cab",drive,cab)
	assert(loss< -8 and closed>.01 and closed<.08)
	local whistle=drive.Parent.GOING.WhistleMouth.Whistle
	assert(whistle.AudioInteractionGroup==cam.RailDriveListener.AudioInteractionGroup)
	assert(cam.RailDriveListener.Wire.TargetInstance==walls)
	if model:HasTag("Berkshire765") then
		drive:SetAttribute("LeftWindowOpen",true)
		local one,h1=measure("one window",drive,cab)
		drive:SetAttribute("RightWindowOpen",true)
		local two,h2=measure("both windows",drive,cab)
		assert(one>closed and two>one and h2>h1 and h1>loss)
	end
	local board,open=measure("running board",engine,CFrame.new(3,18,6))
	assert(open==0 and board>closed*2)
	drive:SetAttribute("RailSpeed",-36)
	local deck,exposed=measure("tender",tender,CFrame.new(-8,21,0))
	assert(exposed==0 and deck>.035 and deck<.09 and bus.CoachFloor.IsPlaying)
	local wake=measure("passing",engine,CFrame.new(0,7,13))
	assert(wake>.002 and wake<deck and not bus.CoachFloor.IsPlaying)
	drive:SetAttribute("RailSpeed",0)
	game.Lighting.ClockTime=0
	measure("night",tender,CFrame.new(0,21,0),4.5)
	assert(not wind.IsPlaying and bus.NightCrickets.IsPlaying and not bus.DistantBirds.IsPlaying)
end
local ok,err=pcall(test)
run:UnbindFromRenderStep("OutdoorAudioCheck")
cam.CFrame,cam.CameraType=before,mode
game.Lighting.ClockTime=hour
drive:SetAttribute("RailSpeed",speed)
drive:SetAttribute("LeftWindowOpen",left)
drive:SetAttribute("RightWindowOpen",right)
assert(ok,tostring(err).."\n"..table.concat(records,"\n"))
return table.concat(records,"\n")
