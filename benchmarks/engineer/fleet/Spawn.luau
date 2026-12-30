local rs=game:GetService("RunService")
assert(rs:IsStudio() and rs:IsRunning() and rs:IsServer() and game.PlaceId==5690559708)
local players=game.Players:GetPlayers()
assert(#players==1,"single player required")
local ss=game.ServerScriptService
local fleet=require(ss.RailFleet)
local profiles=require(ss.RailProfiles)
local factory=require(ss.StockFactory)
local stock=game.ServerStorage.RailroadStock
local function json(x) return game.HttpService:JSONEncode(x) end
local list,locos,sets={},{},{}
for _,ref in workspace.Spawners:GetDescendants() do
	if not ref:IsA("ObjectValue") or ref.Name~="Model" or not ref.Value or ref.Value.Parent~=stock then continue end
	local id=ref.Value:GetAttribute("StockId")
	if list[id] or id=="stock-103" or id=="stock-765" then continue end
	if ref.Value:FindFirstChild("Drive",true) then
		if not profiles[id] or not profiles[id].weight then continue end
		table.insert(locos,id)
	else
		table.insert(sets,id)
	end
	list[id]=ref.Value
end
table.sort(locos)
table.sort(sets)
assert(#locos==60 and #sets==14,"unexpected roster "..#locos.."/"..#sets)
for _,m in workspace:GetChildren() do assert(not m:GetAttribute("StockId"),m.Name) end
local controls=require(ss.StockControls)
local report={errors={},ok=0,engines=0,cars=0,assets={},loose=0,crew=0,sets={},devices={},ports={},cabViews=0,probes=0,replaced=0,boxes=0,names={},remoteNames=0}
local function check(id)
	local template=list[id]
	local legacy=fleet.resolve(template,false)
	assert(legacy and not legacy:GetAttribute("RailDrive"),id)
	local source,convert=fleet.resolve(template,true)
	local m
	local ok,err=pcall(function()
		m=assert(factory.spawn(source,nil,nil,convert))
		task.wait(.13)
		assert(m.Parent==workspace and m:GetAttribute("RailDrive"))
		assert(m:GetAttribute("PhysicsMode")=="Rail Drive")
		local label=m:GetAttribute("TrainDisplayName")
		assert(label and label~="" and not label:find("V2") and not label:find("Rail Drive",1,true),"mode label")
		report.names[id]=label
		local seat=m:FindFirstChild("Drive",true)
		if seat then
			assert(seat:GetAttribute("RailSpeed")==0 and m.RailEngine:GetAttribute("Odometer"),"missing drive")
			assert(controls.resolve(m:GetAttribute("TrainId"))==m,"seat registration")
			assert(seat.AssemblyRootPart==m.RailEngine,"seat root")
			local crew=seat.Parent:FindFirstChild("FiremanSeat")
			if crew then
				assert(crew.AssemblyRootPart==m.RailEngine,"crew root")
				report.crew+=1
			end
			assert(seat.NameOfTrain.Value==label and seat:GetAttribute("CabRailroad")==label,"cab display")
			assert(seat:GetAttribute("PhysicsMode")=="Rail Drive","missing mode")
			local found=0
			for _,entry in controls.directory() do
				if entry.id==m:GetAttribute("TrainId") then
					assert(entry.name==label,"remote list label")
					found+=1
				end
			end
			assert(found==1,"remote list entry")
			report.remoteNames+=1
			local spec=profiles[id]
			local plates={["stock-059"]={"RDG 1187","1187"},["stock-073"]={"CN 7312","7312"},["stock-027"]={'PRR 1223 "Hello Dolly"',"1223"}}
			if plates[id] then
				assert(seat:GetAttribute("CabNameplate")=="Nº "..plates[id][2],"number plate")
				assert(seat.NameOfTrain.Value==plates[id][1],"cab name")
				assert(m.Name==template.Name and not legacy:GetAttribute("RailDisplayName"),"changed storage identity")
			end
			assert(not seat.NameOfTrain.Value:find("  "),"double space")
			assert(seat:GetAttribute("Calibrated") and m:GetAttribute("EngineWeightLb")==spec.weight and m:GetAttribute("LightEngineMPH")==spec.limit,"profile")
			assert(m:GetAttribute("TractiveEffort")==spec.pull and m:GetAttribute("WorkingPSI")==spec.psi and m:GetAttribute("Horsepower")==spec.hp,"rating")
			assert(not not crew==spec.crew,"crew")
			local function sight(chair,sign)
				assert(chair.CanTouch and not chair.Disabled,"unavailable seat")
				local eye=chair:GetAttribute("CabEye")
				local yaw=chair:GetAttribute("CabYaw")
				local pitch=chair:GetAttribute("CabPitch")
				assert(eye and eye.Magnitude>2 and eye.Magnitude<5 and yaw and pitch,"view origin")
				local cam=chair.CFrame*CFrame.new(eye)*CFrame.Angles(0,yaw,0)*CFrame.Angles(pitch,0,0)
				local relative=m.RailEngine.CFrame:ToObjectSpace(cam)
				assert(relative.Z*sign>1 and relative.LookVector.X>.99 and relative.LookVector.Y<0,"forward window")
				local mount=m.RailEngine.CFrame:ToObjectSpace(chair.CFrame)
				if spec.family=="E-10-a" then assert(mount.Z*sign<=4.651,"Mogul seat clearance") end
				if spec.family=="A4b" then assert(mount.Z<4.21 and mount.LookVector.Z<-.30,"Camelback seat") end
				report.cabViews+=1
			end
			sight(seat,1)
			if crew then
				sight(crew,-1)
				assert(math.abs(crew.Position.Y+crew.Size.Y*.5-seat.Position.Y-seat.Size.Y*.5)<.01,"crew height")
			end
			assert(seat:GetAttribute("WhistleAsset"),"whistle")
			assert((seat:GetAttribute("RequiresHelper")==true)==(spec.replica==true),"traction")
			local motion={}
			for _,o in m:GetDescendants() do
				if o:IsA("Seat") or o:IsA("VehicleSeat") then
					if o.Name=="GOING" or o.Name=="Sounds" or o.Name=="Truck Sounds" or o.Name=="Chuffing" or o.Name=="Clanking" then
						assert(o.Disabled and not o.CanTouch,"active probe "..o.Name)
						report.probes+=1
					elseif crew and o~=crew and (crew.Position-o.Position).Magnitude<1.6 then
						assert(o.Disabled and not o.CanTouch,"overlapping seats")
						assert(math.abs(crew.Position.Y+crew.Size.Y*.5-o.Position.Y-o.Size.Y*.5)<.01,"unsupported fireman")
						report.replaced+=1
					end
				elseif o.Name=="SeatBox" and o:IsA("BasePart") then
					assert(o.AssemblyRootPart==m.RailEngine,"loose seat support")
					report.boxes+=1
				elseif o:IsA("Motor6D") then
					assert(o.Part0 and o.Part1 and o.Part0.AssemblyRootPart==o.Part1.AssemblyRootPart,"orphan "..o.Name)
					motion[o.Name]=(motion[o.Name] or 0)+1
				end
			end
			assert(motion.Driver==m:GetAttribute("PoweredAxles"),"driver count")
			report.devices[id]=motion
			report.engines+=1
			for _,k in {"WhistleAsset","BellAsset"} do
				local asset=seat:GetAttribute(k)
				if asset then report.assets[asset]=true end
			end
		else
			local units=0
			for _,unit in m:GetChildren() do
				if unit:IsA("Model") then
					assert(unit:HasTag("RailCoach") and unit.RailBody.Anchored and unit.RailBody:GetAttribute("RailSpeed")==0,"coach")
					report.cars+=1 units+=1
				end
			end
			report.sets[id]=units
		end
		local loose=0
		local castings,stove,ports=0,0,0
		for _,o in m:GetDescendants() do
			if o:IsA("BasePart") and o.Name=="Connect" then
				local ropes,ends=0,0
				for _,v in o:GetChildren() do
					if v:IsA("RopeConstraint") then
						ropes+=1
						assert(v.Name=="RopeConstraint" and v.Attachment0==o.Attachment and v.Attachment1,"bad coupler reference")
					elseif v:IsA("Attachment") and v.Name=="Attachment" then
						ends+=1
					end
				end
				assert(ropes==1 and ends==1,"ambiguous coupler")
				ports+=1
			elseif o:IsA("ParticleEmitter") then
				assert(not o.Texture:match("5681013209$"),"archived smoke")
				if o.Parent.Name=="fn2" and id=="stock-004" and o.Enabled and not o.LockedToPart then stove+=1 end
				if seat then assert(not o.Enabled and o.Parent.Name~="Whistle Emitter","extra emitted steam") end
			elseif o:IsA("MeshPart") then
				assert(not o.MeshId:match("7132769403$"),"archived casting")
				if o.MeshId:match("126147488433201$") or o.MeshId:match("128521249709206$") then
					assert(o.Transparency<.98,"invisible castings")
					castings+=1
				end
			elseif o:IsA("Decal") then
				for _,asset in {"24295218","283361523","5764369133","416350030"} do
					assert(not o.Texture:match(asset.."$"),"stale decal "..o:GetFullName())
				end
			elseif o:IsA("Sound") and seat and o.SoundId~="" then
				assert(not o.Playing,"cold idle loop "..o:GetFullName())
			elseif o.Name=="CylinderRelief" then
				error("duplicate cylinder relief")
			end
			if o:IsA("BasePart") and not o.Anchored and not (o.AssemblyRootPart and o.AssemblyRootPart.Anchored) then loose+=1 end
		end
		if id=="stock-004" then assert(stove==2,"stove vents") end
		if id=="stock-059" or id=="stock-066" then assert(castings==1,"missing relief castings on cylinder block") end
		assert(ports==(if seat then 2 else report.sets[id]*2),"wrong number of coupling points "..ports)
		report.ports[id]=ports
		report.loose+=loose
		assert(loose==0,"loose parts "..loose)
	end)
	if m then m:Destroy() end
	if ok then report.ok+=1 else table.insert(report.errors,id.." "..tostring(err)) end
	task.wait()
end
for _,id in locos do check(id) end
for _,id in sets do check(id) end
task.wait(.2)
report.remaining=#controls.directory()
return json(report)
