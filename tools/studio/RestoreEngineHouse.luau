-- Edit only. Restore the original geometry and scripts before another retrofit.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local house=workspace.EngineHouse
local archive=game.ServerStorage.EngineHouseOriginal
local rise=archive:GetAttribute("Lift")
assert((house:GetAttribute("Revision")==1 or house:GetAttribute("Revision")==2 or house:GetAttribute("Revision")==3 or house:GetAttribute("Revision")==4 or house:GetAttribute("Revision")==5 or house:GetAttribute("Revision")==6) and rise==6.5)
local count={OriginalParent=0,Raised=0,Post=0,AisleProp=0}
for _,v in archive:GetChildren() do
	if count[v.Name] then
		assert(v.Value and v.Value:IsDescendantOf(game),"Missing reference "..v.Name)
		count[v.Name]+=1
		if v.Name=="OriginalParent" then assert(v.Source.Value.Parent==archive) end
	end
end
assert(count.OriginalParent==27 and count.Raised==110 and count.Post==4 and count.AisleProp==5,"Incomplete archive")
if archive:FindFirstChild("EastApron") then
	for _,ref in archive.EastApron:GetChildren() do
		local original=ref:GetAttribute("Original")
		if ref.Value and ref.Value:GetPivot():FuzzyEq(original+Vector3.xAxis*ref:GetAttribute("Shift"),.01) then
			ref.Value:PivotTo(original)
		end
	end
end
if archive:FindFirstChild("Finishes") then
	for _,ref in archive.Finishes:GetChildren() do
		local p=ref.Value
		if p then
			p.Color=ref:GetAttribute("Color")
			if p:IsA("UnionOperation") then p.UsePartColor=ref:GetAttribute("Solid") end
		end
	end
end
for _,name in {"RetiredGlazing","RetiredRoof"} do
	local folder=archive:FindFirstChild(name)
	if folder then
		for _,p in folder:GetChildren() do p.Parent=workspace["Man Made Objects"] end
	end
end
for _,v in archive:GetChildren() do
	if v.Name=="OriginalParent" then
		v.Source.Value.Parent=v.Value
	elseif v.Name=="Raised" then
		v.Value:PivotTo(v.Value:GetPivot()-Vector3.yAxis*rise)
	elseif v.Name=="Post" then
		v.Value.Size-=Vector3.yAxis*rise
		v.Value.Position-=Vector3.yAxis*(rise/2)
	elseif v.Name=="AisleProp" then
		v.Value:PivotTo(v:GetAttribute("Original"))
	end
end
for _,name in {"EngineHouseService","EngineHouseDoors"} do
	local scriptObject=game.ServerScriptService:FindFirstChild(name)
	if scriptObject then scriptObject:Destroy() end
end
house:Destroy()
archive:Destroy()
