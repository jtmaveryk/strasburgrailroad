-- One soundscape per listener. RailContact already supplies positional
-- joints, switch impacts and flange squeal at the individual trucks.
local tags=game:GetService("CollectionService")
local lighting=game:GetService("Lighting")
local players=game:GetService("Players")
local player=players.LocalPlayer
local Audio=require(script.Parent:WaitForChild("EngineerAudio"))

local cars,engines={},{}
local function watch(tag,units)
	local function add(unit)
		if unit:IsDescendantOf(workspace) then units[unit]=true end
	end
	tags:GetInstanceAddedSignal(tag):Connect(add)
	tags:GetInstanceRemovedSignal(tag):Connect(function(unit) units[unit]=nil end)
	for _,unit in tags:GetTagged(tag) do add(unit) end
end
watch("RailCoach",cars)
watch("RailGuided90",engines)

-- Probe the building independently of the car surrounding the camera.
-- Include non-collidable glazing and roofs, skip invisible trigger volumes.
local ray=RaycastParams.new()
ray.IgnoreWater=true
local sky={Vector3.yAxis*64}
local sides={}
for i=0,31 do
	local angle=i*math.pi/16
	local dir=Vector3.new(math.cos(angle),0,math.sin(angle))
	table.insert(sides,dir*108)
	if i%4==0 then table.insert(sky,dir*32+Vector3.yAxis*56) end
end
local function blocked(eye,direction)
	for _=1,6 do
		local hit=workspace:Raycast(eye,direction,ray)
		if not hit then return false end
		local part=hit.Instance
		if part==workspace.Terrain or (part.Transparency<.99 and not part:HasTag("RouteFoliage")) then
			return true
		end
		ray:AddToFilter(part)
	end
	return false
