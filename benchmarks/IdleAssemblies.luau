local run=game:GetService("RunService")
assert(run:IsServer() and run:IsRunning() and run:IsStudio() and game.PlaceId==5690559708)
local groups,roots={},{}
for _,group in workspace:GetChildren() do
	if group:GetAttribute("StockId") then continue end
	local function inspect(obj)
		if not obj:IsA("BasePart") or obj.Anchored then return end
		local root=obj.AssemblyRootPart or obj
		local row=groups[group]
		if not row then
			row={name=group.Name,parts=0,active=0,peak=0,spin=0,roots=0,unwelded=0,where=tostring(obj.Position)}
			groups[group]=row
		end
		row.parts+=1
		if not roots[root] then
			roots[root]=true
			row.roots+=1
			if #root:GetConnectedParts(true)==0 then row.unwelded+=1 end
			local speed=root.AssemblyLinearVelocity.Magnitude
			local spin=root.AssemblyAngularVelocity.Magnitude
			row.peak=math.max(row.peak,speed)
			row.spin=math.max(row.spin,spin)
			if speed>.5 or spin>.25 then row.active+=1 end
		end
	end
	inspect(group)
	for _,p in group:GetDescendants() do inspect(p) end
end
local rows={}
for _,row in groups do table.insert(rows,row) end
table.sort(rows,function(a,b) return a.parts>b.parts end)
return game.HttpService:JSONEncode({groups=rows, moving=game.Stats.MovingPrimitivesCount,physics=game.Stats.PhysicsStepTime*1000})
