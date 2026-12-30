local rs=game:GetService("RunService")
assert(rs:IsClient() and rs:IsRunning() and rs:IsStudio())
local camera=workspace.CurrentCamera
local player=game.Players.LocalPlayer
local root=player.Character.HumanoidRootPart
local cf,focus,ct,start,anchored=camera.CFrame,camera.Focus,camera.CameraType,root.CFrame,root.Anchored
local result,changes={},{}
local function restore()
 for part,opacity in changes do
  if part.Parent then part.LocalTransparencyModifier=opacity end
 end
 table.clear(changes)
end
local function note(k,parts)
 local before={}
 for _,part in parts do
  changes[part]=part.LocalTransparencyModifier
  part.LocalTransparencyModifier=1
 end
 task.wait(.65)
 local tri,draw,gpu,cpu={},{},{},{}
 for i=1,30 do
  rs.RenderStepped:Wait()
  tri[i]=game.Stats.SceneTriangleCount draw[i]=game.Stats.SceneDrawcallCount gpu[i]=game.Stats.RenderGPUFrameTime*1000 cpu[i]=game.Stats.RenderCPUFrameTime*1000
 end
 local function med(t) table.sort(t) return t[15] end
 result[k]={#parts,med(tri),med(draw),med(gpu),med(cpu)}
 restore()
end
local ok,err=pcall(function()
 camera.CameraType=Enum.CameraType.Scriptable
 local eye=Vector3.new(-726,15,-73)
 root.Anchored=true
 root.CFrame=CFrame.new(eye-4*Vector3.yAxis)
 camera.CFrame=CFrame.lookAlong(eye,Vector3.xAxis-Vector3.yAxis*.04)
 camera.Focus=CFrame.new(eye+Vector3.xAxis*55)
 if workspace.StreamingEnabled then player:RequestStreamAroundAsync(eye,6) end
 task.wait(2)
 local groups={yard={},trees={},grassProps={},decor={},lights={}}
 for _,p in workspace:GetDescendants() do
  if not p:IsA("BasePart") or not p.Anchored then continue end
  local kind
  local m=p.Parent
  local terrain=p:IsA("MeshPart") and p.MeshId
  if (terrain=="rbxassetid://622973432" or terrain=="rbxassetid://869752370") and
   (p:IsDescendantOf(workspace.Track) or p:IsDescendantOf(workspace["Cagney Track"]) or (p:IsDescendantOf(workspace.Scenery) and m.Name=="Track")) then
   kind="yard"
  elseif (terrain=="rbxassetid://682945142" or terrain=="rbxassetid://682946819") and p:IsDescendantOf(workspace.Scenery) then
   kind="trees"
  elseif p:IsDescendantOf(workspace.Scenery) and (terrain=="rbxassetid://5547037928" or terrain=="rbxassetid://6375188276" or terrain=="rbxassetid://5547038790" or terrain=="rbxassetid://742756209" or terrain=="rbxassetid://83732306783693") then
   kind="grassProps"
  elseif p:IsDescendantOf(workspace["Iron Fences"]) or p:IsDescendantOf(workspace.Roads) or p:IsDescendantOf(workspace.Switches) or p:IsDescendantOf(workspace["Sign Post"]) then kind="decor"
  elseif p:IsDescendantOf(workspace["Station Light"]) or p:IsDescendantOf(workspace.Lights) then kind="lights" end
  if kind then table.insert(groups[kind],p) end
 end
 note("full",{})
 for key,parts in groups do note(key,parts) end
 note("fullEnd",{})
end)
restore()
camera.CFrame=cf camera.Focus=focus camera.CameraType=ct
root.CFrame=start root.Anchored=anchored
assert(ok,err)
return game.HttpService:JSONEncode(result)
