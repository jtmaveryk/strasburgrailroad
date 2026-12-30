-- Wheel/rail contact is local to each listener. No replicated sounds or physics changes.
local tags=game:GetService("CollectionService")
local Audio=require(script.Parent:WaitForChild("EngineerAudio"))
local trucks,points={},{}
local generation=0
local jointIds={108038688892923,130691232996943,86933073785588}
-- Warm these short samples when stock streams in. The individual spatial
-- voices still need to be ready before starting their transient.
local warmed=false
local function warm()
	if warmed then return end
	warmed=true
	for _,id in {5240156284,156286438,jointIds[1],jointIds[2],jointIds[3],101261278467958} do
		local v=Instance.new("AudioPlayer")
		v.Name="ContactSample"
		v.Asset="rbxassetid://"..id
		v.Volume=0
		v.Parent=script
	end
end
local function trigger(voice)
	if voice.IsReady then
		voice.TimePosition=0
		voice:Play()
		return
	end
	-- Coalesce pending onsets. Never replay a queue of late joint hits.
	if voice:GetAttribute("Pending") then return end
	voice:SetAttribute("Pending",true)
	task.spawn(function()
		local untilTime=os.clock()+.32
		repeat task.wait() until voice.IsReady or not voice.Parent or os.clock()>=untilTime
		if not voice.Parent then return end
		voice:SetAttribute("Pending",nil)
		if voice.IsReady then voice.TimePosition=0 voice:Play() end
	end)
end
local length=53 -- nominal 39 ft between rail joints at the fleet's scale
local function observe(tag,add,remove)
	tags:GetInstanceAddedSignal(tag):Connect(add)
	tags:GetInstanceRemovedSignal(tag):Connect(remove)
	for _,obj in tags:GetTagged(tag) do add(obj) end
end
observe("RailTurnout",function(model)
	if not model:IsDescendantOf(workspace) then return end
	local cf,size=model:GetAttribute("PointFrame"),model:GetAttribute("PointBounds")
	if cf and size then points[model]={frame=cf,size=size,radius=size.Magnitude+48} generation+=1 end
end,function(model) points[model]=nil generation+=1 end)
local function turnout(pos,near)
	for _,zone in near or points do
		local d=zone.frame:PointToObjectSpace(pos)
		if math.abs(d.Y)<zone.size.Y+5 and math.abs(d.X)<zone.size.X and math.abs(d.Z)<zone.size.Z then
			return zone
		end
	end
end
local function sound(parent,name,id,range,loop)
	if parent:GetAttribute("V2") then
		return Audio.player(parent,name,id,loop,if loop then "Contact" else "Joint")
	end
	local s=Instance.new("Sound")
	s.Name=name
	s.SoundId="rbxassetid://"..id
	s.RollOffMode=Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance=14
	s.RollOffMaxDistance=range
	s.Looped=loop
	s.Volume=0
	s.Parent=parent
	return s
end
local function sleep(t)
	if t.node then t.node:Destroy() end
	t.node,t.ring,t.impacts,t.prev,t.heading,t.zone=nil,nil,nil,nil,nil,nil
	t.motion={pitch=1}
	t.bend,t.travel,t.gain,t.sample=0,0,0,0
end
observe("RailContactAudio",function(part)
	if not part:IsDescendantOf(workspace) then return end
	warm()
	local t={phase=part:GetAttribute("JointPhase") or 0,base=part:GetAttribute("Wheelbase") or 8,
		offset=part:GetAttribute("AxleOffset") or Vector3.zero,pitch=.92+math.random()*.15,index=0}
	sleep(t)
	trucks[part]=t
end,function(part)
	if trucks[part] then sleep(trucks[part]) trucks[part]=nil end
end)
local function mount(part,t)
	local node=Instance.new("Attachment")
	node.Name="RailContact"
	node.Position=t.offset
	local seat=part.Parent:FindFirstChild("Drive")
	t.v2=seat and seat:GetAttribute("EngineerV2")
	if t.v2 then node:SetAttribute("V2",true) end
	node.Parent=part
	t.node=node
	t.impacts={}
	for i,id in jointIds do t.impacts[i]=sound(node,"RailJoint"..i,id,205,false) end
	t.ring=sound(node,"FlangeSqueal",101261278467958,275,true)
