-- Studio Edit only. Return to the version 6289 track layout.
local APPLY=false
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local backup=game.ServerStorage.TrackPerformanceBackup
local original=backup.RailTies
local caps=backup["Running surfaces"]
local current=workspace.RailTies
local finish=workspace.RailFinish
assert(original:GetAttribute("solids")==6706 and current:GetAttribute("steelSurfaces")==4954)
assert(#finish:GetChildren()==1 and #finish["Stand ballast"]:GetChildren()==6)
local rails,guards={},{}
local count=0
for _,p in caps:GetDescendants() do
 if p.Name=="Worn steel" then count+=1 end
end
for i,o in workspace:GetDescendants() do
 if i%10000==0 then task.wait() end
 if o:IsA("SurfaceAppearance") and o.Name=="Guard steel" then
  assert(o.Parent.Name=="Check rail" or o.Parent.Name=="Check flare")
  assert(o.ColorMap==game.ServerStorage.TrackMeshAssets:GetAttribute("GuardColor"):match("rbxassetid://%d+") and backup:GetAttribute("GuardColor"))
  table.insert(guards,o)
 elseif o:IsA("SurfaceAppearance") and o.Name=="Rail steel" then
  assert(o.Parent.MeshId=="rbxassetid://622973432" and o.Parent:GetAttribute("BeforeTrackFinish"))
  assert(o.Parent.Color==Color3.new(1,1,1) and o.ColorMap==game.ServerStorage.TrackMeshAssets:GetAttribute("Color"):match("rbxassetid://%d+"))
  table.insert(rails,o)
 end
end
assert(count==4625 and #rails==4954 and backup:GetAttribute("RailColor") and backup:GetAttribute("BladeColor"))
assert(#guards==(current:GetAttribute("guardSurfaces") or 0))
if not APPLY then return {surfaces=#rails,guards=#guards,strips=count,restoreTies=original:GetAttribute("solids")} end
for _,o in guards do
 o.Parent.Color=backup:GetAttribute("GuardColor")
 o:Destroy()
end
for i,o in rails do
 local p=o.Parent
 p.Color=backup:GetAttribute(p.Name=="Blade" and "BladeColor" or "RailColor")
 o:Destroy()
 if i%300==0 then task.wait() end
end
current.Name="Optimized ties"
current.Parent=backup
original.Parent=workspace
for _,m in caps:GetChildren() do m.Parent=finish end
backup.Name="OptimizedTrackArchive"
return "Restored the previous ties and steel strips"
