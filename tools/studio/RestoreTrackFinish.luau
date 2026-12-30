-- Restore version 6286's physical tie layout before using RestoreRailTies.
local APPLY=false
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local ss=game:GetService("ServerStorage")
local backup=ss.TrackFinishBackup
local old=backup.RailTies
local current=workspace.RailTies
assert(not current:GetAttribute("steelSurfaces"),"Run RestoreOptimizedTrack first")
local finish=workspace.RailFinish
local changes=game:GetService("HttpService"):JSONDecode(backup.SwitchGround.Value)
local terrain=workspace.Terrain
local stands,colors={},{}
for _,p in workspace:GetDescendants() do
 if p:GetAttribute("BeforeTrackFinish") then table.insert(colors,p) end
 if p:GetAttribute("OriginalSwitchSupport") then table.insert(stands,p) end
end
assert(#stands==32 and old:GetAttribute("solids")==6627 and current:GetAttribute("standTies")==64)
assert(#colors==7562 and #changes==53)
assert(#current["Switch stand timbers"]:GetChildren()==64)
local n=0
for _,p in finish:GetDescendants() do
 if p:IsA("BasePart") then
  assert(p.Anchored and not p.CanQuery and not p.CanTouch and not p.CanCollide)
  n+=1
 end
end
assert(n==current:GetAttribute("heads")+6)
local function region(c)
 local p=Vector3.new(c[1],c[2],c[3])
 local v=Vector3.one*2
 return Region3.new(p-v,p+v)
end
for _,c in changes do
 local m,o=terrain:ReadVoxels(region(c),4)
 assert(math.abs(o[1][1][1]-c[6])<.01 and m[1][1][1].Name==c[4],"Terrain changed since switch grading")
end
if not APPLY then return {colorChanges=#colors,stands=#stands,terrainCells=#changes,finishParts=n} end
for i,p in colors do
 p.Color=p:GetAttribute("BeforeTrackFinish")
 p:SetAttribute("BeforeTrackFinish",nil)
 if i%500==0 then task.wait() end
end
for _,s in stands do
 s.Transparency=0
 s:SetAttribute("OriginalSwitchSupport",nil)
end
for _,c in changes do
 terrain:WriteVoxels(region(c),4,{{{Enum.Material[c[4]]}}},{{{c[5]}}})
end
current.Name="Weathered ties"
current.Parent=backup
finish.Parent=backup
old.Parent=workspace
return "Restored original timber layout"
