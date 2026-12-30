-- Restore just the original textured ballast in Studio Edit.
-- Set APPLY to true to restore after reviewing the dry run. The backup stays in storage.
local APPLY=false
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local backup=game:GetService("ServerStorage").RailTieBackup
local root=workspace.RailTies
assert(not workspace:FindFirstChild("RailFinish"),"Run RestoreTrackFinish first to restore the previous physical ties and switch supports")
assert(backup:GetAttribute("Verified") and root:GetAttribute("sections")==backup:GetAttribute("Count"))
local beds,seen={},{}
for _,o in backup:GetDescendants() do
 if o.Name~="OriginalBed" then continue end
 local bed,saved=o.Value,o.Parent
 local texture=saved:FindFirstChildOfClass("Texture")
 assert(bed and bed:IsDescendantOf(workspace) and not seen[bed])
 assert(bed.Size==saved.Size and (bed.Position-saved.Position).Magnitude<.9)
 assert(bed.CFrame.Rotation:FuzzyEq(saved.CFrame.Rotation,.0001))
 assert(not bed:FindFirstChildOfClass("Texture") and texture.Texture=="rbxassetid://5458809728")
 seen[bed]=true
 table.insert(beds,{bed=bed,saved=saved,texture=texture})
end
assert(#beds==backup:GetAttribute("Count"))
local count,copies=0,0
for _,v in root:GetDescendants() do
 if v:IsA("Model") then continue end
 assert(v:IsA("BasePart") and v.Anchored and not v.CanCollide)
 if v.Name=="Ballast" then copies+=1 else
  assert(v:GetAttribute("TieCount"))
  count+=1
 end
end
assert(count==root:GetAttribute("solids") and copies==root:GetAttribute("visualBeds"))
if not APPLY then return string.format("Dry run passed for %d original beds and %d replacement solids",#beds,count) end
for i,item in beds do
 local bed,saved=item.bed,item.saved
 if bed.CFrame~=saved.CFrame then bed.CFrame=saved.CFrame end
 bed.Transparency=saved.Transparency
 item.texture:Clone().Parent=bed
 if i%250==0 then task.wait() end
end
root:Destroy()
return #beds
