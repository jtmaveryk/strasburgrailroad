-- Client-only still comparison helper for the inert PrepareRenderPairs clones.
-- Run "clear" before discarding them. Capture the Client viewport in Studio after each side.
local key,side="stock-049","A"
local shift=Vector3.zero
local zoom=1
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and run:IsRunning() and game.PlaceId==5690559708)
local cam=workspace.CurrentCamera
local markerName="RailBenchCatalogStill"
local test=cam:FindFirstChild("RailStill")
if test then
 assert(test:GetAttribute("StillTrial"))
 if test:GetAttribute("Active") then
  run:UnbindFromRenderStep(markerName)
  test:SetAttribute("Active",false)
 end
 local current=workspace:FindFirstChild("RailCatalogStill")
 if current then
  assert(current:GetAttribute("StillTrial") and current:GetAttribute("CheckParts"))
  current:Destroy()
 end
 if side=="clear" then
  cam.CFrame=test:GetAttribute("Frame")
  cam.Focus=test:GetAttribute("Aim")
  cam.FieldOfView=test:GetAttribute("Angle")
  cam.CameraType=Enum.CameraType[test:GetAttribute("Mode")]
  test:Destroy()
  return "clear"
 end
elseif side=="clear" then return "absent"
else
 assert(not workspace:FindFirstChild("RailCatalogStill"))
 test=Instance.new("Folder")
 test.Name="RailStill"
 test:SetAttribute("StillTrial",true)
 test:SetAttribute("Frame",cam.CFrame)
 test:SetAttribute("Aim",cam.Focus)
 test:SetAttribute("Angle",cam.FieldOfView)
 test:SetAttribute("Mode",cam.CameraType.Name)
 test.Parent=cam
end
local folder=assert(game.ReplicatedStorage:WaitForChild("RailRenderPairs",10))
assert(folder:GetAttribute("RenderTrial"))
local stop=os.clock()+35
while #folder:GetDescendants()~=folder:GetAttribute("CheckDescendants") and os.clock()<stop do task.wait(.15) end
assert(#folder:GetDescendants()==folder:GetAttribute("CheckDescendants"))
local center=Vector3.new(0,12000,0)
cam.CameraType=Enum.CameraType.Scriptable
cam.FieldOfView=48
local function field(m)
 local lo,hi=Vector3.one*1e6,-Vector3.one*1e6
 local count=0
 for _,p in m:GetDescendants() do
  if p:IsA("BasePart") then
   count+=1
   if p.Transparency>=1 then continue end
   local s=p.Size*.5
   local cf=p.CFrame
   local u,v,w=cf.XVector*s.X,cf.YVector*s.Y,cf.ZVector*s.Z
   local extent=u:Abs()+v:Abs()+w:Abs()
   lo=lo:Min(cf.Position-extent)
   hi=hi:Max(cf.Position+extent)
  end
 end
 assert(count==m:GetAttribute("CheckParts") and count>0,"Incomplete geometry")
 return (hi+lo)/2,hi-lo
end
local function framing(size)
 local side=if size.X>=size.Z then Vector3.new(.36,.23,1) else Vector3.new(1,.23,-.36)
 local axis=CFrame.lookAt(center+side.Unit,center)
 local tan=math.tan(math.rad(cam.FieldOfView/2))
 local aspect=cam.ViewportSize.X/cam.ViewportSize.Y
 local distance=0
 for i=-1,1,2 do for j=-1,1,2 do for k=-1,1,2 do
  local x=axis:VectorToObjectSpace(Vector3.new(i,j,k)*size*.5)
  distance=math.max(distance,x.Z+1.12*math.max(math.abs(x.X)/(aspect*tan),math.abs(x.Y)/tan))
 end end end
 assert(distance>2 and distance<1800,"Unexpected field")
 return CFrame.lookAt(center+side.Unit*distance,center),distance
end
local origin,size=field(folder[key.."A"])
local camera,distance=framing(size)
local model=folder[key..side]:Clone()
local count=0
for _,p in model:GetDescendants() do
 if p:IsA("BasePart") then
  count+=1
  assert(p.Anchored and not p.CanCollide and not p.CanTouch)
 end
end
assert(count==model:GetAttribute("CheckParts"))
model.Name="RailCatalogStill"
model:SetAttribute("StillTrial",true)
model:PivotTo(model:GetPivot()+center-origin)
game:GetService("ContentProvider"):PreloadAsync({model})
local target=CFrame.lookAt(center+shift+(camera.Position-center)/zoom,center+shift)
local look=CFrame.new(center+shift)
local function hold()
 if not test.Parent or not model.Parent or workspace.CurrentCamera~=cam then
  run:UnbindFromRenderStep(markerName)
  return
 end
 cam.CameraType=Enum.CameraType.Scriptable
 cam.FieldOfView=48
 cam.CFrame=target
 cam.Focus=look
end
model.Parent=workspace
test:SetAttribute("Active",true)
run:BindToRenderStep(markerName,Enum.RenderPriority.Last.Value+1,hold)
hold()
task.wait(1.2)
return game.HttpService:JSONEncode({id=key,side=side,parts=count,triangles=game.Stats.SceneTriangleCount,
 draw=game.Stats.SceneDrawcallCount,viewport=tostring(cam.ViewportSize),distance=distance/zoom,
 aim={look.Position.X,look.Position.Y,look.Position.Z},fov=cam.FieldOfView,
 pos={cam.CFrame.Position.X,cam.CFrame.Position.Y,cam.CFrame.Position.Z}})