end
local function hit(t,speed,hard)
	t.index=t.index%#jointIds+1
	local s=t.impacts[t.index]
	s.PlaybackSpeed=t.pitch*t.motion.pitch*(.91+math.min(speed/420,.18))
	s.Volume=math.clamp(speed/30,.15,1)*(if hard then .65 else .43)*(if t.v2 then .66 else 1)
	s.TimePosition=0
	s:Play()
end
local function roll(part,t,dt,speed)
	if not t.node then mount(part,t) end
	t.idle=0
	local pos=t.node.WorldPosition
	if t.v2 then
		local camera=workspace.CurrentCamera
		local distance=(pos-camera.CFrame.Position).Magnitude
		Audio.shift(t.motion,distance,dt)
		Audio.tone(t.node.ToneContact,distance,if distance<45 then .26 else 0)
	end
	local delta=if t.prev then pos-t.prev else Vector3.zero
	t.prev=pos
	local travel=Vector3.new(delta.X,0,delta.Z).Magnitude
	if travel>math.max(10,speed*dt*3) then sleep(t) return end
	local before=t.phase
	t.phase=(before+travel)%length
	-- Trigger both axles by distance, independent of frame rate or direction of travel.
	local joint=t.phase<before or (before<t.base and t.phase>=t.base)
	t.travel+=travel
	if not t.heading or t.travel>=6 then
		local frame=part.CFrame
		local axis=if math.abs(frame.LookVector.Y)<.8 then frame.LookVector else frame.RightVector
		local heading=Vector3.new(axis.X,0,axis.Z).Unit
		if t.heading then
			local curve=math.abs(t.heading:Cross(heading).Y)/t.travel
			t.bend+=.52*(math.clamp((curve-.00085)*340,0,1)-t.bend)
		end
		t.heading,t.travel=heading,0
	end
	t.sample-=dt
	local strike=false
	if t.sample<=0 then
		t.sample=.09
		local zone=turnout(pos,t.near)
		strike=zone~=nil and t.zone~=zone
		t.zone=zone
	end
	if joint or strike then hit(t,speed,strike or t.zone~=nil) end
	local load=math.max(t.bend,if t.zone then .38 else 0)
	local gain=math.clamp((speed-1.5)/17,0,1)*load*.38
	t.gain+=(gain-t.gain)*math.min(1,dt*(if gain>t.gain then 7 else 3.8))
	local ring=t.ring
	if t.gain>.013 then
		ring.Volume=t.gain*(if t.v2 then .75 else 1)
		ring.PlaybackSpeed=t.pitch*t.motion.pitch*(.91+.13*load+math.min(.14,speed*.002))
		if not ring.IsPlaying then
			ring.TimePosition=math.random()*ring.TimeLength*.7
			ring:Play()
		end
	elseif ring.IsPlaying then ring:Stop() end
end
local function update(part,t,dt,eye)
	local d=part.Position-eye
	if d:Dot(d)>295*295 then
		if t.node then sleep(t) end
		return false
	end
	local v=part.AssemblyLinearVelocity
	local speed=math.abs(part:GetAttribute("RailSpeed") or math.sqrt(v.X*v.X+v.Z*v.Z))
	if speed<.85 then
		if t.node then
			t.idle+=dt
			t.prev,t.heading,t.bend,t.gain=nil,nil,0,0
			if t.ring.IsPlaying then t.ring:Stop() end
			if t.idle>2 then sleep(t) end
		end
		return false
	end
	roll(part,t,dt,speed)
	return true
