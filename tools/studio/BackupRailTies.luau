-- Run in Studio Edit once, before installing timber ties.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local storage=game:GetService("ServerStorage")
assert(not storage:FindFirstChild("RailTieBackup"))
local beds={}
for i,o in workspace:GetDescendants() do
 if i%10000==0 then task.wait() end
 if o:IsA("Texture") and o.Texture=="rbxassetid://5458809728" then
  local bed=o.Parent
  assert(bed.Name=="Ties" and bed:IsA("MeshPart") and bed.Anchored and bed.Archivable and o.Archivable)
  table.insert(beds,bed)
 end
end
assert(#beds==2145)
local root=Instance.new("Folder")
root.Name="RailTieBackup"
root:SetAttribute("PlaceVersion",game.PlaceVersion)
root:SetAttribute("Count",#beds)
root.Parent=storage
local group
for i,bed in beds do
 if i%250==1 then
  if group then group.Parent=root task.wait() end
  group=Instance.new("Folder")
  group.Name=string.format("Sections %04d-%04d",i,math.min(i+249,#beds))
 end
 local saved=bed:Clone()
 local link=Instance.new("ObjectValue")
 link.Name="OriginalBed"
 link.Value=bed
 link.Parent=saved
 saved.Parent=group
end
group.Parent=root
local checked=0
for _,o in root:GetDescendants() do
 if o:IsA("Texture") then
  local p=o.Parent
  local live=p.OriginalBed.Value
  assert(live and live.CFrame==p.CFrame and live.Size==p.Size and live:FindFirstChildOfClass("Texture").Texture==o.Texture)
  checked+=1
 end
end
assert(checked==#beds)
root:SetAttribute("Verified",true)
return checked
