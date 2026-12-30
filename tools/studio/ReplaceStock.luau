assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local out={}
local function note(key,n) out[key]=(out[key] or 0)+(n or 1) end
local sw=game.ServerStorage.FleetWork
local lib=game.ServerStorage.RailroadStock
assert(#sw.Stage:GetChildren()==83,"Validate all 83 selectable copies before switching")
local before, archive, replacements, look = {},{},{},{}
local boards=workspace.Spawners
for _,m in sw.Baseline:GetChildren() do archive[m:GetAttribute("StockId")]=m end
for _,m in lib:GetChildren() do
	local id=m:GetAttribute("StockId")
	assert(id and not before[id]) before[id]=m
end
for _,m in sw.Stage:GetChildren() do
	local id=m:GetAttribute("StockId")
	local prev=before[id]
	assert(prev and m:GetAttribute("StockBuild")==1 and m.Name==prev.Name)
	assert((archive[id]~=nil)==(prev:GetAttribute("StockBuild")==1))
	assert(not replacements[prev])
	replacements[prev]=m
end
local refs={}
for _,o in boards:GetDescendants() do
	if o:IsA("ObjectValue") and o.Name=="Model" and o.Value then
		local id=o:GetAttribute("StockId")
		assert(id and before[id]==o.Value,"source mismatch "..o:GetFullName())
		table.insert(refs,o)
	end
end
assert(#refs==86 and #lib:GetChildren()==101)
local keep={}
for _,ref in refs do keep[ref.Value]=true end
for prev,m in replacements do
	if not keep[prev] then
		assert(m.Parent==sw.Stage)
		m:Destroy()
		note("unlistedSkipped")
		continue
	end
	local id=m:GetAttribute("StockId")
	if archive[id] then prev.Parent=nil else prev.Parent=sw.Baseline end
	m.Parent=lib
	for _,o in refs do
		if o:GetAttribute("StockId")==id then o.Value=m note("rewired") end
	end
	if archive[id] then prev:Destroy() end
	note("replaced")
	if out.replaced%4==0 then task.wait() end
end
for _,o in refs do assert(o.Value.Parent==lib and o.Value:GetAttribute("StockId")==o:GetAttribute("StockId")) end
note("originals",#sw.Baseline:GetChildren())
return game.HttpService:JSONEncode(out)
