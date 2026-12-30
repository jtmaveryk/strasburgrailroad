-- Reversible client-only decoration check. Two cameras at a fixed position.
local run=game:GetService("RunService")
assert(run:IsRunning() and run:IsStudio() and run:IsClient() and game.PlaceId==5690559708)
local terrain=workspace.Terrain
local initial=terrain.Decoration
local originalClock=game.Lighting.ClockTime
local r={initial=initial}
local camera=workspace.CurrentCamera
local start,focus,kind=camera.CFrame,camera.Focus,camera.CameraType
local p=game.Players.LocalPlayer
local root=p.Character.HumanoidRootPart
local cf,oldAnchor=root.CFrame,root.Anchored
local eye=Vector3.new(-949,11,68)
local function hold()
 camera.CameraType=Enum.CameraType.Scriptable
 root.Anchored=true
 p:RequestStreamAroundAsync(eye,8)
 root.CFrame=CFrame.new(eye-Vector3.yAxis*4)
 task.wait(1.5)
end
local stats=game.Stats
local function sample(enabled,dir)
 terrain.Decoration=enabled
 assert(terrain.Decoration==enabled)
 camera.CFrame=CFrame.lookAlong(eye,dir-Vector3.yAxis*.04)
 camera.Focus=CFrame.new(eye+dir*55)
 task.wait(.85)
 local tri,draw,gpu,cpu,dt={},{},{},{},{}
 for i=1,80 do
  dt[i]=run.RenderStepped:Wait()*1000
  tri[i]=stats.SceneTriangleCount draw[i]=stats.SceneDrawcallCount
  gpu[i]=stats.RenderGPUFrameTime*1000 cpu[i]=stats.RenderCPUFrameTime*1000
 end
 local row={grass=enabled,dir=tostring(dir),time=game.Lighting.ClockTime}
 for key,values in {tri=tri,draw=draw,gpu=gpu,cpu=cpu,dt=dt} do table.sort(values) row[key]=values[40] end
 local phases=game:GetService("SceneAnalysisService"):GetTriangleCompositionAsync()
 for _,cat in phases.Children do if cat.Name=="Grass" then row.pass=cat.Sizes.Triangles end end
 table.insert(r.samples,row)
end
local ok,err=pcall(function()
 hold()
 r.samples={}
 for _,dir in {Vector3.zAxis,Vector3.xAxis} do
  for _,enabled in {initial,not initial,initial} do sample(enabled,dir) end
 end
end)
if terrain.Decoration~=initial then terrain.Decoration=initial end
root.CFrame=cf root.Anchored=oldAnchor
camera.CFrame=start camera.Focus=focus camera.CameraType=kind
r.restored=terrain.Decoration==initial
if not ok then r.failure=tostring(err) end
return game.HttpService:JSONEncode(r)
