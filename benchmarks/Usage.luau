local service=game:GetService("SceneAnalysisService")
local data={stats={},memory={}}
for _,kind in Enum.DeveloperMemoryTag:GetEnumItems() do
	local ok,value=pcall(function() return game.Stats:GetMemoryUsageMbForTag(kind) end)
	if ok then data.memory[kind.Name]=value end
end
for _,kind in {"ScriptMemory","AudioMemory","AnimationMemory","InstanceComposition","UnparentedInstances"} do
	local ok,res=pcall(function() return service["Get"..kind.."Async"](service) end)
	if ok then
		local obj={size=res.Size,sizes=res.Sizes}
		local categories={}
		for _,v in res.Children or {} do
			if #categories<22 then table.insert(categories,{v.Name,v.Size or 0}) end
		end
		obj.categories=categories
		data.stats[kind]=obj
	else data.stats[kind]=tostring(res) end
end
data.process=game.Stats:GetTotalMemoryUsageMb()
return game.HttpService:JSONEncode(data)
