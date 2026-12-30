-- Engineer V2, client-side. A private listener keeps the place's legacy
-- DopplerScale and reverb out of the mix without changing other trains.
local service=game:GetService("SoundService")
local Audio={}
local group="Strasburg.EngineerV2"
local railGroup="Strasburg.RailDrive"
local bus,exterior,comp
local function wire(source,target)
	local w=Instance.new("Wire")
	w.SourceInstance,w.TargetInstance=source,target
	w.Parent=source
end

local function master()
	if bus then return end
	bus=Instance.new("Folder")
	bus.Name="EngineerV2Audio"
	bus.Parent=service
	local field=Instance.new("AudioReverb")
	field.Name="OpenAir"
	field.DryLevel,field.WetLevel=0,-19
	field.DecayTime,field.DecayRatio,field.HighCutFrequency=1.22,.51,5200
	field.Density,field.Diffusion=.55,.7
	field.EarlyDelayTime,field.LateDelayTime=.032,.075
	field.Parent=bus
	comp=Instance.new("AudioCompressor")
	comp.Name="Fleet"
	comp.Threshold,comp.Ratio,comp.Attack,comp.Release=-10,3.5,.009,.22
	comp.Parent=bus
	local limit=Instance.new("AudioLimiter")
	limit.MaxLevel=-1.5
	limit.Parent=bus
	local output=Instance.new("AudioDeviceOutput")
	output.Parent=bus
	-- Rail Drive and the countryside share one listener-side wall filter.
	-- Legacy trucks and couplers stay on their original signal path.
	exterior=Instance.new("AudioEqualizer")
	exterior.Name="CoachWalls"
	exterior.MidRange=NumberRange.new(270,2300)
	exterior.Parent=bus
	wire(exterior,field)
	local function listen(name,channel,target)
		local listener=Instance.new("AudioListener")
		listener.Name=name
		listener.AudioInteractionGroup=channel
		listener.Parent=workspace.CurrentCamera
		wire(listener,target)
		return listener
	end
	local legacy,rail
	local function camera()
		if legacy then legacy:Destroy() rail:Destroy() end
		legacy=listen("EngineerListener",group,field)
		rail=listen("RailDriveListener",railGroup,exterior)
	end
	camera()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(camera)
	wire(field,comp)
	-- Meter train and outdoor noise before the PA joins the master mix.
	local meter=Instance.new("AudioAnalyzer")
	meter.Name="AmbientLevel"
	meter.SpectrumEnabled=false
	meter.Parent=bus
	wire(field,meter)
	wire(comp,limit)
	wire(limit,output)
end

function Audio.ambientLevel()
	return if bus then bus.AmbientLevel.RmsLevel else 0
end

-- Interior announcements share the master limiter but skip outdoor reflections.
function Audio.paListener()
	master()
	local listener=Instance.new("AudioListener")
	listener.Name="CoachPAListener"
	listener.AudioInteractionGroup="Strasburg.CoachPA"
	listener.Parent=workspace.CurrentCamera
	wire(listener,comp)
	return listener
end

function Audio.railShelter(amount)
	if not exterior and amount==0 then return end
	master()
	exterior.LowGain=-2.5*amount
	exterior.MidGain=-8*amount
	exterior.HighGain=-18*amount
end

-- The floor and close wind bypass outdoor reflections. All paths share
-- the fleet compressor and limiter, independent of consist length.
function Audio.listenerLoop(name,id,low,mid,high,outdoors)
	master()
	local tone=Instance.new("AudioEqualizer")
	tone.Name=name.."Tone"
	tone.MidRange=NumberRange.new(230,2000)
	tone.LowGain,tone.MidGain,tone.HighGain=low,mid,high
	tone.Parent=bus
	wire(tone,if outdoors then exterior else comp)
	local player=Instance.new("AudioPlayer")
	player.Name=name
	player.Asset="rbxassetid://"..id
	player.Volume=0
	player.Looping=true
	player.Parent=bus
	wire(player,tone)
	return player,tone