end
-- A single replicated event per pair. Keep tails attached to the moving stock.
game.ReplicatedStorage:WaitForChild("CouplerAudio").OnClientEvent:Connect(function(a,b,speed,release)
	local port=a or b
	local camera=workspace.CurrentCamera
	if not port or not camera or not port:IsDescendantOf(workspace) then return end
	local own=port:FindFirstChild("Attachment")
	if not own then return end
	local distance=(own.WorldPosition-camera.CFrame.Position).Magnitude
	if distance>275 then return end
	local node=Instance.new("Attachment")
	node.Name=if release then "CouplerRelease" else "CouplingImpact"
	node.Position=own.Position
	node.Parent=port
	game:GetService("Debris"):AddItem(node,4.5)
	local function layer(name,id,delay,gain,pitch)
		local voice=Audio.player(node,name,id,false,"Contact")
		voice.PlaybackSpeed=pitch*(.966+.068*math.random())
		voice.Volume=gain
		task.delay(delay,function()
			if voice.Parent then trigger(voice) end
		end)
	end
	if release then
		layer("LiftPin",156286438,0,.28,.78)
		layer("OpenJaw",jointIds[2],.085,.26,1.36)
		layer("Slack",jointIds[3],.27,.13,.78)
	else
		local force=math.sqrt(math.clamp(speed/13,0,1))
		layer("Knuckle",5240156284,0,.32+.45*force,1.03-.12*force)
		layer("DraftGear",jointIds[3],.016,.11+.39*force,.65-.1*force)
		layer("LockDrop",156286438,.18-.07*force,.2+.095*force,.84)
		layer("Settle",jointIds[1],.29-.06*force,.07+.18*force,1.21)
	end
	Audio.tone(node.ToneContact,distance,0)
end)

-- Each truck has a left and right rail, with the axles measured from the bolster.
local bogies={}
local function unmount(t)
	if t.rails then
		for _,rail in t.rails do rail.point:Destroy() end
	end
	t.rails,t.heading,t.bend,t.run,t.idle=nil,nil,0,0,0
	t.motion={pitch=1}
end
observe("WheelTruck",function(mark)
	if not mark:IsDescendantOf(workspace) then return end
	warm()
	local v=mark:GetAttribute("Stations")
	local t={phase=mark:GetAttribute("JointPhase"),stations={v.X,v.Y},pitch=.94+.12*math.random()}
	if mark:GetAttribute("Axles")==3 then table.insert(t.stations,v.Z) end
	unmount(t)
	bogies[mark]=t
end,function(mark)
	if bogies[mark] then unmount(bogies[mark]) bogies[mark]=nil end
end)

