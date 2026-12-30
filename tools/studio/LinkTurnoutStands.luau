-- Match each button to its own stand, including the two stands grouped
-- together in the yard. Only the noncolliding handle and targets rotate.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local list,used={},{}
for _,m in game.CollectionService:GetTagged("RemoteTurnout") do
	local b=m:FindFirstChild("Button") or m.Show
	local base,dist=nil,8
	for _,v in workspace:GetPartBoundsInBox(b.CFrame,Vector3.new(10,22,10)) do
		if v:IsA("MeshPart") and v.MeshId:find("460857783") and (v.Position-b.Position).Magnitude<dist then
			base=v
			dist=(v.Position-b.Position).Magnitude
		end
	end
	assert(base and not used[base] and not m:FindFirstChild("StandTargets"))
	used[base]=true
	local folder=Instance.new("Folder")
	folder.Name="StandTargets"
	folder:SetAttribute("Spindle",base.Position)
	for _,v in base.Parent:GetChildren() do
		if v:IsA("MeshPart") and (v.Position-base.Position).Magnitude<10 and
			(v.Name=="2" or v.Name=="4" or v.MeshId:find("443070194")) then
			assert(v.Anchored and not v.CanCollide and not used[v])
			used[v]=true
			local ref=Instance.new("ObjectValue")
			ref.Name=if v.Name=="4" then "Handle" else "Target"
			ref.Value=v
			ref:SetAttribute("Home",v.CFrame)
			ref.Parent=folder
		end
	end
	assert(#folder:GetChildren()>=2)
	table.insert(list,{m,folder})
end
assert(#list==31)
local count=0
for _,pair in list do
	pair[1].ModelStreamingMode=Enum.ModelStreamingMode.Atomic
	pair[2].Parent=pair[1]
	count+=#pair[2]:GetChildren()
end
return count