end

-- Distances in studs. Pressure signals project farther than mechanical noise.
-- The final tapered section reaches silence while the model is still streamed.
local curves={
	Whistle={[0]=1,[26]=1,[60]=.86,[120]=.62,[250]=.4,[500]=.23,[1000]=.119,[1500]=.054,[1820]=.014,[2000]=0},
	Stack={[0]=1,[19]=1,[45]=.81,[95]=.54,[200]=.31,[400]=.16,[750]=.075,[1070]=.032,[1300]=.008,[1450]=0},
	Bell={[0]=1,[15]=1,[36]=.8,[85]=.49,[170]=.265,[350]=.123,[625]=.051,[820]=.015,[950]=0},
	Valve={[0]=1,[15]=1,[40]=.72,[95]=.39,[200]=.18,[380]=.075,[550]=.024,[680]=0},
	Wheels={[0]=1,[11]=1,[30]=.68,[70]=.36,[155]=.17,[310]=.065,[450]=.02,[550]=0},
	Steam={[0]=1,[10]=1,[26]=.66,[60]=.35,[125]=.165,[240]=.068,[355]=.018,[420]=0},
	Fire={[0]=1,[9]=1,[22]=.61,[48]=.26,[90]=.104,[150]=.023,[195]=0},
	Contact={[0]=1,[11]=1,[24]=.72,[50]=.4,[100]=.17,[175]=.063,[235]=.016,[275]=0},
}
local function channelFor(point)
	local p=point.Parent
	while p and p~=workspace do
		if p:GetAttribute("RailDrive")==true then return railGroup end
		p=p.Parent
	end
	return group
end
local function route(point,kind)
	local eq=point:FindFirstChild("Tone"..kind)
	if eq then return eq end
	master()
	local emitter=Instance.new("AudioEmitter")
	emitter.Name=kind
	emitter.AudioInteractionGroup=channelFor(point)
	emitter.DistanceAttenuationMode=Enum.DistanceAttenuationMode.Custom
	emitter:SetDistanceAttenuation(curves[kind])
	emitter.Parent=point
	eq=Instance.new("AudioEqualizer")
	eq.Name="Tone"..kind
	eq.MidRange=NumberRange.new(340,3200)
	eq.Parent=point
	wire(eq,emitter)
	return eq
end

-- Both joint voices on a rail share this filter, upstream of distance
-- EQ. The flange squeal still goes straight to the same spatial emitter.
local joints={}
local clackLoss=0
local function tuneJoint(eq)
	eq.LowGain=-2*clackLoss
	eq.MidGain=-8*clackLoss
	eq.HighGain=-14*clackLoss
end
function Audio.coachClacks(amount)
	clackLoss=amount
	for eq in joints do tuneJoint(eq) end
end
local function jointRoute(point)
	local eq=point:FindFirstChild("JointMuffle")
	if eq then return eq end
	eq=Instance.new("AudioEqualizer")
	eq.Name="JointMuffle"
	eq.MidRange=NumberRange.new(190,1550)
	tuneJoint(eq)
	eq.Parent=point
	wire(eq,route(point,"Contact"))
	joints[eq]=true
	eq.Destroying:Once(function() joints[eq]=nil end)
	return eq
end

function Audio.player(point,name,id,loop,kind)
	local eq=if kind=="Joint" then jointRoute(point) else route(point,kind)
	local player=Instance.new("AudioPlayer")
	player.Name=name
	player.Volume=0
	player.Looping=loop
	player.Asset=if tonumber(id) then "rbxassetid://"..id else id
	player.Parent=point
	wire(player,eq)
	return player
end

