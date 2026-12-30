-- Play Solo client, with an idle Rail Drive steam engine in streaming range.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and #game.Players:GetPlayers()==1)
local seat,point
for _,s in game.CollectionService:GetTagged("EngineerCab") do
	local proxy=s.Parent:FindFirstChild("GOING")
	local p=proxy and proxy:FindFirstChild("WhistleMouth")
	if not p then continue end
	if s:GetAttribute("Diesel") then
		assert(not p:FindFirstChild("ValleyReply"))
	elseif not s:GetAttribute("WhistleActive") and p.SteamWhistle.IsReady then
		seat,point=s,p
	end
end
assert(point,"Spawn a steam engine and let its whistle load first")
local hill=point.ValleyReply
local function meter(source)
	local m=Instance.new("AudioAnalyzer")
	m.SpectrumEnabled=false
	m.Parent=hill
	local w=Instance.new("Wire")
	w.SourceInstance,w.TargetInstance=source,m
	w.Parent=m
	assert(w.Connected)
	return m
end
local dry,wet=meter(point.ToneWhistle),meter(hill.AudioFader)
local cam=workspace.CurrentCamera
local old,kind=cam.CFrame,cam.CameraType
local call,active=seat:GetAttribute("WhistleStart"),seat:GetAttribute("WhistleActive")
local ok,result=pcall(function()
	cam.CameraType=Enum.CameraType.Scriptable
	local function listen(d)
		cam.CFrame=CFrame.lookAt(point.WorldPosition+Vector3.new(d,0,0),point.WorldPosition)
		task.wait(.32)
	end
	listen(200)
	assert((hill.WorldPosition-point.WorldPosition).Z < -900)
	local t=os.clock()
	seat:SetAttribute("WhistleStart",workspace:GetServerTimeNow())
	seat:SetAttribute("WhistleActive",true)
	local start,answer
	local first,second=0,0
	repeat
		task.wait()
		local age=os.clock()-t
		if age>.48 and seat:GetAttribute("WhistleActive") then seat:SetAttribute("WhistleActive",false) end
		if dry.PeakLevel>.001 then start=start or age end
		if wet.PeakLevel>.001 then answer=answer or age end
		if age<2.6 then first=math.max(first,wet.PeakLevel)
		else second=math.max(second,wet.PeakLevel) end
	until os.clock()-t>3.85
	assert(start and answer and math.abs(answer-start-1.35)<.12,"Missing or mistimed reply")
	assert(second>0 and second<first*.25 and dry.PeakLevel<.001,"Echo did not decay")
	local listener=cam.RailDriveListener
	local levels={}
	for _,d in {15,250,1000,1500,1900,2040} do
		listen(d)
		local response=hill.AudioEmitter:GetAudibilityFor(listener)*hill.AudioFader.Volume*10^(hill.AudioEcho.WetLevel/20)
		assert(response<=point.Whistle:GetAudibilityFor(listener))
		assert(response<(levels[#levels] or 1))
		table.insert(levels,response)
	end
	assert(levels[#levels]==0)
	return {delay=answer-start,first=first,second=second,levels=levels}
end)
cam.CFrame,cam.CameraType=old,kind
seat:SetAttribute("WhistleStart",call)
seat:SetAttribute("WhistleActive",active)
dry:Destroy()
wet:Destroy()
assert(ok,result)
return game.HttpService:JSONEncode(result)
