-- Solo Play client. Sample the real output in clear air away from trains.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsClient())
local cam=workspace.CurrentCamera
local before,mode,hour=cam.CFrame,cam.CameraType,game.Lighting.ClockTime
local bus=game.SoundService.EngineerV2Audio
local meter=Instance.new("AudioAnalyzer",bus)
local wire=Instance.new("Wire",meter)
wire.SourceInstance,wire.TargetInstance=bus.AudioLimiter,meter
local results={}
local function measure(time)
	game.Lighting.ClockTime=time
	task.wait(4.6)
	local power=0
	for _=1,30 do
		task.wait(.05)
		power+=meter.RmsLevel^2
	end
	local rms=math.sqrt(power/30)
	table.insert(results,string.format("%02d h wind %.2f, birds %.2f, crickets %.2f, night wind %.2f, RMS %.5f",
		time,bus.FieldWind.Volume,bus.DistantBirds.Volume,bus.NightCrickets.Volume,bus.NightWind.Volume,rms))
	return rms
end
local function test()
	cam.CameraType=Enum.CameraType.Scriptable
	run:BindToRenderStep("NightAudioCheck",3000,function() cam.CFrame=CFrame.new(0,3000,0) end)
	measure(12)
	assert(bus.DistantBirds.IsPlaying and not bus.NightCrickets.IsPlaying and not bus.NightWind.IsPlaying)
	local day=bus.FieldWind.Volume
	measure(18)
	assert(bus.DistantBirds.IsPlaying and bus.NightCrickets.IsPlaying)
	local dusk=bus.NightCrickets.Volume
	measure(0)
	assert(bus.FieldWind.Volume<day*.5 and bus.NightWind.IsPlaying and not bus.DistantBirds.IsPlaying)
	assert(bus.NightCrickets.IsPlaying and bus.NightCrickets.Volume<dusk)
	for _,call in {bus.DistantOwl,bus.OwlReply} do
		assert(call.IsReady and not call.Looping and call.Wire.TargetInstance.Wire.TargetInstance==bus.CoachWalls)
	end
	local deadline=os.clock()+17
	repeat task.wait(.1) until bus.DistantOwl.IsPlaying or bus.OwlReply.IsPlaying or os.clock()>deadline
	local call=if bus.DistantOwl.IsPlaying then bus.DistantOwl else bus.OwlReply
	assert(call.IsPlaying and call.Volume>0)
	table.insert(results,call.Name.." played")
	measure(7)
	assert(bus.DistantBirds.Volume>1.5 and not bus.NightWind.IsPlaying and not bus.NightCrickets.IsPlaying)
	assert(not bus.DistantOwl.IsPlaying and not bus.OwlReply.IsPlaying)
end
local ok,err=pcall(test)
run:UnbindFromRenderStep("NightAudioCheck")
cam.CFrame,cam.CameraType=before,mode
game.Lighting.ClockTime=hour
meter:Destroy()
assert(ok,tostring(err).."\n"..table.concat(results,"\n"))
return table.concat(results,"\n")
