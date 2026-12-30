-- Strasburg fleet smoke test. Run on the Studio Play Server, never the client or Edit.
-- Ranges are inclusive StockId numbers, not positions in GetChildren(). Follow nextFirst
-- when a batch fills. Use only={26,28,29,56,83} to restrict the range to specific IDs.
-- compare may be "issues", "always" or "never". Originals are never run as raw models.
-- Use reverse=true on alternating repeat batches to swap the order within every pair.
local options={first=1,last=101,only=nil,limit=12,settle=2.25,reverse=false,compare="issues"}
local run=game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsServer() and run:IsRunning(),"Studio Play Server only")
assert(options.first%1==0 and options.last%1==0 and options.first>=1 and options.first<=options.last and options.last<=101)
assert(options.limit%1==0 and options.limit>=1 and options.limit<=20 and options.settle>=1 and options.settle<=4)
assert(options.compare=="issues" or options.compare=="always" or options.compare=="never")
local start=os.clock()
local cutoff=start+218 -- leave time for the last activation and disposal inside a 250 s call
local server=game:GetService("ServerScriptService")
local storage=game:GetService("ServerStorage")
local lib=assert(storage:FindFirstChild("RailroadStock"))
local originals=storage:FindFirstChild("RideOriginals")
local boards=assert(workspace:FindFirstChild("Spawners"))
local log=game:GetService("LogService")
for _,name in {"StockFactory","StockRig","StockRetirement","StockControls"} do
	assert(server:FindFirstChild(name) and server[name]:IsA("ModuleScript"),"Missing "..name)