-- The outbound line runs toward -X, with the valley on the running right.
-- Keep the reflection on that side even when the engine runs tender-first.
local valley=Vector3.new(-240,45,-1010)
function Audio.whistleEcho(point,source,legacy)
	master()
	local hill=Instance.new("Attachment")
	hill.Name="ValleyReply"
	hill.Parent=point
	local echo=Instance.new("AudioEcho")
	echo.DelayTime=1.35
	echo.DryLevel,echo.WetLevel,echo.Feedback=-80,-14,.16
	echo.Parent=hill
	local tone=Instance.new("AudioEqualizer")
	tone.MidRange=NumberRange.new(240,1550)
	tone.LowGain,tone.MidGain,tone.HighGain=-4,-1,-13
	tone.Parent=hill
	local gain=Instance.new("AudioFader")
	gain.Parent=hill
	local speaker=Instance.new("AudioEmitter")
	speaker.AudioInteractionGroup=channelFor(point)
	speaker.DistanceAttenuationMode=Enum.DistanceAttenuationMode.Custom
	speaker:SetDistanceAttenuation({[0]=1,[1050]=1,[1600]=.78,[2300]=.53,[3100]=.35,[3200]=0})
	speaker.Parent=hill
	wire(source,echo)
	wire(echo,tone)
	wire(tone,gain)
	wire(gain,speaker)
	-- Bound the return by distance to the engine too. Walking toward the
	-- virtual hillside must never turn it into a second full-volume whistle.
	local wet=10^(echo.WetLevel/20)
	return function(eye)
		local origin=point.WorldPosition
		hill.WorldPosition=origin+valley
		local d=(origin-eye).Magnitude
		local level=1/(1+d/390)
		if legacy then
			-- Legacy whistles use inverse falloff with widely different radii
			-- and levels. Keep the reply below half the direct signal.
			local full=legacy:GetAttribute("WhistleFullVolume") or 1
			local direct=full*math.min(1,legacy.RollOffMinDistance/math.max(d,1))
			level=math.min(level,.5*direct/wet)
		end
		gain.Volume=level*math.clamp((2000-d)/550,0,1)
	end
end

function Audio.tone(eq,distance,cab)
	local depth=math.clamp((distance-15)/1050,0,1)
	local loss=math.sqrt(depth)
	-- Sub-tenth dB camera jitter shouldn't dirty the entire audio graph.
	local high,mid,low=-15*loss-6*cab,-3.4*depth-2.3*cab,-.8*depth-.65*cab
	if math.abs(eq.HighGain-high)>.08 then eq.HighGain=high end
	if math.abs(eq.MidGain-mid)>.08 then eq.MidGain=mid end
	if math.abs(eq.LowGain-low)>.08 then eq.LowGain=low end
end

-- Estimate radial velocity from successive camera ranges. A camera cut
-- should never bend the pitch. One stud is about .222 m at track scale.
function Audio.shift(state,distance,dt)
	local delta=(state.range or distance)-distance
	state.range=distance
	local radial=delta/math.max(dt,.001)
	if math.abs(radial)>235 or dt>.25 then state.pitch=1
	else
		local target=1540/(1540-radial)
		state.pitch=(state.pitch or 1)+(target-(state.pitch or 1))*(1-math.exp(-dt*9))
	end
	return state.pitch
end

function Audio.loop(snd,gain,pitch,dt,attack,release)
	local volume=snd.Volume
	if gain<=.002 and volume<.002 then
		if snd.IsPlaying then snd:Stop() end
		if volume~=0 then snd.Volume=0 end
		return
	end
	local tau=if gain>volume then attack or .09 else release or .19
	local target=volume+(gain-volume)*(1-math.exp(-dt/tau))
	if math.abs(target-gain)<.0003 then target=gain end
	if math.abs(volume-target)>.00001 then snd.Volume=target end
	if math.abs(snd.PlaybackSpeed-pitch)>.0005 then snd.PlaybackSpeed=pitch end
	if gain>.002 then
		if not snd.IsPlaying and snd.IsReady then
			snd.TimePosition=snd.PlaybackRegion.Min
			snd:Play()
		end
	elseif snd.Volume<.002 and snd.IsPlaying then snd:Stop() end
end
return Audio