end
local function building(eye)
	local skip={}
	for unit in cars do table.insert(skip,unit) end
	for model in engines do table.insert(skip,model) end
	for _,p in players:GetPlayers() do
		if p.Character then table.insert(skip,p.Character) end
	end
	ray.FilterDescendantsInstances=skip
	local covered=0
	for _,direction in sky do
		if blocked(eye,direction) then covered+=1 end
	end
	-- A lone beam or a wall beside an outdoor platform isn't a ceiling.
	if covered<=2 then return 0 end
	local openings=0
	-- From a high deck a door may be below the roof trusses. Only use
	-- sloping paths where they won't immediately run into the floor.
	local elevated=not blocked(eye,-Vector3.yAxis*13)
	for _,direction in sides do
		if not blocked(eye,direction) or (elevated and not blocked(eye,direction-Vector3.yAxis*12)) then
			openings+=1
		end
	end
	-- Even a narrow door carries sound into a shed. An unbroken shell
	-- with no sky or side openings shuts the outdoor recordings off.
	local roof=(covered-2)/(#sky-2)
	return roof*(1-(openings/#sides)^.36)
end

-- Track-relative bounds in studs, measured from RailEngine and RailTender.
-- The tender follows its own chord on curves. Positive X points forward.
local no90={rear=-28,nose=31,cabBack=-27,cabFront=-16,roof=18.6,tank=19}
local no765={rear=-46,nose=34,cabBack=-43,cabFront=-32,roof=20.4,tank=30}
local function fade(edge)
	return math.clamp(edge/1.5,0,1)
end
local function rush(speed)
	return math.clamp((math.abs(speed)-3)/54,0,1)
end

-- Keep the rider's speed when the camera zooms out. For someone standing,
-- use the floor beneath their feet, not a nearby train passing the platform.
local feet=RaycastParams.new()
feet.RespectCanCollide=true
local function riding(char,human)
	if not human or human.Health<=0 or not (next(cars) or next(engines)) then return end
	local part=human.SeatPart
	if not part then
		local root=human.RootPart
		if not root then return end
		local leg=human.RigType==Enum.HumanoidRigType.R6 and char:FindFirstChild("Left Leg")
		local depth=human.HipHeight+root.Size.Y*.5+(if leg then leg.Size.Y else 0)+.8
		feet.FilterDescendantsInstances={char}
		local hit=workspace:Raycast(root.Position,-Vector3.yAxis*depth,feet)
		part=hit and hit.Instance
	end
	while part and part~=workspace do
		if cars[part] or engines[part] then return part end
		part=part.Parent
	end
end

local function listener(eye)
	local char=player.Character
	local human=char and char:FindFirstChildOfClass("Humanoid")
	local seat=human and human.SeatPart
	local ride=riding(char,human)
	local riderSpeed,seatFloor=0,0
	local level,shelter,speed,floor,exposure,wake=0,0,0,0,0,0

	-- Only the strongest passing car contributes air noise. A long train
	-- should extend the pass, never sum a wind loop for every car.
	local function section(v,back,front,top,velocity,amount,walls,rumble,air)
		if amount>level then
			level,shelter,speed,floor,exposure=amount,walls,velocity,rumble,air
		end
		local side=math.max(0,math.abs(v.Z)-7)
		local endGap=math.max(0,back-v.X,v.X-front)
		local height=math.max(0,v.Y-top,2-v.Y)
		local range=side*side+endGap*endGap+height*height*4
		if range<400 then
			wake=math.max(wake,.32*rush(velocity)^1.25*(1-math.sqrt(range)/20)^2)
		end
	end

	for unit in cars do
		local body=unit:FindFirstChild("RailBody")
		local half=body and body:GetAttribute("CoachHalfLength")
		if not half then continue end
		local v=body.CFrame:PointToObjectSpace(eye)
		local edge=half-math.abs(v.X)
		local inside=fade(math.min(edge-1,7-math.abs(v.Z),v.Y-3.5,16-v.Y))
		local velocity=body:GetAttribute("RailSpeed") or 0
		if ride==unit then
			riderSpeed=velocity
			-- A close chase view retains vibration, never the seat's walls.
			if seat then seatFloor=.68*math.clamp((24-(eye-seat.Position).Magnitude)/12,0,1) end
		end
		local saloon=math.clamp((edge-4)/3,0,1)
		local open=body:GetAttribute("OpenAir")
		section(v,-half,half,16,velocity,inside,
			if open then 0 else saloon,1,1.12-.12*saloon)
	end

	local coachLevel=level
	for model in engines do
		local engine=model:FindFirstChild("RailEngine")
		local tank=model:FindFirstChild("RailTender")
		local rig=if model:HasTag("Berkshire765") then no765 else no90
		local bounds=engine and engine:GetAttribute("BodyBounds")
		local cabBounds=engine and engine:GetAttribute("CabBounds")
		if bounds and cabBounds then
			rig={rear=bounds.X,nose=bounds.Y,roof=bounds.Z,cabBack=cabBounds.X,cabFront=cabBounds.Y,tank=cabBounds.Z}
		end
		local drive=engines[model]
		if drive==true or not drive:IsDescendantOf(model) then
			drive=model:FindFirstChild("Drive",true)
			if not drive then continue end
			engines[model]=drive
		end
		local velocity=drive:GetAttribute("RailSpeed") or 0
		if ride==model then riderSpeed=velocity end
		if engine then
			local v=engine.CFrame:PointToObjectSpace(eye)
			local width=8-math.abs(v.Z)
			local inside=fade(math.min(v.X-rig.rear,rig.nose-v.X,width,v.Y-4,rig.roof+8-v.Y))
			local cab=fade(math.min(v.X-rig.cabBack,rig.cabFront-v.X,width-.6,v.Y-8,rig.roof-v.Y))
			local windows=(if drive:GetAttribute("LeftWindowOpen") then 1 else 0)
				+(if drive:GetAttribute("RightWindowOpen") then 1 else 0)
			local walls=cab*(.54-.18*windows)
			-- The running gear already provides the locomotive's floor sound.
			section(v,rig.rear,rig.nose,rig.roof,velocity,inside,walls,0,1.16-.32*cab)
		end
		if tank then
			local v=tank.CFrame:PointToObjectSpace(eye)
			local inside=fade(math.min(rig.tank-math.abs(v.X),8-math.abs(v.Z),v.Y-4,27-v.Y))
			-- Below the bunker lip the forward footplate gets a wind break.
			local bunker=fade(v.X-rig.tank+5)*fade(16-v.Y)
			section(v,-rig.tank,rig.tank,18,velocity,inside,.22*bunker,.64,1.18)
		end
	end
	return level,shelter,speed,floor,exposure,wake,riderSpeed,seatFloor,level==coachLevel
end

-- These outdoor recordings pass through the same walls as the 3D train
-- emitters. Their natural levels differ considerably, especially at dusk.
local air=Audio.listenerLoop("FieldWind",5799870105,-3,0,-1,true)
local birds=Audio.listenerLoop("DistantBirds",9112748005,-5,0,-1,true)
local crickets=Audio.listenerLoop("NightCrickets",9112764891,-6,-1,-4,true)
local nightAir=Audio.listenerLoop("NightWind",9113286969,-3,-1,-5,true)
local owls={
	Audio.listenerLoop("DistantOwl",9117181875,-4,0,-5,true),
	(Audio.listenerLoop("OwlReply",9117181886,-4,0,-5,true)),
}
for _,call in owls do call.Looping=false end
local random=Random.new()
local nextCall,calling
local function wildlife(now,night,field)
	-- A call is a single recording. Never restart a hoot just because the
	-- listener steps through a doorway, and don't queue calls in daylight.
	if calling and calling.IsPlaying then
		calling.Volume=.24*night*field
	elseif night<.4 or field<.05 then
		nextCall=nil
	elseif not nextCall then
		nextCall=now+random:NextNumber(9,20)
	elseif now>=nextCall then
		calling=owls[random:NextInteger(1,#owls)]
		if calling.IsReady then
			calling.TimePosition=0
			calling.PlaybackSpeed=random:NextNumber(.91,1.04)
			calling.Volume=.24*night*field
			calling:Play()
		end
		nextCall=now+random:NextNumber(55,130)
	end
end
local wind,windTone=Audio.listenerLoop("CoachSlipstream",88113568272089,-6,-3,-7)
local wheels,floorTone=Audio.listenerLoop("CoachFloor",8280825027,2,-2,-4)
local enclosure,room,roomTarget,nextProbe=0,0,0,0
local filtered=0
local clackLoss=0
local function mix(dt,now)
	local camera=workspace.CurrentCamera
	if not camera then return false end
	local eye=camera.CFrame.Position
	if now>=nextProbe then
		roomTarget=building(eye)
		nextProbe=now+.25
	end
	-- Recheck even while stationary so opening a door changes the mix.
	room+=(roomTarget-room)*(1-math.exp(-dt*5))
	if math.abs(roomTarget-room)<.002 then room=roomTarget end
	local level,walls,signed,floor,exposure,wake,riderSpeed,seatFloor,inCoach=listener(eye)
	local target=level*walls
	-- Only saloons get the additional joint filter. Cabs and tender decks
	-- retain their existing wall response.
	local saloon=if inCoach then target else 0
	if clackLoss~=saloon then
		clackLoss+=(saloon-clackLoss)*(1-math.exp(-dt*6))
		if math.abs(saloon-clackLoss)<.002 then clackLoss=saloon end
		Audio.coachClacks(clackLoss)
	end
	if enclosure~=target then
		enclosure+=(target-enclosure)*(1-math.exp(-dt*6))
		if math.abs(target-enclosure)<.002 then enclosure=target end
		floorTone.MidGain=-2-4*enclosure
		floorTone.HighGain=-4-11*enclosure
		windTone.MidGain=-3-6*enclosure
		windTone.HighGain=-7-14*enclosure
	end
	-- A train inside the same shed still sounds close to its riders.
	-- Keep the outdoor recordings behind the building even aboard a train.
	local loss=math.max(enclosure,room*(1-level))
	if filtered~=loss then
		filtered=loss
		Audio.railShelter(loss)
	end

	-- MoveSun changes both time and latitude. Follow the actual horizon.
	local sun=lighting:GetSunDirection().Y
	local day=math.clamp((sun+.2)/.4,0,1)
	local night=math.clamp(-sun/.55,0,1)
	local dawn=if lighting.ClockTime<12 then math.clamp(1-math.abs(sun-.18)/.4,0,1) else 0
	local weather=math.clamp(workspace.GlobalWind.Magnitude/24,0,1)
	local gust=math.clamp(1+.42*math.noise(now*.09,2.7),.75,1.25)
	local speed=math.abs(if level>0 then signed else riderSpeed)
	local flow=rush(speed)
	local field=(1-room)*(1-.38*enclosure)*(1-.48*level*flow)
	local swell=math.clamp(.46+.55*math.noise(now*.053,8.2),.18,.76)
	Audio.loop(air,field*(.65+.66*weather)*gust*(1-.72*night),.91+.14*weather,dt,.65,.48)
	Audio.loop(birds,field*(1.38+.48*dawn)*math.sqrt(day),1,dt,1.1,.6)
	Audio.loop(crickets,field*(.30-.18*night)*math.sqrt(1-day),.98,dt,1.1,.6)
	Audio.loop(nightAir,field*night*swell,.79+.12*swell,dt,1.4,.52)
	wildlife(now,night,field)

	-- Anchored frames have no useful velocity. RailSpeed follows the route
	-- through reverse, wheel slip, coupling and stops.
	local pace=math.sqrt(math.min(speed/65,1))
	local rolling=math.clamp((speed-.35)/7,0,1)
	local rumble=math.max(level*floor,seatFloor)*rolling*(.075+.23*pace)*(1+.14*enclosure)
	local passing=wake*(1-level)*(1-room)
	local exterior=(1-level)*rush(riderSpeed)^1.25
	-- Keep a faint draft in the saloon. Outside, soften gusts and limit
	-- the rush on exposed decks so it stays under the running gear.
	local draft=(level*exposure*flow^1.25+exterior)*(1-.89*enclosure)^1.5*(1-.38*room)
	local breeze=math.min(.14,.12*math.max(draft,passing)*(1+.35*(gust-1)))
	Audio.loop(wheels,rumble,.52+.68*pace,dt,.15,.24)
	Audio.loop(wind,breeze,.78+.18*math.max(flow,passing),dt,.52,.34)
	return level>0 or enclosure>0 or room~=roomTarget or wake>0 or wheels.Volume>0 or wind.Volume>0
end

local last=os.clock()
while true do
	local now=os.clock()
	local active=mix(math.min(now-last,.25),now)
	last=now
	task.wait(if active then .05 else .15)
end