end
local factory=require(server.StockFactory)
local retirement=require(server.StockRetirement)
-- Frozen active roster from stock-manifest.json and the post-build catalog-pairs.json.
-- Name, track, seats, hinges, motors, Rotate joints, markers, roots, anchors,
-- incomplete hinges, board references, cabs, known startup part removals,
-- tagged couplers, pre-existing untouchable ends and sorted source codes.
-- The 18 unlisted IDs have no entry.
local expected={
	[1]={"N&W 475 (Excursion Livery W/ Whitewalls)","Left",7,45,4,12,6,37,0,8,1,1,0,2,0,"2,3,4,5,6,6,7"},
	[2]={"AT&SF 576","Left",4,32,3,12,6,27,0,2,1,1,0,2,0,"2,3,4,5,6,7"},
	[3]={"Black Livery 89","Right",4,32,3,12,6,28,0,2,1,1,1,2,0,"2,3,4,5,6,7"},
	[4]={"BoxCar Freight Set","Yard Mid",0,0,0,0,6,4,0,0,1,0,0,8,0,""},
	[17]={"Dummy Thomas","Right",4,13,3,0,2,10,0,0,1,1,0,2,0,"5,6,8,8,9,10,11,12,13"},
	[18]={"Empty FlatCar Freight Set Paradise","Yard South",0,6,0,36,12,9,0,0,1,0,0,6,0,""},
	[19]={"FlatCar Freight Set","Yard South",0,10,0,60,20,15,0,0,1,0,0,10,0,""},
	[20]={"FlatCar Freight Set Paradise","Yard South",0,8,0,48,16,12,0,0,1,0,0,8,0,""},
	[21]={"GMR V1 ","Right",4,30,3,12,6,25,0,2,1,1,0,2,0,"2,3,4,5,6,7"},
	[22]={"GMR V2","Right",4,30,3,12,6,25,0,2,1,1,0,2,0,"2,3,4,5,6,7"},
	[23]={"GMR V3 ","Right",4,30,3,12,6,25,0,2,1,1,0,2,0,"2,3,4,5,6,7"},
	[24]={"GMR V4","Right",4,32,3,12,6,27,0,2,1,1,0,2,0,"2,3,4,5,6,7"},
	[25]={"GMR V5","Right",4,32,3,12,6,27,0,2,1,1,0,2,0,"2,3,4,5,6,7"},
	[26]={"Half Hourly Coaches","Station 2",213,50,0,0,90,51,0,5,1,0,0,14,0,"16,16,16,16,16,17,17,17,17,17"},
	[27]={"Hello Dolly","Left",3,23,2,0,8,30,0,0,1,1,0,1,0,"5,6,7,9,9,9,9,9,9"},
	[28]={"Hopper Freight","Yard Mid",0,6,0,24,12,9,0,0,1,0,0,6,0,""},
	[29]={"Hourly Coaches","Station 1",299,65,0,0,111,65,0,8,1,0,0,18,0,"16,16,16,16,16,16,16,16,17,17,17,17,17,17,17,17"},
	[30]={"IV 475 (1999)","Left",7,45,4,12,6,37,0,8,1,1,0,2,0,"2,3,4,5,6,6,7"},
	[31]={"Lady","Right",4,10,2,0,0,9,0,0,1,1,0,2,0,"5,6,8,8"},
	[32]={"Mixed Freight Set","Yard South",0,0,0,56,16,28,0,0,1,0,0,8,0,"33,33"},
	[33]={"Mixed Freight Set Paradise","Yard South",0,0,0,70,20,35,0,0,1,0,0,10,0,"33,33,34"},
	[34]={"N&W \"382\" (2010)","Left",7,45,4,12,6,37,0,8,1,1,0,2,0,"2,3,4,5,6,6,7"},
	[35]={"N&W \"382\" (2019)","Left",7,45,4,12,6,37,0,8,1,1,0,2,0,"2,3,4,5,6,6,7"},
	[36]={"N&W 475 (2017-2018)","Left",7,45,4,12,6,37,0,8,1,1,0,2,0,"2,3,4,5,6,6,7"},
	[37]={"N&W 475 (2019)","Left",7,45,4,12,6,37,0,8,1,1,0,2,0,"2,3,4,5,6,6,7"},
	[38]={"N&W 475 (2020-2021)","Left",7,45,4,12,6,37,0,8,1,1,0,2,0,"2,3,4,5,6,6,7"},
	[39]={"N&W 475 Christmas Lights","Left",7,45,4,12,6,37,0,8,1,1,80,2,0,"2,3,4,5,6,6,7"},
	[40]={"N&W 475 Snow","Left",7,45,4,12,6,37,0,8,1,1,0,2,0,"2,3,4,5,6,6,7"},
	[41]={"N&W Class J #611","Left",5,43,4,0,16,35,3,1,1,1,0,2,0,"6,7,15,18,19,20,21,22,23,24,25,26,26,26,26,27,28"},
	[42]={"N&W Class J #611 Snow","Left",5,43,4,0,16,35,3,1,1,1,0,2,0,"6,7,15,18,19,20,21,22,23,24,25,26,26,26,26,27,28"},
	[43]={"N&W M Class #475 repaired","Left",7,45,4,12,6,37,0,8,1,1,0,2,0,"2,3,4,5,6,6,7"},
	[47]={"PRR 1223","Left",3,23,2,0,8,30,0,0,2,1,0,2,0,"5,6,7,9"},
	[48]={"PRR 1223 Penn Special","Left",3,23,2,0,8,30,0,0,1,1,0,2,0,"5,6,7,9,9"},
	[49]={"PRR 3730 K4","Right",3,25,0,3,9,33,0,1,1,1,0,2,0,"2,3,4,5,6,7"},
	[50]={"PRR 7002 1902","Left",4,13,2,0,9,20,0,0,1,1,0,2,0,"2,3,4,5,6,7"},
	[51]={"PRR 7002 1939","Left",4,13,2,0,9,20,0,0,2,1,0,2,0,"2,3,4,5,6,7"},
	[52]={"PRR 8063","Left",3,13,2,0,9,20,0,0,1,1,0,2,0,"2,3,4,5,6,7"},
	[53]={"PRR 9331","Right",4,6,4,0,4,7,0,0,1,1,0,2,2,""},
	[54]={"PRR 94","Right",4,29,2,8,7,28,0,6,1,1,0,2,0,"2,3,4,5,6"},
	[56]={"Pennsylvania Coach Set","Station 2",15,45,0,0,65,39,0,10,1,0,0,10,0,"16,16,16,16,16,17,17,17,17,17"},
	[57]={"Percy","Right",4,16,2,0,2,13,0,2,1,1,0,2,0,"5,6,8,8,9,10,11,12,13"},
	[58]={"Powhatan Arrow","Station 2",10,8,0,0,16,12,0,0,1,0,0,8,0,"1,1,1,1,1,1,1,1"},
	[59]={"RDG 1887","Right",4,47,2,0,6,33,0,9,1,1,0,2,0,"2,3,4,5,6,29,30,31,31,32"},
	[60]={"SRC  90 13-23","Right",4,32,5,0,3,38,0,0,1,1,0,2,0,"2,3,4,6,7"},
	[61]={"SRC \"Cinder Catcher\" Lounge Car w/ regen ANTILAG","Station 3",40,0,0,0,2,1,0,0,1,0,0,2,0,"16,17"},
	[62]={"SRC 31 (2000)","Left",6,23,3,12,5,19,0,6,1,1,0,2,0,"2,3,4,5,6"},
	[63]={"SRC 31 (60's)","Left",6,23,3,12,5,19,0,6,1,1,0,2,0,"2,3,4,5,6"},
	[64]={"SRC 31 (80's)","Left",6,23,3,12,5,19,0,6,1,1,0,2,0,"2,3,4,5,6"},
	[65]={"SRC 33","Right",4,6,4,0,4,7,0,0,1,1,0,2,2,""},
	[66]={"SRC 4","Right",4,47,2,0,6,32,0,9,2,1,0,2,0,"2,3,4,5,6,29,30,31,31,32"},
	[67]={"SRC 475 (1993-1995)","Left",7,45,4,12,6,37,0,8,1,1,0,2,0,"2,3,4,5,6,6,7"},
	[68]={"SRC 475 (1996-1998/2000-2004)","Left",7,45,4,12,6,37,0,8,1,1,0,2,0,"2,3,4,5,6,6,7"},
	[69]={"SRC 475 (2005-2012)","Left",7,45,4,12,6,37,0,8,1,1,0,2,0,"2,3,4,5,6,6,7"},
	[70]={"SRC 475 (2013>2015-2016)","Left",7,45,4,12,6,37,0,8,1,1,0,2,0,"2,3,4,5,6,6,7"},
	[71]={"SRC 475 (2014 1)","Left",7,45,4,12,6,37,0,8,1,1,0,2,0,"2,3,4,5,6,6,7"},
	[72]={"SRC 475 (2014 2)","Left",7,45,4,12,6,37,0,8,1,1,0,2,0,"2,3,4,5,6,6,7"},
	[73]={"SRC 7312","Left",6,23,3,12,5,19,0,6,1,1,0,2,0,"2,3,4,5,6"},
	[74]={"SRC 7312 Christmas Lights","Left",6,23,3,12,5,19,0,6,1,1,0,2,0,"2,3,4,5,6"},
	[75]={"SRC 7312 Snow","Left",6,23,3,12,5,19,0,6,1,1,0,2,0,"2,3,4,5,6"},
	[76]={"SRC 8618","Right",4,6,4,0,4,7,0,0,1,1,0,2,0,"5"},
	[77]={"SRC 89","Right",4,32,3,12,6,27,0,2,1,1,0,2,0,"2,3,4,5,6,7"},
	[78]={"SRC 89 Christmas Lights","Left",4,32,3,12,6,27,0,2,1,1,0,2,0,"2,3,4,5,6,7"},
	[79]={"SRC 89 Snow","Left",4,32,3,12,6,27,0,2,1,1,0,2,0,"2,3,4,5,6,7"},
	[80]={"SRC 90 1980s","Right",3,32,5,0,3,38,0,0,1,1,0,2,0,"2,3,4,6,7"},
	[81]={"SRC 90 Christmas Lights","Left",4,32,5,0,3,38,0,0,1,1,0,2,0,"2,3,4,6,7"},
	[82]={"SRC 90 Egg","Right",3,32,5,0,3,38,0,0,1,1,0,2,0,"2,3,4,6,7,14,15"},
	[83]={"SRC 90 Present Day","Right",3,32,5,0,3,38,0,0,1,1,0,2,0,"2,3,4,6,7"},
	[84]={"SRC 90 Snow","Left",4,32,5,0,3,38,0,0,1,1,0,2,0,"2,3,4,6,7"},
	[85]={"SRC 911","Right",4,32,3,12,6,27,0,2,1,1,0,2,0,"2,3,4,5,6,7"},
	[86]={"SRC Egg 89","Right",4,32,3,12,6,28,0,2,1,1,1,2,0,"2,3,4,5,6,7"},
	[87]={"SRC GW 90","Right",3,32,5,0,3,38,0,0,1,1,0,2,0,"2,3,4,6,7,14,15"},
	[88]={"SRC GW 90 2013","Right",4,32,5,0,3,38,0,0,1,1,0,2,0,"2,3,4,6,7"},
	[90]={"Santa Fe Coaches","Station 3",15,41,0,16,53,32,0,8,1,0,0,8,0,"16,16,16,16,17,17,17,17"},
	[91]={"SilverStar","Left",4,32,3,12,6,27,0,2,1,1,5,2,0,"2,3,4,5,6,7"},
	[92]={"Slopeback 90","Left",3,32,5,0,3,38,0,0,1,1,0,2,0,"2,3,4,6,7,14,15"},
	[93]={"Strasburg Mavis","Right",4,6,4,0,4,7,0,0,1,1,0,2,0,"5"},
	[94]={"Strasburg Thomas","Right",5,40,3,0,2,32,0,0,1,1,0,2,0,"5,6,8,8,9,10,11,12,13,19,35"},
	[96]={"The bite of 475","Left",7,47,4,12,6,37,0,8,1,1,0,2,0,"2,3,4,5,6,6,7"},
	[97]={"USATC  89","Right",4,32,3,12,6,27,0,2,1,1,0,2,0,"2,3,4,5,6,7"},
	[98]={"Vintage Freight","Yard Mid",4,10,0,38,28,29,0,0,1,0,0,14,0,""},
	[99]={"Yellow V1 89","Right",4,32,3,12,6,28,0,2,1,1,1,2,0,"2,3,4,5,6,7"},
	[100]={"Yellow V2 89","Right",4,32,3,12,6,28,0,2,1,1,1,2,0,"2,3,4,5,6,7"},
	[101]={"Yellow V3 89","Right",4,32,3,12,6,28,0,2,1,1,1,2,0,"2,3,4,5,6,7"},
}

