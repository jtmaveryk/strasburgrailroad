-- One synchronized voice per audible train, for every listener regardless of rank.
-- Each RailBody carries fixed overhead emitters. All coaches in a broadcast
-- share one playback clock and a single processed audio stream.
local tags=game:GetService("CollectionService")
local PA=require(game.ReplicatedStorage:WaitForChild("CoachPA"))
local audio=require(script.Parent:WaitForChild("EngineerAudio"))
local sessions,active,watched={},{},{}
local listener
local nearby={}
-- Keep the first few clips and the next cue warm for riders. Limit the
-- number of decoders even when more coaches enter streaming range.
local warm={}
local function source(i)
	local p=Instance.new("AudioPlayer")
	p.Name="AudioPlayer"
	p.Asset="rbxassetid://"..PA.lines[i].id
	p.Volume=.74
	return p
end
local function prepare(first)
	local keep={}
	local count=0
	for i=first,#PA.lines do
		if PA.lines[i].id==0 then continue end
		keep[i]=true
		if not warm[i] then
			local p=source(i)
			p.Parent=script
			warm[i]=p
		end
		count+=1
		if count==3 then break end
	end
	for i,p in warm do
		if not keep[i] then p:Destroy() warm[i]=nil end
	end
end
local function watch(car)
	if watched[car] or not car:IsDescendantOf(workspace) then return end
	local function update() active[car]=car:GetAttribute("PAPlayback") end
	local body=car:FindFirstChild("RailBody")
	if body and body:GetAttribute("CoachPA") then nearby[car]=body end
	watched[car]=car:GetAttributeChangedSignal("PAPlayback"):Connect(update)
	update()
end
tags:GetInstanceAddedSignal("RailCoach"):Connect(watch)
tags:GetInstanceRemovedSignal("RailCoach"):Connect(function(car)
	if watched[car] then watched[car]:Disconnect() end
	watched[car],active[car],nearby[car]=nil,nil,nil
end)
for _,car in tags:GetTagged("RailCoach") do watch(car) end

local function wire(from,to)
	local w=Instance.new("Wire")
	w.SourceInstance,w.TargetInstance=from,to
	w.Parent=from
	return w
end
local function newVoice(index,start)
	local folder=Instance.new("Folder")
	folder.Name="CoachPAVoice"
	folder.Parent=game:GetService("SoundService")
	local player=warm[index] or source(index)
	warm[index]=nil
	player.Parent=folder
	local eq=Instance.new("AudioEqualizer")
	eq.MidRange=NumberRange.new(310,3900)
	eq.LowGain,eq.MidGain,eq.HighGain=-13,1,-7
	eq.Parent=folder
	local compressor=Instance.new("AudioCompressor")
	compressor.Threshold,compressor.Ratio,compressor.Attack,compressor.Release=-17,2.4,.006,.125
	compressor.Parent=folder
	local room=Instance.new("AudioReverb")
	room.DryLevel,room.DecayTime,room.DecayRatio=0,.42,.44
	room.EarlyDelayTime,room.LateDelayTime=.009,.018
	room.HighCutFrequency=4300
	room.Parent=folder
	wire(player,eq)
	wire(eq,compressor)
	-- Split preamp gain so no individual fader needs more than 3x.
	local stages={}
	local prior=compressor
	for i=1,5 do
		local gain=Instance.new("AudioFader")
		gain.Name="Volume"..i
		gain.Parent=folder
		wire(prior,gain)
		stages[i]=gain
		prior=gain
	end
	local limit=Instance.new("AudioLimiter")
	limit.MaxLevel=-5
	limit.Parent=folder
	wire(prior,limit)
	local trim=Instance.new("AudioFader")
	trim.Name="SpeakerOverlap"
	trim.Parent=folder
	wire(limit,trim)
	wire(trim,room)
	return {folder=folder,player=player,eq=eq,room=room,stages=stages,trim=trim,start=start,outputs={}}
