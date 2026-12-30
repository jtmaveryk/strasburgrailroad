-- Studio Play Solo server only. Begin with empty berths and no other players.
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsRunning())
assert(#game.Players:GetPlayers()<=1)
local ss=game.ServerScriptService
local stock=game.ServerStorage.RailroadStock
local fleet=require(ss.RailFleet)
local factory=require(ss.StockFactory)
local controls=require(ss.StockControls)
local templates,seen={},{}
for _,r in workspace.Spawners:GetDescendants() do
	if not r:IsA("ObjectValue") or r.Name~="Model" or not r.Value or r.Value.Parent~=stock or seen[r.Value] then continue end
	seen[r.Value]=true
	table.insert(templates,r.Value)
end
table.insert(templates,stock["765"])
table.sort(templates,function(a,b) return a:GetAttribute("StockId")<b:GetAttribute("StockId") end)
local report={errors={},ok=0,engines=0,cars=0,assets={},loose=0,crew=0}
local function check(template)
	local id=template:GetAttribute("StockId")
	local legacy=fleet.resolve(template,false)
	if id=="stock-765" then
		assert(legacy==nil and template:GetAttribute("RailDrive"),id)
	else
		assert(legacy and not legacy:GetAttribute("RailDrive"),id)
	end
	local source,convert=fleet.resolve(template,true)
	local m
	local ok,err=pcall(function()
		m=assert(factory.spawn(source,nil,nil,convert))
		task.wait(.13)
		assert(m.Parent==workspace and m:GetAttribute("RailDrive"))
		assert(m:GetAttribute("PhysicsMode")=="Rail Drive")
		assert(not m:GetAttribute("TrainDisplayName"):find("V2"),"mode label")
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
			assert(seat.NameOfTrain.Value==m:GetAttribute("TrainDisplayName"))
			report.engines+=1
			for _,k in {"WhistleAsset","BellAsset"} do
				local asset=seat:GetAttribute(k)
				if asset then report.assets[asset]=true end
			end
		else
			for _,unit in m:GetChildren() do
				if unit:IsA("Model") then
					assert(unit:HasTag("RailCoach") and unit.RailBody.Anchored and unit.RailBody:GetAttribute("RailSpeed")==0,"coach")
					report.cars+=1
				end
			end
		end
		local loose=0
		for _,o in m:GetDescendants() do
			if o:IsA("BasePart") and not o.Anchored and not (o.AssemblyRootPart and o.AssemblyRootPart.Anchored) then loose+=1 end
		end
		report.loose+=loose
		assert(loose==0,"loose parts "..loose)
	end)
	if m then m:Destroy() end
	if ok then report.ok+=1 else table.insert(report.errors,id.." "..tostring(err)) end
	task.wait()
end
for _,template in templates do check(template) end
report.remaining=#controls.directory()
return game.HttpService:JSONEncode(report)
