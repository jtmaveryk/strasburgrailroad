-- Studio Play Solo server. Start with empty berths.
assert(game.PlaceId==5690559708 and game:GetService("RunService"):IsRunning() and game:GetService("RunService"):IsServer() and game:GetService("RunService"):IsStudio())
assert(#game.Players:GetPlayers()<=1)
local ss=game.ServerScriptService
local stock=game.ServerStorage.RailroadStock
local fleet=require(ss.RailFleet)
local list,seen={},{}
for _,r in workspace.Spawners:GetDescendants() do
 if r:IsA("ObjectValue") and r.Name=="Model" and r.Value and r.Value.Parent==stock and not seen[r.Value] and r.Value:FindFirstChild("Drive",true) then
 seen[r.Value]=true table.insert(list,r.Value)
 end
end
if not seen[stock["765"]] then table.insert(list,stock["765"]) end
table.sort(list,function(a,b) return a:GetAttribute("StockId")<b:GetAttribute("StockId") end)

-- Count complete Legacy Physics rope sections, including the cab side of each guide.
local function expected(id)
	if table.find({1,30,34,36,38,39,40,43,67,68,69,70,71,72,96,47,48,49,50,51,52,59,66},id) then return 1 end
	if table.find({24,25},id) then return 3 end
	if table.find({2,3,60,77,78,79,80,81,82,83,84,85,86,87,88,91,92,97,99,100,101},id) then return 2 end
	return 0
end

local factory=require(ss.StockFactory)
local report={passed=0,ropes=0,animated=0,fixed=0,without=0,errors={}}
local function same(a,b)
	return a and b and a.Name==b.Name and a.Parent.Name==b.Parent.Name and (a.Position-b.Position).Magnitude<.01
end
local function check(tpl,m)
	local id=tonumber(tpl:GetAttribute("StockId"):sub(7))
	local original=fleet.resolve(tpl,false)
	local sources={}
	for _,o in original:GetDescendants() do
		if o:IsA("RopeConstraint") and o.Parent.Name~="Connect" then sources[o]=true end
	end
	local count,ports=0,{}
	local kit=m:FindFirstChild("AnimatedBell Kit (Manual)",true)
	local attached=false
	local root=m.RailEngine
	assert(root:GetAttribute("Odometer") and root.Anchored,"drive")
	for _,r in m:GetDescendants() do
		if not r:IsA("RopeConstraint") then continue end
		if r.Parent.Name=="Connect" then ports[r.Parent]=true continue end
		if r.Name~="BellRope" then continue end
		count+=1
		local a,b=r.Attachment0,r.Attachment1
		assert(r.Visible and r.Enabled and a and b and a:IsDescendantOf(m) and b:IsDescendantOf(m),"ends")
		assert(a.Parent.AssemblyRootPart==root and b.Parent.AssemblyRootPart==root,"assembly")
		if kit and (a:IsDescendantOf(kit.Bell.Top) or b:IsDescendantOf(kit.Bell.Top)) then attached=true end
		local match
		for source in sources do
			if same(source.Attachment0,a) and same(source.Attachment1,b) then match=source break end
		end
		assert(match and match.Color==r.Color and match.Thickness==r.Thickness and match.Length==r.Length,"source mismatch")
		sources[match]=nil
	end
	local n=0
	for _ in ports do n+=1 end
	assert(n==2,"coupler ends "..n)
	assert(count==expected(id),"rope count "..count)
	if count==0 then report.without+=1
	elseif kit then
		assert(attached and root.Bell.Part1:IsDescendantOf(kit.Bell.Top) and root.Clapper.Part1:IsDescendantOf(kit.Bell.Clanger),"bell pivots")
		report.animated+=1
	else report.fixed+=1 end
	report.ropes+=count
end
for _,tpl in list do
	local source,convert=fleet.resolve(tpl,true)
	local m
	local ok,err=pcall(function()
		m=assert(factory.spawn(source,nil,nil,convert))
		task.wait(.13)
		check(tpl,m)
	end)
	if m then m:Destroy() end
	if ok then report.passed+=1 else table.insert(report.errors,tpl.Name.." "..tostring(err)) end
	task.wait()
end
return game.HttpService:JSONEncode(report)