-- The model at archive/studio/6105/RailroadStock.rbxm contains 381 enabled Scripts,
-- 108 enabled LocalScripts and eight ModuleScripts on selectable stock.
-- Match the complete per-model multiset before admitting either test copy.
local known={
	ModuleScript={
		[4221190034]=1,
	},
	Script={
		[165816411]=7,[580093078]=35,[611895890]=21,[695315868]=34,[1062857637]=26,[1218685066]=3,
		[1282568882]=5,[1322418203]=32,[1402324395]=8,[1598616817]=19,[1679804808]=24,[1968629534]=31,
		[1994490881]=28,[2130373781]=25,[2360671838]=22,[2376100673]=11,[2595841785]=15,[2841994037]=23,
		[2967958966]=10,[3024430688]=27,[3052191336]=20,[3077479252]=30,[3097518982]=13,[3518129739]=4,
		[3554186343]=2,[3611639190]=18,[3624025195]=14,[3741598714]=33,[3988561978]=9,[4051913949]=16,
		[4244847488]=29,
	},
	LocalScript={
		[1565411693]=6,[1880841699]=12,[2786370755]=17,
	},
}
local function vetted(obj,stock,baseline)
	local ok,body=pcall(function() return obj.Source end)
	if not ok then return nil,"unreadable source" end
	body=body:gsub("\r","")
	local key=5381 -- same source fingerprint as BuildStock
	for i=1,#body do key=(key*33+string.byte(body,i))%4294967296 end
	-- Map the verified replacement for the seated character script to its original
	-- role. Reject the old script on converted cars and any unfamiliar replacement.
	if not baseline and obj:IsA("LocalScript") and obj.Name=="RemainSeated" then
		local expected={["stock-026"]=true,["stock-029"]=true,["stock-056"]=true,["stock-061"]=true,["stock-090"]=true}
		return expected[stock] and obj.Parent.Name=="Control" and key==2094182742 and 17 or nil,tostring(key)
	end
	-- Verify the corrected switch scripts on current stock.
	if not baseline and obj:IsA("Script") and obj.Name=="Switch" then
		if stock=="stock-041" or stock=="stock-042" then return key==995579265 and 18 or nil,tostring(key) end
		if stock=="stock-094" then return key==3183485029 and 35 or nil,tostring(key) end
	end
	local ids=known[obj.ClassName]
	return ids and ids[key],tostring(key)