local function mountRails(mark,t)
	t.rails={}
	for _,side in {-1,1} do
		local point=Instance.new("Attachment")
		point.Name=if side<0 then "LeftRail" else "RightRail"
		point.CFrame=mark.CFrame*CFrame.new(0,.1,3.2*side)
		point.Parent=mark.Parent
		local pick=math.random(#jointIds)
		local rail={point=point,side=side,voices={},index=0,zone={},band={},pitch=.96+.08*math.random()}
		for i=1,2 do
			rail.voices[i]=Audio.player(point,"RailJoint"..i,jointIds[pick],false,"Joint")
			pick=pick%#jointIds+1
		end
		rail.ring=Audio.player(point,"FlangeSqueal",101261278467958,true,"Contact")
		table.insert(t.rails,rail)
	end
end

local function strikeRail(rail,speed,hard,pitch)
	rail.index=rail.index%2+1
	local s=rail.voices[rail.index]
	s.PlaybackSpeed=pitch*rail.pitch*(.85+math.random()*.14+math.min(.14,speed*.002))
	s.Volume=math.clamp(speed/32,.17,1)*(if hard then .34 else .21)*(.72+.42*math.random())
	trigger(s)
end

local function wheels(mark,t,dt,eye)
	local cf=mark.WorldCFrame
	local distance=(cf.Position-eye).Magnitude
	local prev=t.prev
	t.prev=cf
	if distance>290 or not prev then
		if t.rails then unmount(t) end
		return false
	end
	local delta=cf.Position-prev.Position
	local travel=delta:Dot((cf.RightVector+prev.RightVector)*.5)
	if delta.Magnitude>math.max(18,dt*145) then unmount(t) return false end
	local speed=math.abs(travel)/math.max(dt,.001)
	if speed<.45 then
		if not t.rails then return false end
		t.idle+=dt
		for _,r in t.rails do Audio.loop(r.ring,0,1,dt,.07,.11) end
		if t.idle>1.8 then unmount(t) end
		return t.rails~=nil and t.idle<.35
	end
	if not t.rails then mountRails(mark,t) end
	t.idle=0
	local before=t.phase
	t.phase+=travel
	t.run+=math.abs(travel)
	if t.run>=5 or not t.heading then
		local axis=cf.RightVector
		if t.heading then
			local bend=t.heading:Cross(axis).Y/t.run*math.sign(travel)
			t.bend+=.49*(math.clamp(bend*300,-1,1)-t.bend)
		end
		t.run,t.heading=0,axis
	end
	-- Recheck the route only after moving a truck length or streaming a switch.
	if t.generation~=generation or (cf.Position-t.origin).Magnitude>30 then
		t.origin,t.generation=cf.Position,generation
		t.near={}
		for _,zone in points do
			if (zone.frame.Position-t.origin).Magnitude<zone.radius then table.insert(t.near,zone) end
		end
	end
	local pitch=t.pitch*Audio.shift(t.motion,distance,dt)
	for _,rail in t.rails do
		Audio.tone(rail.point.ToneContact,distance,if distance<45 then .2 else 0)
		local onSwitch=false
		for i,axle in t.stations do
			-- Stagger each joint slightly between rails. A given joint stays
			-- in the same place when the driver backs across it.
			local index=math.floor((before+axle+length*.5)/length)
			local stagger=rail.side*(.65+.45*math.sin(index*7.13))
			local x=before+axle+stagger
			local joint=math.floor(x/length)~=math.floor((x+travel)/length)
			local pos=cf*Vector3.new(axle+stagger,.1,rail.side*3.2)
			local zone=turnout(pos)
			local band
			if zone then
				onSwitch=true
				local q=zone.frame:PointToObjectSpace(pos)
				local size=zone.size
				local u=if size.X>size.Z then q.X/size.X else q.Z/size.Z
				band=if u<-.47 then 1 elseif u<.48 then 2 else 3
			end
			local crossing=zone~=rail.zone[i] or band~=rail.band[i]
			rail.zone[i],rail.band[i]=zone,band
			if joint or crossing then strikeRail(rail,speed,crossing or zone~=nil,pitch) end
		end
		local outer=if t.bend*rail.side>0 then 1 else .47
		local load=math.max(math.max(0,math.abs(t.bend)-.2)*outer,if onSwitch then .34 else 0)
		local gain=math.clamp((speed-1.5)/17,0,1)*load*.24
		Audio.loop(rail.ring,gain,pitch*rail.pitch*(.91+.12*load+math.min(.13,speed*.002)),dt,.085,.2)
	end
	return true
end

while true do
	local moving=false
	local camera=workspace.CurrentCamera
	local now=os.clock()
	if camera then
		local eye=camera.CFrame.Position
		for mark,t in bogies do
			local dt=math.min(now-(t.last or now),.3)
			t.last=now
			if wheels(mark,t,dt,eye) then moving=true end
		end
		for part,t in trucks do
			local dt=math.min(now-(t.last or now),.2)
			t.last=now
			if update(part,t,dt,eye) then moving=true end
		end
	end
	task.wait(if moving then .033 else .18)
end
