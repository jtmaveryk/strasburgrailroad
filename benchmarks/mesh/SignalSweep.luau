-- Private Studio Play. Run CabStart, then arm this on the server and client.
-- Use H down, B, H up, B with 400 ms between, then read on both sides.
-- Read disconnects the observer and restores local audio. Remove through CabRead.
local step = "arm"
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and game.PlaceId == 5690559708)
local client = run:IsClient()
local people = game.Players:GetPlayers()
assert(#people == 1)
local player = people[1]
local bin = if client then player.PlayerScripts else game.ServerStorage
local key = "StrasburgSignalObservation"
if step == "read" then
	local current = bin:FindFirstChild(key)
	if not current then return "No active sample" end
	return current:Invoke()
end
assert(step == "arm" and not bin:FindFirstChild(key))
local character = player.Character
local human = character.Humanoid
local seat, train
local function ready()
	local panel = player.PlayerGui:FindFirstChild("Car")
	seat = human.SeatPart
	if not (panel and panel.Enabled and seat and seat:GetAttribute("StockCab")
		and panel:FindFirstChild("Frame") and panel.Frame:FindFirstChild("Seat")
		and panel.Frame.Seat.Value == seat and seat:GetAttribute("StockKeyH")) then return false end
	train = seat
	while train and train.Parent ~= workspace do train = train.Parent end
	return train and train:GetAttribute("CabTrial") and train:GetAttribute("TrialSource") == "RailroadStock"
		and train:GetAttribute("SpawnedBy") == player.UserId
end
local timeout = os.clock()+6
repeat task.wait(.05) until ready() or os.clock()>=timeout
assert(ready(), "Driver seat or trial not ready")
local input = game:GetService("UserInputService")
if client then
	assert(not input:GetFocusedTextBox() and not game:GetService("GuiService").MenuIsOpen)
end
local proxy = assert(seat.Parent:FindFirstChild("GOING",true))
local h, b = seat:GetAttribute("StockKeyH"), seat:GetAttribute("StockKeyB")
local audio, fx, switch = {}, {}, nil
local report = {id=train:GetAttribute("StockId"),client=client,H=h,B=b,frames=0,tracks={},
	events={},transitions={},maxPower=0,driver=true,maxThrottle=0}
task.wait(.15)
for _, v in train:GetDescendants() do
	if v:IsA("Sound") and v.SoundId~="" then
		local tag
		if v.Parent==seat and v.Name:match("^Horn%d$") then tag="horn"
		elseif v.Parent==seat and v.Name:match("^Bell%d$") then tag="bell"
		elseif v.Name=="BellLoop" then tag="loop"
		elseif v.Name=="Sound" and v.Parent.Name=="Whistle" and v.Parent.Parent==seat.Parent then tag="steam" end
		if tag then
			table.insert(audio,v)
			table.insert(report.tracks,{tag=tag,name=v.Name,asset=v.SoundId,loaded=v.IsLoaded,
				played=false,maxTime=0,maxVolume=0})
		end
	elseif v:IsA("ParticleEmitter") and v.Parent.Name=="Whistle Emitter" then
		table.insert(fx,v)
	elseif v:GetAttribute("BellSwitch") then
		switch=v.Parent
	end
end
local handle=Instance.new("BindableFunction")
handle.Name=key
local originals,group={},nil
if client then
	-- Only the signal sounds of this local, disposable train are mixed down.
	-- The server, production templates and Studio's volume settings stay unchanged.
	group=Instance.new("SoundGroup")
	group.Name="SignalCheckLocal"
	group.Volume=0
	group.Parent=game:GetService("SoundService")
	for i, sound in audio do
		originals[i]=sound.SoundGroup
		sound.SoundGroup=group
	end
end
local started=os.clock()
local function at()
	return math.round((os.clock()-started)*1000)
end
local connections={}
local closed=false
local function close()
	if closed then return end
	closed=true
	for _, c in connections do c:Disconnect() end
	if group then
		for i, sound in audio do
			if sound.Parent and sound.SoundGroup==group then sound.SoundGroup=originals[i] end
		end
		group:Destroy()
	end
	task.defer(function() handle:Destroy() end)
end
task.delay(75,close)
local last
local function observe()
	report.frames+=1
	report.driver=report.driver and human.SeatPart==seat and seat.Occupant==human
	report.maxPower=math.max(report.maxPower,math.abs(proxy.MaxSpeed))
	report.maxThrottle=math.max(report.maxThrottle,math.abs(proxy.Throttle))
	local v={steam=0,horn=0,bell=0,loop=0,fx=0,swing=0}
	for i, sound in audio do
		local rec=report.tracks[i]
		if sound.IsLoaded then rec.loaded=true end
		if sound.IsPlaying then
			v[rec.tag]+=1
			rec.played=true
			rec.maxTime=math.max(rec.maxTime,sound.TimePosition)
			rec.maxVolume=math.max(rec.maxVolume,sound.Volume)
		end
	end
	for _, emitter in fx do if emitter.Enabled then v.fx+=1 end end
	if switch then
		if switch.Off.Value then v.swing+=1 end
		if switch.Parent.Top.Swing.Enabled then v.swing+=2 end
		if switch.Parent.Clanger.Swing.Enabled then v.swing+=4 end
	end
	local tuple=table.concat({v.steam,v.horn,v.bell,v.loop,v.fx,v.swing},",")
	if last~=tuple then
		last=tuple
		v.at=at()
		table.insert(report.transitions,v)
	end
end
local function log(name)
	table.insert(report.events,{key=name,at=at()})
end
if client then
	connections[1]=input.InputBegan:Connect(function(obj,used)
		if obj.KeyCode==Enum.KeyCode.H or obj.KeyCode==Enum.KeyCode.B then
			log((if used then "used" else "")..obj.KeyCode.Name)
		end
	end)
	connections[2]=input.InputEnded:Connect(function(obj)
		if obj.KeyCode==Enum.KeyCode.H then log("release") end
	end)
else
	connections[1]=seat.Controller.OnServerEvent:Connect(function(who,packet)
		if who~=player then return end
		if packet.Signal=="H" then log(if packet.Down then "H" else "release")
		elseif packet.Signal=="B" then log("B")
		else log("power") end
	end)
end
observe()
table.insert(connections,run.Heartbeat:Connect(observe))
handle.OnInvoke=function()
	observe()
	report.ended=at()
	close()
	return game.HttpService:JSONEncode(report)
end
handle.Parent=bin
return game.HttpService:JSONEncode({id=report.id,H=h,B=b,client=client,tracks=#audio,fx=#fx})