end

local function index(folder)
	local items={}
	if not folder then return items end
	for _,model in folder:GetChildren() do
		local id=model:GetAttribute("StockId")
		if not id or not model:IsA("Model") then continue end
		if items[id]~=nil then items[id]=false else items[id]=model end
	end
	return items
end
local active,backup=index(lib),index(originals)
local refs={}
for _,ref in boards:GetDescendants() do
	if not ref:IsA("ObjectValue") or ref.Name~="Model" then continue end
	local id=ref:GetAttribute("StockId")
	if not id or not ref.Value or ref.Value~=active[id] or ref.Value.Parent~=lib then continue end
	local board=ref
	while board and board.Parent~=boards do board=board.Parent end
	local click=board and board:FindFirstChildOfClass("ClickDetector")
	local scriptFolder=click and click:FindFirstChild("Script")
	local gui=scriptFolder and scriptFolder:FindFirstChild("ScreenGui")
	if not gui or not ref:IsDescendantOf(gui) then continue end
	if not refs[id] then refs[id]={board=board,gui=gui,count=0} end
	refs[id].count+=1
end
local function berth(entry,template)
	local board=entry.board
	if board.Name=="Paradise Freight Spawner" then
		local which={["stock-018"]="Paradise 1",["stock-033"]="Paradise 2",["stock-020"]="Paradise 3"}
		return board.Parent:FindFirstChild(assert(which[template:GetAttribute("StockId")]))
	end
	local selector=entry.gui.ViewportFrame.Script
	local ref=selector:FindFirstChild(template.Track.Value)
	return ref and ref:IsA("ObjectValue") and ref.Value
end
-- Use the production berth projection, including the extension for long consists.
local function clear(sensor,template)
	for _,m in workspace:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("StockBuild")==1 and m:GetAttribute("StockId") then
			return "Other active train "..m.Name
		end
	end
	if not sensor or not sensor:IsA("BasePart") or not sensor:IsDescendantOf(workspace) then return "No active berth" end
	local frame,size=sensor.CFrame,sensor.Size
	local offsetFrame=template:GetAttribute("StockSpawnFrame")
	local cf,box=nil,template:GetAttribute("StockSpawnSize")
	if typeof(offsetFrame)=="CFrame" and typeof(box)=="Vector3" then
		cf=template:GetPivot()*offsetFrame
	else
		cf,box=template:GetBoundingBox()
	end
	local alongX=size.X>size.Z
	local axis=if alongX then frame.RightVector else -frame.LookVector
	local half=(math.abs(axis:Dot(cf.RightVector))*box.X+math.abs(axis:Dot(cf.UpVector))*box.Y
		+math.abs(axis:Dot(cf.LookVector))*box.Z)*.5
	local offset=axis:Dot(cf.Position-frame.Position)
	local extent=math.max(size.X,size.Z)*.5
	local low,high=math.min(-extent,offset-half),math.max(extent,offset+half)
	frame=frame+axis*((low+high)*.5)
	size=if alongX then Vector3.new(high-low,size.Y,size.Z) else Vector3.new(size.X,size.Y,high-low)
	for _,part in workspace:GetPartBoundsInBox(frame,size) do
		local delta=part.Position-frame.Position
		local inside=true
		for i,dir in {frame.RightVector,frame.UpVector,frame.LookVector} do
			local p,e=part.CFrame,part.Size
			local width=if i==1 then size.X elseif i==2 then size.Y else size.Z
			local span=math.abs(dir:Dot(p.RightVector))*e.X+math.abs(dir:Dot(p.UpVector))*e.Y+math.abs(dir:Dot(p.LookVector))*e.Z
			if math.abs(dir:Dot(delta))*2>width+span then inside=false break end
		end
		if not inside then continue end
		if not part.Anchored then return "Berth occupied by "..part:GetFullName() end
		local ancestor=part:FindFirstAncestorOfClass("Model")
		while ancestor and ancestor~=workspace do
			local track=ancestor:FindFirstChild("Track")
			if (track and track:IsA("StringValue")) or ancestor:FindFirstChildOfClass("Humanoid") then
				return "Berth occupied by "..ancestor:GetFullName()
			end
			ancestor=ancestor:FindFirstAncestorOfClass("Model")
		end
	end
	return nil
