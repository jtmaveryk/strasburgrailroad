assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local records=game.ServerStorage.TrackMeshAssets
local guards={}
for _,p in workspace.Switches:GetDescendants() do
 if p:IsA("MeshPart") and (p.Name=="Check rail" or p.Name=="Check flare") then
  assert(p.MeshId=="rbxassetid://622973432" and p.Color:ToHex()=="3c3734" and not p:FindFirstChildOfClass("SurfaceAppearance"))
  table.insert(guards,p)
 end
end
assert(#guards==198)
local sa=Instance.new("SurfaceAppearance")
sa.Name="Guard steel"
for _,key in {"Color","Roughness","Metalness"} do
 local attr=if key=="Metalness" then key else "Guard"..key
 sa[key.."MapContent"]=Content.fromUri(records:GetAttribute(attr):match("rbxassetid://%d+"))
end
game.ServerStorage.TrackPerformanceBackup:SetAttribute("GuardColor",guards[1].Color)
for _,p in guards do
 p.Color=Color3.new(1,1,1)
 sa:Clone().Parent=p
end
sa:Destroy()
workspace.RailTies:SetAttribute("guardSurfaces",#guards)
return #guards
