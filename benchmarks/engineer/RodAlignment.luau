-- Studio Edit. Measure the original attachment pairs through a full turn in
-- either direction on detached copies. No templates enter the world.
assert(not game:GetService("RunService"):IsRunning())
local stock=game.ServerStorage.RailroadStock
local folder=Instance.new("Folder")
for _,name in {"RailProfiles","RailRig","RailFleet","RailOutlets"} do
	game.ServerScriptService[name]:Clone().Parent=folder
end
local fleet=require(folder.RailFleet)
local rig=require(folder.RailRig)
local profiles=require(folder.RailProfiles)
-- Exercise the actual client binding and transforms without starting the render loop.
local client=Instance.new("ModuleScript")
local source=game.StarterPlayer.StarterPlayerScripts.RailMotion90.Source
client.Source=assert(source:match("(local function resetBell90%(.+)%s+local function add%("))
	.."\n"..assert(source:match("(local function drawCord%(.+)%s+local function pivot%("))
	.."\nreturn {bind=bind,pose=fleetMotion,data=linkData,rod=rodMotion}"
client.Parent=folder
local motion=require(client)
local seen,templates={},{}
for _,ref in workspace.Spawners:GetDescendants() do
	if ref:IsA("ObjectValue") and ref.Name=="Model" and ref.Value and ref.Value.Parent==stock and not seen[ref.Value] and ref.Value:FindFirstChild("Drive",true) then
		seen[ref.Value]=true
		table.insert(templates,ref.Value)
	end
end
table.sort(templates,function(a,b) return a:GetAttribute("StockId")<b:GetAttribute("StockId") end)

local report={engines=0,pairs=0,errors={},peak=0,byFamily={},legacyEngines=0,legacyPairs=0,legacyPeak=0}
local function legacy(m,id)
	rig.legacy(m)
	local axle=assert(m:FindFirstChild("RodAxle",true))
	local body=axle.Parent.CFrame
	local groups,owner,pins={},{},{}
	local count,drivers=0,0
	for _,g in m:GetDescendants() do
		local base=g:GetAttribute("RodBase")
		if not base then continue end
		local link=motion.data(g)
		link.crosshead=g:GetAttribute("RodSlider")
		if not link.crank then drivers+=1 end
		link.rest=body*base
		for _,p in g:GetDescendants() do
			if p:IsA("BasePart") then owner[p]=link end
			local localPose=p:GetAttribute("RodLocal")
			if localPose then
				count+=1
				link.inverse=localPose*p.CFrame:Inverse()
			end
		end
		assert(link.inverse,"empty group")
		table.insert(groups,link)
	end
	assert(count==axle:GetAttribute("Parts"))
	assert(#groups==drivers+(if id=="stock-017" then 2 else 6))
	for _,o in m:GetDescendants() do
		if not (o:IsA("HingeConstraint") or o:IsA("CylindricalConstraint")) or not o.Enabled then continue end
		local a,b=o.Attachment0,o.Attachment1
		local x,y=a and owner[a.Parent],b and owner[b.Parent]
		if x and y and x~=y then table.insert(pins,{x,y,a.WorldPosition,b.WorldPosition,o:IsA("HingeConstraint")}) end
	end
	assert(#pins>=2*drivers+(if id=="stock-017" then 0 else 4))
	local worst=0
	for i=-36,36 do
		local rotation=CFrame.Angles(0,0,i*math.pi/18)
		for _,link in groups do
			link.pose=link.rest*(if link.crank then motion.rod(link,rotation) else rotation)*link.inverse
		end
		for _,p in pins do
			local d=p[1].pose*p[3]-p[2].pose*p[4]
			worst=math.max(worst,if p[5] then d.Magnitude else Vector2.new(d.X,d.Y).Magnitude)
		end
	end
	report.legacyPairs+=#pins
	report.legacyPeak=math.max(report.legacyPeak,worst)
	assert(worst<.1,"legacy peak gap "..worst)
	report.legacyEngines+=1
end
local function check(m,id)
	local joints={}
	for _,o in m:GetDescendants() do
		if (o:IsA("HingeConstraint") or o:IsA("CylindricalConstraint")) and o.Enabled and o.Attachment0 and o.Attachment1 then
			table.insert(joints,{o.Attachment0,o.Attachment1,o:IsA("HingeConstraint")})
		end
	end
	fleet.prepare(m)
	local base,build=rig.measure(m,m:FindFirstChild("Drive",true))
	local count=0
	build(m,function(_,name,x,half)
		local root=Instance.new("Part")
		root.Name,root.Anchored,root.Position,root.Parent=name,true,Vector3.new(x,base.Y,base.Z),m
		count+=1
		return {root=root,half=half}
	end)
	m:SetAttribute("RailFrames",count)
	local t={}
	assert(motion.bind(m,t))
	local owners,origins={},{}
	local side,main,cross=0,0,0
	local radius
	for _,link in t.links do
		local j=link.motor
		owners[j.Part1]=j
		origins[j]=j.Part1.CFrame:Inverse()
		if j.Name=="SideRod" then side+=1 radius=link.radius end
		if j.Name=="MainRod" then main+=1 end
		if j.Name=="Crosshead" then cross+=1 end
	end
	local expected=if id=="stock-017" then 0 else 2
	assert(side==2 and main==expected and cross==expected,"missing linkages")
	for _,o in m:GetDescendants() do
		if o:IsA("WeldConstraint") then owners[o.Part1]=owners[o.Part0] end
	end
	local pins={}
	for _,pair in joints do
		local a,b=pair[1],pair[2]
		local x,y=owners[a.Parent],owners[b.Parent]
		if x and y and x~=y and (x.Name=="SideRod" or y.Name=="SideRod" or x.Name=="MainRod" or y.Name=="MainRod") then
			table.insert(pins,{x,y,a.WorldPosition,b.WorldPosition,pair[3]})
		end
	end
	assert(#pins>=m:GetAttribute("PoweredAxles")*2+2*expected,"missing pin pairs")
	local worst=0
	local poses={}
	for i=-36,36 do
		local travel=Vector3.new(0,i*math.pi*radius/18,0)
		for _,link in t.links do
			local j=link.motor
			poses[j]=j.Part0.CFrame*j.C0*motion.pose(link,travel)*j.C1:Inverse()*origins[j]
		end
		for _,p in pins do
			-- Cylindrical bearings permit lateral travel along Z.
			local d=poses[p[1]]*p[3]-poses[p[2]]*p[4]
			worst=math.max(worst,if p[5] then d.Magnitude else Vector2.new(d.X,d.Y).Magnitude)
		end
	end
	report.pairs+=#pins
	local family=profiles[id].family
	report.byFamily[family]=math.max(report.byFamily[family] or 0,worst)
	report.peak=math.max(report.peak,worst)
	if id=="stock-094" or id=="stock-017" then report[id]=worst end
	assert(worst<.1,"peak gap "..worst)
	report.engines+=1
end
for _,template in templates do
	local id=template:GetAttribute("StockId")
	local _,convert=fleet.resolve(template,true)
	if profiles[id].hp then continue end
	local original=template:Clone()
	local passed,issue=pcall(legacy,original,id)
	if not passed then table.insert(report.errors,id.." legacy "..tostring(issue)) end
	original:Destroy()
	if not convert then continue end
	local m=template:Clone()
	local ok,err=pcall(check,m,id)
	if not ok then table.insert(report.errors,id.." "..tostring(err)) end
	m:Destroy()
	task.wait()
end
client:Destroy()
folder:Destroy()
return game.HttpService:JSONEncode(report)