end
local function mix(s,token,spot)
	for car,outputs in s.outputs do
		if active[car]~=token or not car:IsDescendantOf(workspace) then
			for _,w in outputs do w:Destroy() end
			s.outputs[car]=nil
		end
	end
	local total=0
	for car,current in active do
		if current~=token then continue end
		local body=nearby[car]
		if not body then continue end
		local outputs=s.outputs[car]
		if not outputs then
			outputs={}
			s.outputs[car]=outputs
		end
		for i=1,body:GetAttribute("CoachPASpeakers") or 0 do
			local w=outputs[i]
			local speaker=w and w.TargetInstance
			if not speaker or not speaker.Parent then
				if w then w:Destroy() outputs[i]=nil end
				local point=body:FindFirstChild("CoachPASpeaker"..i)
				speaker=point and point:FindFirstChild("CoachPAEmitter")
				if not speaker then continue end
				outputs[i]=wire(s.room,speaker)
			end
			total+=speaker:GetAudibilityFor(listener)
		end
	end
	-- Cap the sum of overlapping copies, without boosting distant sound.
	local level=1/math.max(1,total)
	-- Slow response avoids pumping on rail joints. Never lift a muted PA.
	local noise=math.clamp((audio.ambientLevel()-.006)/.075,0,1)
	s.noise=(s.noise or 0)+(noise-(s.noise or 0))*.065
	local gain=math.min(200,spot.volume*.01*(1+.35*s.noise))
	for _,stage in s.stages do
		stage.Volume=math.min(gain,3)
		gain=math.max(1,gain/3)
	end
	if math.abs(s.trim.Volume-level)>.002 then s.trim.Volume=level end
	s.room.WetLevel=if spot.open then -31 else -21
	s.eq.HighGain=-7-spot.wall*10
	s.eq.MidGain=1-spot.wall*5
end
local function tickAudio()
	if not next(active) and not next(sessions) then return end
	local camera=workspace.CurrentCamera
	if not camera then return end
	if not listener or listener.Parent~=camera then
		if listener then listener:Destroy() end
		listener=audio.paListener()
	end
	local eye=camera.CFrame.Position
	local now=workspace:GetServerTimeNow()
	local nearest={}
	for car,token in active do
		local body=nearby[car] or car:FindFirstChild("RailBody")
		local half=body and body:GetAttribute("CoachHalfLength")
		if not half then continue end
		nearby[car]=body
		local v=body.CFrame:PointToObjectSpace(eye)
		local span=math.max(0,half-7)
		local offset=Vector3.new(math.clamp(v.X,-span,span),13,0)
		local distance=(v-offset).Magnitude
		if distance>125 or (nearest[token] and nearest[token].distance<=distance) then continue end
		local open=body:GetAttribute("OpenAir")
		local outside=math.max(math.abs(v.Z)-6.7,math.abs(v.X)-half+3,v.Y-16,3-v.Y)
		nearest[token]={open=open,distance=distance,volume=car:GetAttribute("PAVolume") or 100,
			wall=if open then 0 else math.clamp(outside/5,0,1)}
	end
	for token,s in sessions do
		if not nearest[token] then
			s.player:Stop()
			s.folder:Destroy()
			sessions[token]=nil
		end
	end
	for token,spot in nearest do
		local i,start=PA.decode(token)
		if not i then continue end
		local s=sessions[token]
		if not s then
			s=newVoice(i,start)
			sessions[token]=s
			prepare(i+1)
		end
		mix(s,token,spot)
		local elapsed=now-s.start
		local p=s.player
		if not p.IsReady or elapsed<0 or elapsed>=p.TimeLength then continue end
		if not s.started then
			p.TimePosition=elapsed
			p:Play()
			s.started=true
		elseif p.IsPlaying and math.abs(p.TimePosition-elapsed)>.22 then
			p.TimePosition=elapsed
		end
	end
end
local step=0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	step+=dt
	if step>=.05 then step=0 tickAudio() end
end)

local inRange=false
while task.wait(1) do
	local camera=workspace.CurrentCamera
	local close=false
	if camera then
		for _,body in nearby do
			if (body.Position-camera.CFrame.Position).Magnitude<115 then close=true break end
		end
	end
	if close~=inRange then
		inRange=close
		if not close then prepare(#PA.lines+1)
		elseif not next(sessions) then prepare(1) end
	end
end
