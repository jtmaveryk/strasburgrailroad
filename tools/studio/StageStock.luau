assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local work=game.ServerStorage.FleetWork
local stock=game.ServerStorage.RailroadStock
local clone=work.Build:Clone()
local builder=require(clone)
local results,errors={},{}
local ids={}
for _,m in stock:GetChildren() do
	if not m:GetAttribute("StockBuild") and m:FindFirstChild("Track") then table.insert(ids,m:GetAttribute("StockId")) end
end
assert(#ids==83,"Expected the 83 original selectable models")
local function stage(template)
	local id=template:GetAttribute("StockId")
	local start=os.clock()
	-- A failed retry must leave a missing ID so ReplaceStock refuses the stage.
	for _,obj in work.Stage:GetChildren() do
		if obj:GetAttribute("StockId")==id then obj:Destroy() end
	end
	local c=template:Clone()
	local ok,data=pcall(builder.apply,c,1)
	if not ok then
		c:Destroy()
		errors[id]=template.Name..": "..tostring(data)
		return
	end
	c.Parent=work.Stage
	data.duration=os.clock()-start
	data.name=c.Name
	results[id]=data
	task.wait()
end
for _,id in ids do
	local template
	for _,lib in {work.Baseline,stock} do
		for _,m in lib:GetChildren() do
			if m.Name==id or m:GetAttribute("StockId")==id then template=m break end
		end
		if template then break end
	end
	stage(assert(template,id))
end
clone:Destroy()
return game.HttpService:JSONEncode({results,errors})
