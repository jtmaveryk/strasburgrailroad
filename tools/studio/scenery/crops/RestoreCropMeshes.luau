return function()
local storage=game.ServerStorage
local count=0
for _,job in {{"TrackViewFields","Rail Mud Crops",true},{"TrackViewFields","Crossing Fields",false},{"WestCrossingBuilder","West Crossing Fields",false},{"YardCropBuilder","Yard to Station Fields",false}} do
local target=workspace:FindFirstChild(job[2]) or workspace
local rebuilt=require(storage[job[1]])(job[3])
rebuilt.Parent=nil
for _,m in rebuilt:GetChildren() do
local existing=target:FindFirstChild(m.Name)
assert(existing,m.Name)
for _,p in m:GetChildren() do
local part=existing[p.Name]
local size=part.Size
if not part:GetAttribute('FieldAssetURI') then part:ApplyMesh(p) end
part.Size=size
count+=1
end
end
rebuilt:Destroy()
end
return count
end