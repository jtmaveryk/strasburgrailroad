-- Apply the softer railhead maps to the 6300 layout. Set RESTORE for the previous finish.
local RESTORE=false
assert(game.PlaceId==5690559708)
local changes={
 ["Rail steel"]={"Color","127287546362039","132118465664824",4954},
 ["Guard steel"]={"GuardColor","101972724124772","103982203164725",198},
}
local found={}
local records=game.ServerStorage.TrackMeshAssets
for _,spec in changes do
 if RESTORE then spec[2],spec[3]=spec[3],spec[2] end
 assert(records:GetAttribute(spec[1])=="rbxassetid://"..spec[2].."&version=1")
 found[spec]={}
end
for i,p in workspace:GetDescendants() do
 if i%10000==0 then task.wait() end
 local spec=changes[p.Name]
 if spec and p:IsA("SurfaceAppearance") then
  assert(p.ColorMap=="rbxassetid://"..spec[2] and p.Parent.MeshId=="rbxassetid://622973432")
  table.insert(found[spec],p)
 end
end
for spec,list in found do assert(#list==spec[4]) end
for spec,list in found do
 local uri="rbxassetid://"..spec[3]
 local map=Content.fromUri(uri)
 for i,p in list do
  p.ColorMapContent=map
  if i%400==0 then task.wait() end
 end
 records:SetAttribute(spec[1],uri.."&version=1")
 records:SetAttribute("V6300"..spec[1],"rbxassetid://"..(RESTORE and spec[3] or spec[2]).."&version=1")
end
return {running=#found[changes["Rail steel"]],guard=#found[changes["Guard steel"]]}
