-- Fresh Play Solo server, no trains. Simulate stationary cars and a following move.
assert(game.PlaceId==5690559708 and game.RunService:IsStudio() and game.RunService:IsRunning() and game.RunService:IsServer())
local tags = game.CollectionService
local sites = tags:GetTagged("StrasburgCrossing")
for i=#sites,1,-1 do
	if not sites[i]:IsDescendantOf(workspace) then table.remove(sites,i) end
end
assert(#sites==4)
table.sort(sites,function(a,b) return a.ControlBox.Up.Position.X>b.ControlBox.Up.Position.X end)
-- Check each live mast, ignoring editor preview clones and archived displays.
local ids={"856-455W","856-457K","856-459Y","856-460T"}
for i,c in sites do
	local s=c.Signals
	for _,mast in {s.North,s.South} do
		local bandCount,markers=0,0
		for _,v in mast:GetDescendants() do
			if v:IsA("BasePart") then assert(v.Material~=Enum.Material.Foil) end
			if v.Name=="Reflective band" then bandCount+=1 end
			if v.Name=="Marker" then markers+=1 end
		end
		assert(markers==3)
		if i==1 or (i==3 and mast==s.South) then assert(bandCount==5) end
		local lines=mast["Blue enamel"].Enamel:GetChildren()
		local expected={["STRASBURG RAIL ROAD"]=true,[string.upper(c:GetAttribute("Road"))]=true,[ids[i]]=true}
		assert(#lines==3)
		for _,line in lines do
			assert(expected[line.Text])
			expected[line.Text]=nil
		end
	end
end
local board=sites[1].Signals.South["Do not stop on tracks"].Aluminum.Enamel
for i,legend in {"DO NOT","STOP","ON","TRACKS"} do
	assert(board["Line "..i].Text==legend)
end
local rows, fixtures = {}, {}
local function vehicle(i, tag)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.Transparency = "GradeTest",true,false,1
	p.Position = sites[i].Signals:GetAttribute("Center")
	p:AddTag(tag)
	p.Parent = workspace
	game.Debris:AddItem(p,45)
	return p
end
local t = os.clock()
local function elapsed() return math.round((os.clock()-t)*100)/100 end
for i,c in sites do
	assert(not c.ControlBox.IsOn.Value and c.ControlBox.CrossingValues.GateRaised.Value)
	rows[i] = {road=c:GetAttribute("Road")}
	fixtures[i] = vehicle(i,if i%2==0 then "LegacyCrossingCoupler" else "MovingCoupler")
end
while elapsed()<11 do
	task.wait(.05)
	for i,c in sites do
		local r,s,v = rows[i],c.Signals,c.ControlBox.CrossingValues
		if v.CrossingSignals.Value then r.warning = r.warning or elapsed() end
		if s:GetAttribute("Ring") then r.bell = true end
		if v.Gate.Value then r.command = r.command or elapsed() end
		if v.GateLowered.Value then r.down = r.down or elapsed() end
		if elapsed()>1 then assert(v.CrossingSignals.Value and s:GetAttribute("Phase")~=0) end
		if elapsed()<2.9 then assert(not v.Gate.Value and v.GateRaised.Value) end
	end
end
for i,c in sites do
	assert(rows[i].down and rows[i].bell and not c.Signals:GetAttribute("Ring"))
	fixtures[i]:Destroy()
end
task.wait(3)
local second = vehicle(3,"MovingCoupler")
task.wait(8)
assert(sites[3].ControlBox.IsOn.Value and sites[3].ControlBox.CrossingValues.GateLowered.Value)
second:Destroy()
for i,c in sites do
	if i==3 then continue end
	assert(not c.ControlBox.IsOn.Value and c.ControlBox.CrossingValues.CrossingSignals.Value)
end
task.wait(1)
local reverse = vehicle(1,"MovingCoupler")
task.wait(.45)
assert(sites[1].ControlBox.CrossingValues.Gate.Value,"Must reverse without repeating preflash")
reverse:Destroy()
task.wait(18)
for i,c in sites do
	local v = c.ControlBox.CrossingValues
	assert(v.GateRaised.Value and not v.CrossingSignals.Value and not v.Gate.Value and not v.GateLowered.Value)
	assert(c.Signals:GetAttribute("Phase")==0 and not c.Signals:GetAttribute("Ring"))
	rows[i].clear = true
end
return game.HttpService:JSONEncode(rows)