end

local function extra(p)
	return p.Name=="DetailMass" or p:GetAttribute("RailMeshFaces")~=nil or p:GetAttribute("RailMeshParts")~=nil
end
-- Recreate the handles used by StockRig.connect, before any dynamic welds exist.
local function handles(model,objects)
	local map={}
	local function visit(m,recipe,parent)
		local h=m:FindFirstChild("AHandle") or m:FindFirstChildWhichIsA("BasePart")
		if not h and (recipe==118 or recipe==187) then h=parent end
		map[m]=h
		for _,child in m:GetChildren() do
			if child:IsA("Model") and not ((recipe==118 and child.Name=="Coupler") or (recipe==187 and child.Name==" ")) then
				visit(child,recipe,h)
			end
		end
	end
	local function group(m)
		local r=m:GetAttribute("StockWeldRecipe")
		if r then visit(m,r) end
	end
	group(model)
	for _,m in objects do if m:IsA("Model") then group(m) end end
	return map
end
local function host(p,map)
	local g=p.Parent
	local weld=p:FindFirstChild("RailVisualWeld")
	if weld and weld:IsA("WeldConstraint") then
		if weld.Part0==p then return weld.Part1 end
		if weld.Part1==p then return weld.Part0 end
	end
	return map[g] or g:FindFirstChild("AHandle") or g:FindFirstChildWhichIsA("BasePart")
end
local function inModel(value,model)
	return value and value:IsDescendantOf(model)
