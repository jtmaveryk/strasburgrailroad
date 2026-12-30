-- Studio Edit. Every supported, spawnable Rail Drive conversion except 90
-- and 765. Work on clones and use fresh sources even if Studio cached a module.
assert(not game:GetService("RunService"):IsRunning())
local stock=game.ServerStorage.RailroadStock
local folder=Instance.new("Folder")
for _,name in {"RailProfiles","RailRig","RailFleet","RailReversing","RailOutlets","RailPerformance"} do
	game.ServerScriptService[name]:Clone().Parent=folder
end
game.ReplicatedStorage.RailValveCurves:Clone().Parent=folder
local function fresh(source)
	return (source:gsub("game%.ReplicatedStorage%.RailValveCurves","script.Parent.RailValveCurves"))
end
folder.RailRig.Source=fresh(folder.RailRig.Source)
local fleet=require(folder.RailFleet)
local rig=require(folder.RailRig)
local profiles=require(folder.RailProfiles)
local performance=require(folder.RailPerformance)
local templates,seen={},{}
for _,ref in workspace.Spawners:GetDescendants() do
	if not ref:IsA("ObjectValue") or ref.Name~="Model" or not ref.Value or ref.Value.Parent~=stock or seen[ref.Value] then continue end
	if not ref.Value:FindFirstChild("Drive",true) then continue end
	local id=ref.Value:GetAttribute("StockId")
	local spec=profiles[id]
	if id=="stock-765" or id=="stock-103" or (spec and spec.family=="Decapod") then continue end
	assert(spec and spec.weight,id)
	seen[ref.Value]=true
	table.insert(templates,ref.Value)
end
table.sort(templates,function(a,b) return a:GetAttribute("StockId")<b:GetAttribute("StockId") end)
assert(#templates==60,#templates)
local client=Instance.new("ModuleScript")
local source=fresh(game.StarterPlayer.StarterPlayerScripts.RailMotion90.Source)
client.Source=assert(source:match("(local function resetBell90%(.+)%s+local function add%("))
	.."\n"..assert(source:match("(local function drawCord%(.+)%s+local function pivot%("))
	.."\nreturn {bind=bind,pose=fleetMotion,data=linkData,rod=rodMotion}"
client.Parent=folder
local motion=require(client)
local report={rows={},errors={},peak=0,pairs=0,poses=0,turnStep=2}
local function inspect(m,id)
	fleet.prepare(m)
	local joints={}
	for _,o in m:GetDescendants() do
		if (o:IsA("HingeConstraint") or o:IsA("CylindricalConstraint") or o:IsA("PrismaticConstraint")
			or o:IsA("BallSocketConstraint") or o:IsA("RodConstraint")) and o.Enabled and o.Attachment0 and o.Attachment1 then
			local a,b=o.Attachment0,o.Attachment1
			table.insert(joints,{a=a,b=b,kind=o.ClassName,span=(a.WorldPosition-b.WorldPosition).Magnitude,
				length=if o:IsA("RodConstraint") then o.Length else nil})
		end
	end
	local seat=m:FindFirstChild("Drive",true)
	local base,build=rig.measure(m,seat)
	local count=0
	build(m,function(_,name,x,half)
		local root=Instance.new("Part")
		root.Name,root.Anchored,root.Position,root.Parent=name,true,Vector3.new(x,base.Y,base.Z),m
		count+=1
		return {root=root,half=half}
	end)
	m:SetAttribute("RailFrames",count)
	local t={}
	assert(motion.bind(m,t),"incomplete client bind")
	local typ=profiles[id]
	local expected=if typ.hp or id=="stock-017" then 0 else 2
	local owners,origins,poses={},{},{}
	local row={id=id,name=m.Name,drivers=0,idlers=0,side=0,main=0,cross=0,links=0,pins=0,worst=0,frames=count}
	local fields={Driver="drivers",RailAxle="idlers",SideRod="side",MainRod="main",Crosshead="cross",ValveGear="links"}
	for _,link in t.links do
		local j=link.motor
		if j.Name=="RailAxle" then
			row.seating=math.max(row.seating or 0,math.abs(j.C0.Y-j:GetAttribute("Radius")))
			assert(row.seating<.005,"truck off rail "..row.seating)
		end
		owners[j.Part1]=j
		origins[j]=j.Part1.CFrame:Inverse()
		local k=assert(fields[j.Name],j.Name)
		row[k]+=1
	end
	-- Cross-check the constant term of Davis resistance against the
	-- journals on the rendered model, including tender and pilot axles.
	local single=assert(performance.consist({engines={{model=m,sign=1}},order={}}))
	local constant=1.3*typ.weight/2000+29*(row.drivers+row.idlers)
	assert(single.engine==typ.weight and math.abs(single.A-constant)<.001,"weight or axle count in resistance")
	local radius=m:GetAttribute("RollingRadius")
	assert(radius and radius>0 and row.drivers==m:GetAttribute("PoweredAxles"))
	assert(row.side==(if typ.hp then 0 else 2) and row.main==expected and row.cross==expected,"missing rod")
	local curves=require(folder.RailValveCurves)[m:GetAttribute("ValvePattern") or typ.family]
	assert(row.links==(if curves then #curves else 0),"missing valve link")
	local expectedIdlers={M=6,["E-10-a"]=5,["O-9-a"]=4,J=10,D16sb=6,K4s=7,Atlantic=7,A5s=4,A4b=4}
	assert(row.idlers==(expectedIdlers[typ.family] or 0),typ.family.." running gear "..row.idlers)
	for _,o in m:GetDescendants() do
		if o:IsA("WeldConstraint") then owners[o.Part1]=owners[o.Part0] end
	end
	local pins={}
	local function gear(j)
		return j and j.Name~="Driver" and j.Name~="RailAxle"
	end
	for _,p in joints do
		local a,b=p.a,p.b
		local x,y=owners[a.Parent],owners[b.Parent]
		if x==y or not (gear(x) or gear(y)) then continue end
		p.x,p.y=x,y
		p.start,p.finish=a.WorldPosition,b.WorldPosition
		p.axis=a.WorldAxis
		p.desc=(x and x.Name or "fixed").."/"..(y and y.Name or "fixed").." "..p.kind.." "..a.Parent.Parent.Name.." - "..b.Parent.Parent.Name
		table.insert(pins,p)
	end
	row.pins=#pins
	assert(typ.hp or #pins>=row.drivers*2+2*expected,"missing pin pairs")
	local trouble={}
	assert(t.variable or not curves,"no variable cutoff")
	local steps=if t.variable then 8 else 0
	row.settings=steps*2+1
	for q=-steps,steps do
		local setting=q/math.max(1,steps)
		for deg=-360,360,report.turnStep do
			local arc=radius*math.rad(deg)
			local travel=Vector3.new(arc,arc,0)
			for _,link in t.links do
				local j=link.motor
				poses[j]=j.Part0.CFrame*j.C0*motion.pose(link,travel,setting)*j.C1:Inverse()*origins[j]
			end
			for _,p in pins do
				local a,b=poses[p.x] or CFrame.identity,poses[p.y] or CFrame.identity
				local d=a*p.start-b*p.finish
				local gap=d.Magnitude
				if p.kind=="CylindricalConstraint" or p.kind=="PrismaticConstraint" then
					local axis=a:VectorToWorldSpace(p.axis)
					gap=(d-axis*d:Dot(axis)).Magnitude
				elseif p.length then
					gap=math.abs(gap-p.length)
				end
				if gap>row.worst then row.worst=gap row.bearing=p.desc row.degrees=deg row.gear=setting end
				if gap>.010 then trouble[p.desc]=math.max(gap,trouble[p.desc] or 0) end
			end
		end
	end
	if next(trouble) then row.trouble=trouble table.insert(report.errors,id.." pin error "..row.worst) end
	table.insert(report.rows,row)
	report.peak=math.max(row.worst,report.peak)
	report.pairs+=#pins
	report.poses+=row.settings*#t.links*(720/report.turnStep+1)
end
for _,template in templates do
	local id=template:GetAttribute("StockId")
	local m=template:Clone()
	local ok,issue=pcall(inspect,m,id)
	if not ok then table.insert(report.errors,id.." "..tostring(issue)) end
	m:Destroy()
	task.wait()
end
folder:Destroy()
return game.HttpService:JSONEncode(report)