end
local function path(model,p)
	return p:GetFullName():sub(#model:GetFullName()+2)
end
local supports={ [3]=2, [39]=4, [41]=3, [42]=3, [59]=1, [86]=2, [91]=3, [99]=2, [100]=2, [101]=2 }
local function setup(input,baseline,e)
	local objects=input:GetDescendants()
	local map=handles(input,objects)
	local marked,signatures={},{}
	-- Stamp the disposable input only. The next clone carries these identities
	-- through child reordering, duplicate display names and generated welds.
	local pre={parts=0,details={},supports={},cab=0,couplers=0,controls=0,original=baseline}
	local stock=input:GetAttribute("StockId")
	local function internal(a,b)
		return (not a or inModel(a,input)) and (not b or inModel(b,input))
	end
	for i,o in objects do
		if o:IsA("ModuleScript") or (o:IsA("BaseScript") and o.Enabled) then
			local code,checksum=vetted(o,stock,baseline)
			if not code then error("Unreviewed script "..path(input,o).." ("..checksum..")",0) end
			table.insert(signatures,code)
		elseif o:IsA("BasePart") then
			pre.parts+=1
			if o:GetAttribute("StockCab") then pre.cab+=1 end
			if o:GetAttribute("StockCoupler") then pre.couplers+=1 end
			if extra(o) then
				local h=host(o,map)
				local ref=h and h:IsA("BasePart") and h.CFrame:ToObjectSpace(o.CFrame)
				local index=#pre.details+1
				o:SetAttribute("RoadTestDetail",index)
				if ref and inModel(h,input) and not marked[h] then
					marked[h]=index
					h:SetAttribute("RoadTestHandle",index)
				end
				pre.details[index]={name=o.Name,parent=path(input,o.Parent),offset=ref,handle=marked[h]}
			end
		elseif o:IsA("ObjectValue") and o.Name=="StockRigSupport" then
			local a,b=o.Value,o.Parent
			assert(internal(a,b) and a and a:IsA("BasePart") and b:IsA("BasePart") and a~=b,"Invalid support")
			local idx=#pre.supports+1
			pre.supports[idx]=a.CFrame:ToObjectSpace(b.CFrame)
			o:SetAttribute("RoadSupport",idx)
		elseif o:IsA("JointInstance") or o:IsA("WeldConstraint") or o:IsA("NoCollisionConstraint") then
			if not internal(o.Part0,o.Part1) then error("External joint "..path(input,o),0) end
		elseif o:IsA("Constraint") then
			if not internal(o.Attachment0,o.Attachment1) then error("External constraint "..path(input,o),0) end
		elseif o.Name=="VehicleSeat2 Configuration" and o:GetAttribute("MotorVariant") then
			local ref=o:FindFirstChild("DriverSeat")
			local seat=ref and ref:IsA("ObjectValue") and ref.Value
			if not inModel(seat,input) or not seat:IsA("VehicleSeat") or seat.Name~="GOING" then
				error("Invalid motor seat "..path(input,o),0)
			end
			pre.controls+=1
		end
		if i%1800==0 then task.wait() end
	end
	table.sort(signatures)
	local signature=table.concat(signatures,",")
	assert(signature==e[16],"Script list changed from ["..e[16].."] to ["..signature.."]")
	assert(not baseline or #pre.details==0,"Original contains replacement geometry")
	local needed=not baseline and supports[tonumber(stock:sub(7))] or 0
	assert(#pre.supports==needed,"Body attachment count changed")
	return pre
end
local function round(v) return math.round(v*100)/100 end
local function read(model,pre,e,row,issue)
	assert(model.Parent==workspace,"Removed while settling")
	local objects=model:GetDescendants()
	local map=handles(model,objects)
	local seen,links,details={},{},{}
	local attached,verified,err={},0,0
	local n={parts=0,roots=0,anchored=0,seats=0,hinges=0,motors=0,broken=0,axles=0,wheels=0,
		controls=0,cab=0,couplers=0,untouchable=0,meshes=0,proxies=0,faces=0,loose=0,mass=0,speed=0}
	for _,o in objects do
		if o:IsA("ObjectValue") and o.Name=="StockRigSupport" then
			local idx=o:GetAttribute("RoadSupport")
			local a,b=o.Value,o.Parent
			local offset=pre.supports[idx]
			if not offset or attached[idx] or not inModel(a,model) or b.Anchored or a.Anchored or
				a.AssemblyRootPart~=b.AssemblyRootPart or not a.AssemblyRootPart or a.AssemblyRootPart.Anchored then
				issue("support",path(model,b))
			else
				local diff=offset:ToObjectSpace(a.CFrame:ToObjectSpace(b.CFrame))
				local _,angle=diff:ToAxisAngle()
				if diff.Position.Magnitude>.012 or math.abs(angle)>.001 then issue("supportOffset",path(model,b)) end
				err=math.max(err,diff.Position.Magnitude)
				attached[idx]=true
				verified+=1
			end
		elseif o:IsA("BasePart") then
			n.parts+=1
			if o.Anchored then n.anchored+=1 end
			local root=o.AssemblyRootPart
			if not inModel(root,model) then
				issue("externalRoot",path(model,o))
			elseif not seen[root] then
				seen[root]=true
				n.roots+=1
				if root.AssemblyMass<math.huge then n.mass+=root.AssemblyMass end
				n.speed=math.max(n.speed,root.AssemblyLinearVelocity.Magnitude)
				if #root:GetConnectedParts(true)==0 then n.loose+=1 issue("loose",path(model,root)) end
			end
			if o.Name=="Glider" or o.Name=="Wheel Collide" then
				n.wheels+=1
				if o.Position.Y < -2 or o.Position.Y>23 then issue("offTrack",path(model,o).." Y="..round(o.Position.Y)) end
			end
			if o:IsA("Seat") or o:IsA("VehicleSeat") then
				n.seats+=1
				if o.Occupant then issue("occupied",path(model,o)) end
			end
			if o:GetAttribute("StockCab") then
				n.cab+=1
				row.keyH=o:GetAttribute("StockKeyH")
				row.keyB=o:GetAttribute("StockKeyB")
				local ctl=o:FindFirstChild("Controller")
				local gui=o:FindFirstChild("Car")
				local proxy=o.Parent:FindFirstChild("GOING",true)
				if o.Name~="Drive" or not o:IsA("VehicleSeat") or not ctl or not ctl:IsA("RemoteEvent")
					or not gui or not gui:FindFirstChild("Frame") or not gui.Frame:FindFirstChild("Seat")
					or not proxy or not proxy:IsA("VehicleSeat") then issue("cab",path(model,o)) end
			end
			if o:GetAttribute("StockCoupler") then
				n.couplers+=1
				local r=o:FindFirstChild("RopeConstraint")
				local a=o:FindFirstChild("Attachment")
				if not o.CanTouch then n.untouchable+=1 end
				if o.Name~="Connect" or not o:FindFirstChildOfClass("ClickDetector")
					or not a or not r or not r:IsA("RopeConstraint") or r.Attachment0~=a
					or (r.Attachment1 and not inModel(r.Attachment1,model)) then issue("coupler",path(model,o)) end
			end
			if extra(o) then table.insert(details,o) end
		elseif o:IsA("Weld") or o:IsA("ManualWeld") or o:IsA("WeldConstraint") then
			local a,b=o.Part0,o.Part1
			if a and b and o.Active then
				if extra(a) then links[a]=b end
				if extra(b) then links[b]=a end
			end
		elseif o:IsA("HingeConstraint") then
			n.hinges+=1
			local complete=inModel(o.Attachment0,model) and inModel(o.Attachment1,model)
			if not complete then n.broken+=1 end
			if o.ActuatorType==Enum.ActuatorType.Motor then
				n.motors+=1
				if not complete or not o.Enabled then issue("motor",path(model,o)) end
			end
		elseif o:IsA("Rotate") then
			n.axles+=1
		elseif o.Name=="VehicleSeat2 Configuration" and o:GetAttribute("MotorVariant") then
			n.controls+=1
			if not o:FindFirstChild("DriverSeat") or not inModel(o.DriverSeat.Value,model) then issue("motorSeat",path(model,o)) end
		end
	end

	local checked={}
	for _,p in details do
		local i=p:GetAttribute("RoadTestDetail") or 0
		local h=host(p,map)
		local function bad(code) issue(code,"#"..i.." "..path(model,p)) end
		if p.Name=="DetailMass" then
			n.proxies+=1
			if not p:IsA("Part") or p.Transparency~=1 or p.Massless or p.Mass<=0 or p.CastShadow then bad("ballast") end
		else
			n.meshes+=1
			local faces,count=p:GetAttribute("RailMeshFaces"),p:GetAttribute("RailMeshParts")
			if type(faces)~="number" or faces<=0 or faces%1~=0 or faces>15800
				or type(count)~="number" or count<1 or count%1~=0 then bad("meshMetadata") else n.faces+=faces end
			if not p:IsA("MeshPart") or not p.MeshId:match("%d+") or not p.Massless
				or p.RenderFidelity~=Enum.RenderFidelity.Automatic then bad("meshGeometry") end
		end
		if p.CanCollide or p.CanTouch or p.CanQuery then bad("contact") end
		if p.RootPriority~=-127 then bad("rootPriority") end
		if checked[i] then bad("duplicateDetail") end
		checked[i]=true
		local root=p.AssemblyRootPart
		if p.Anchored or (root and root.Anchored) then bad("anchoredDetail") end
		if not root or root==p or not inModel(root,model) then bad("detachedDetail") end
		if not h or not h:IsA("BasePart") or extra(h) or not inModel(h,model) then
			bad("missingHandle")
		else
			if h.AssemblyRootPart~=root then bad("wrongAssembly") end
			if not links[p] then bad("noActiveWeld")
			elseif links[p]~=h then bad("wrongWeld") end
			local previous=pre.details[i]
			if previous and previous.name==p.Name and previous.parent==path(model,p.Parent) and previous.offset then
				if not previous.handle or h:GetAttribute("RoadTestHandle")~=previous.handle then bad("changedHandle") end
				local delta=previous.offset:ToObjectSpace(h.CFrame:ToObjectSpace(p.CFrame))
				local _,angle=delta:ToAxisAngle()
				if delta.Position.Magnitude>.075 or math.abs(angle)>.005 then bad("movedDetail") end
			else bad("detailIdentity") end
		end
	end
	local function compare(k,want,got)
		if want~=got then issue(k,tostring(want).."->"..tostring(got)) end
	end
	compare("attachments",#pre.supports,verified)
	if verified>0 then row.supports=verified row.maxSupportDrift=err end
	local removed=pre.parts-n.parts
	if removed~=0 then
		row.removed=removed
		compare("startupRemovals",if pre.original then e[13] else 0,removed)
	end
	for i,info in pre.details do
		if not checked[i] then issue("missingDetail","#"..i.." "..info.parent.."."..info.name) end
	end
	compare("cabs",e[12],n.cab)
	compare("couplerCount",e[14],n.couplers)
	if n.untouchable>e[15] then compare("untouchable",e[15],n.untouchable) end
	if n.untouchable>0 then row.untouchable=n.untouchable end
	compare("details",#pre.details,#details)
	compare("seats",e[3],n.seats)
	compare("hinges",e[4],n.hinges)
	compare("motors",e[5],n.motors)
	compare("axles",e[6],n.axles)
	compare("markers",e[7],n.wheels)
	compare("roots",e[8],n.roots)
	compare("anchored",e[9],n.anchored)
	compare("incompleteHinges",e[10],n.broken)
	for _,key in {"cab","couplers","controls"} do compare(key,pre[key],n[key]) end
	if model:GetAttribute("RailMeshVersion")==1 and n.meshes==0 then issue("emptyMeshVersion",model.Name) end
	if n.meshes>0 and model:GetAttribute("RailMeshVersion")~=1 then issue("noMeshVersion",model.Name) end
	if not retirement.tracked(model) then issue("unregistered",model.Name) end
	row.parts=n.parts
	row.roots=n.roots
	row.meshes=n.meshes
	row.faces=n.faces
	row.proxies=n.proxies
	row.motors=n.motors
	row.couplers=n.couplers
	row.seats=n.seats
	row.cabs=n.cab
	row.controllers=n.controls
	row.mass=round(n.mass)
	row.speed=round(n.speed)
	if n.speed>20 then issue("runaway",row.speed.." studs/s") end
	if n.mass<=0 then issue("mass","No finite moving assembly mass") end
	if n.anchored>0 then row.anchored=n.anchored end
	if n.broken>0 then row.incomplete=n.broken end
end

local function record(row,code,detail)
	row.issues=row.issues or {}
	local count=row.issues[code]
	if count then count.n+=1 else row.issues[code]={n=1,first=tostring(detail):sub(1,260)} end
	row.pass=false
end

local function trial(n,id,baseline)
	local e=expected[n]
	local row={id=id,pass=true}
	local function issue(code,detail) record(row,code,detail) end
	local input,model,monitor,logging
	local frames={}
	local worst,slow=0,0
	local phase="catalog"
	local ok,err=pcall(function()
		local entry=refs[id]
		local source=if baseline then backup[id] else active[id]
		local folder=if baseline then originals else lib
		assert(source~=false,"Duplicate StockId")
		assert(source and source.Parent==folder and source:GetAttribute("StockId")==id,"Missing model")
		assert(source.Name==e[1],"Name changed to "..source.Name)
		assert(source:GetAttribute("StockBuild")==1 and source:GetAttribute("SharedStockBindings")==1,"Not built stock")
		assert(source:FindFirstChild("Track") and source.Track:IsA("StringValue") and source.Track.Value==e[2],"Expected track "..e[2])
		assert(entry and entry.count==e[11],"Expected "..e[11].." board links, got "..(entry and entry.count or 0))
		phase="berth"
		local sensor=berth(entry,source)
		local obstruction=clear(sensor,source)
		if obstruction then error(obstruction,0) end

		phase="preflight"
		input=assert(source:Clone(),"Cannot clone input")
		-- Factory otherwise writes the persistent RailStockMouse workspace flag.
		input:SetAttribute("UsesStockMouse",nil)
		local pre=setup(input,baseline,e)
		assert(os.clock()<cutoff,"Time budget reached before activation")
		phase="spawn"
		logging=log.MessageOut:Connect(function(message,kind)
			if kind~=Enum.MessageType.MessageError and not message:find("Infinite yield",1,true) then return end
			if message:find("Workspace."..e[1],1,true) or message:find("ServerScriptService.Stock",1,true) then
				issue("runtime",message)
			end
		end)
		monitor=run.Heartbeat:Connect(function(dt)
			local ms=dt*1000
			frames[#frames+1]=ms
			worst=math.max(worst,ms)
			if ms>32 then slow+=1 end
		end)
		local t=os.clock()
		local reason
		model,reason=factory.spawn(input,nil,function()
			if os.clock()>=cutoff then return "Activation deadline" end
			return clear(sensor,input)
		end)
		assert(model,reason or "Factory denied activation")
		row.spawnMs=round((os.clock()-t)*1000)
		phase="settle"
		task.wait(options.settle)
		monitor:Disconnect()
		table.sort(frames)
		row.frames=#frames
		row.p95Ms=round(frames[math.ceil(#frames*.95)] or 0)
		row.peakMs=round(worst)
		row.over32=slow
		assert(model:GetAttribute("StockId")==id and model:GetAttribute("SpawnedBy")==nil,"Unexpected stock identity or owner")
		phase="inspect"
		read(model,pre,e,row,issue)
	end)
	if monitor then monitor:Disconnect() end
	if logging then logging:Disconnect() end
	if not ok then issue(phase,err) end
	-- These are the only two objects the fixture owns. Never look up a train by name for disposal.
	local function dispose(obj)
		if not obj then return true end
		local done,reason=pcall(function() obj:Destroy() end)
		if not done then issue("cleanup",reason) end
		return done and obj.Parent==nil
	end
	local gone=dispose(model)
	local released=dispose(input)
	run.Heartbeat:Wait()
	run.Heartbeat:Wait()
	row.cleaned=gone and released and (not model or not retirement.tracked(model))
	if not row.cleaned then issue("cleanup","Copy or retirement registration remains") end
	return row
end

local function compare(row,old)
	row.original=old
	old.id=nil
	if not old.pass then record(row,"original","Original run also needs inspection") end
	if not (row.mass and old.mass and old.mass>0) then return end
	for _,k in {"cabs","controllers","couplers","motors","seats","roots","anchored","incomplete","untouchable"} do
		if old[k]~=row[k] then record(row,"original_"..k,tostring(old[k]).."->"..tostring(row[k])) end
	end
	row.delta={
		parts=row.parts-old.parts,
		massPct=math.round((row.mass-old.mass)*1e6/old.mass)/10000,
		spawnMs=round(row.spawnMs-old.spawnMs),
		peakMs=round(row.peakMs-old.peakMs),
		p95Ms=round(row.p95Ms-old.p95Ms),
	}
end

local selected={}
if options.only then
	assert(type(options.only)=="table" and #options.only>0,"Expected only={26,28,...}")
	for _,n in options.only do
		assert(type(n)=="number" and n%1==0 and n>=1 and n<=101,"Invalid subset ID")
		selected[n]=true
	end
end
local result={rows={},passed=0,failed=0,unlisted={},compared=0,cleaned=true,settle=options.settle}
for n=options.first,options.last do
	if options.only and not selected[n] then continue end
	if not expected[n] then table.insert(result.unlisted,n) continue end
	if not result.cleaned or #result.rows>=options.limit or os.clock()>cutoff-12 then
		result.nextFirst=n
		break
	end
	local id=string.format("stock-%03d",n)
	-- With full pairs, alternate order by StockId so one version does not
	-- always get a warmer cache. Stop if either copy fails to clean up.
	local priorFirst=options.compare=="always" and (n%2==0)~=options.reverse and backup[id]~=nil
	local original
	if priorFirst then
		original=trial(n,id,true)
		assert(original.cleaned,"Archived copy or retirement registration remains for "..id)
	end
	local row=trial(n,id,false)
	row.originalFirst=priorFirst
	table.insert(result.rows,row)
	result.cleaned=row.cleaned
	if original then
		result.compared+=1
		compare(row,original)
	elseif row.cleaned and (options.compare=="always" or (options.compare=="issues" and not row.pass)) then
		if backup[id]==nil then row.originalSkipped="unavailable"
		elseif os.clock()>cutoff-12 then row.originalSkipped="time"
		else
			local old=trial(n,id,true)
			result.compared+=1
			result.cleaned=old.cleaned
			compare(row,old)
		end
	end
	if row.pass then result.passed+=1 else result.failed+=1 end
end
result.seconds=round(os.clock()-start)
return game:GetService("HttpService"):JSONEncode(result)
