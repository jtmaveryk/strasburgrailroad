-- Play client on a private disposable copy, with the same list of keys in
-- PrepareRenderPairs. This checks image detail by projected size. Keep all
-- source geometry, decals and the original texture colors on the test model.
local keys={29,26,56,42,41,90}
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and run:IsRunning() and game.PlaceId==5690559708)
local rep=game.ReplicatedStorage
local folder=assert(rep:WaitForChild("RailRenderPairs",10))
local stop=os.clock()+40
while #folder:GetDescendants()~=folder:GetAttribute("CheckDescendants") and os.clock()<stop do task.wait(.2) end
assert(folder:GetAttribute("RenderTrial") and #keys*2==#folder:GetChildren(),"Missing model pairs")
local stats=game:GetService("Stats")
local provider=game:GetService("ContentProvider")
local cam=workspace.CurrentCamera
local old,focus,mode,fov=cam.CFrame,cam.Focus,cam.CameraType,cam.FieldOfView
local result={rows={},viewport=tostring(cam.ViewportSize),quality=tostring(settings().Rendering.QualityLevel),
 clock=game.Lighting.ClockTime,fov=48}
local center=Vector3.new(0,12000,0)
local active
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
local function take(sec)
 local ms,cpu,gpu,draw,tri={},{},{},{},{}
 local elapsed=0
 run.RenderStepped:Wait()
 repeat
  local dt=run.RenderStepped:Wait()
  elapsed+=dt
  ms[#ms+1]=dt*1000
  draw[#draw+1]=stats.SceneDrawcallCount
  tri[#tri+1]=stats.SceneTriangleCount
  cpu[#cpu+1]=stats.RenderCPUFrameTime*1000
  gpu[#gpu+1]=stats.RenderGPUFrameTime*1000
 until elapsed>=sec
 local function pct(t,p)
  table.sort(t)
  return t[math.ceil(#t*p)]
 end
 local function round(x) return math.round(x*1000)/1000 end
 return {draw=pct(draw,.5),tri=pct(tri,.5),triP10=pct(tri,.1),triP90=pct(tri,.9),frames=#ms,
  ms=round(pct(ms,.5)),p95=round(pct(ms,.95)),fps=round(#ms/elapsed),cpu=round(pct(cpu,.5)),gpu=round(pct(gpu,.5))}
end
local detailAssets = {
 ["rbxassetid://319943116"] = true,
 ["rbxassetid://10371675"] = true,
 ["rbxassetid://321649430"] = true,
}
local function measure(face,p)
 local s=p.Size
 local n=Vector3.FromNormalId(face):Abs()
 local xyz=(Vector3.one-n)*s
 local longest=math.max(xyz.X,xyz.Y,xyz.Z)
 local shortest=xyz.X+xyz.Y+xyz.Z-longest
 return longest,shortest
end
local function finishAllowed(v)
 if not v:IsA("Texture") or not detailAssets[v.Texture] or v.Transparency<.74 or v.Transparency>=1 then return false end
 local p=v.Parent
 if not p or not p:IsA("BasePart") or p.Transparency~=0 or p.Material==Enum.Material.Glass or p.Material==Enum.Material.Neon then return false end
 local major,minor=measure(v.Face,p)
 return major<=15 and minor<=5
end
local function fadeAmount(v,eye,focal)
 local p=v.Parent
 local major,minor=measure(v.Face,p)
 local limit=math.max(200,major*28,minor*100)*focal
 local ratio=(eye-p.Position).Magnitude/limit
 return math.clamp(math.floor((ratio-1)*16+.5),0,4)*.25
end
local function metrics(seconds,empty)
 task.wait(.58)
 local got=take(seconds)
 if got.triP90-got.triP10>math.max(80,got.tri*.001) then task.wait(.7) got=take(seconds) end
 got.netTri=got.tri-empty.tri
 got.netDraw=got.draw-empty.draw
 return got
end
local ok,err=pcall(function()
 cam.CameraType=Enum.CameraType.Scriptable
 cam.FieldOfView=result.fov
 for _,n in keys do
  local id=string.format("stock-%03d",n)
  local a,b=folder[id.."A"],folder[id.."B"]
  local origin,size=field(a)
  field(b)
  cam.FieldOfView=result.fov
  local camera,distance=framing(size)
  local row={id=id,samples={},eligible=0}
  local clone=b:Clone()
  active=clone
  clone:PivotTo(clone:GetPivot()+center-origin)
  local layers={}
  for _,v in clone:GetDescendants() do
   if finishAllowed(v) then
    assert(v.LocalTransparencyModifier==0)
    table.insert(layers,v)
   end
  end
  row.eligible=#layers
  row.failed={}
  provider:PreloadAsync({clone},function(asset,status)
   if status~=Enum.AssetFetchStatus.Success then table.insert(row.failed,asset) end
  end)
  task.wait(.2)
  for _,mode in {"framed","yard","close"} do
   cam.FieldOfView=if mode=="framed" then 48 else 70
   local away=if mode=="framed" then distance elseif mode=="yard" then 800 else 65
   cam.CFrame=CFrame.lookAt(center-camera.LookVector*away,center)
   cam.Focus=CFrame.new(center)
   task.wait(.5)
   local empty=take(.32)
   assert(empty.tri<20000,"Stale background")
   clone.Parent=workspace
   local d={mode=mode,range=away,blank=empty,dropped=0,blended=0,active=0,near=0,
    focal=cam.ViewportSize.Y/764*math.tan(math.rad(35))/math.tan(math.rad(cam.FieldOfView*.5))}
   task.wait(.5)
   d.original=metrics(.8,empty)
   for _,v in layers do
    local alpha=fadeAmount(v,cam.CFrame.Position,d.focal)
    local dist=(cam.CFrame.Position-v.Parent.Position).Magnitude
    if alpha>0 then
     d.closest=math.min(d.closest or dist,dist)
     local x,y=measure(v.Face,v.Parent)
     d.longest=math.max(d.longest or 0,x*d.focal*764/(2*math.tan(math.rad(35))*dist))
     d.shortest=math.max(d.shortest or 0,y*d.focal*764/(2*math.tan(math.rad(35))*dist))
    end
    if dist<=200*d.focal then assert(alpha==0) d.near+=1 end
    if alpha>=1 then d.dropped+=1 elseif alpha>0 then d.blended+=1 else d.active+=1 end
    v.LocalTransparencyModifier=alpha
   end
   d.test=metrics(.8,empty)
   for _,v in layers do
    assert(v.LocalTransparencyModifier==fadeAmount(v,cam.CFrame.Position,d.focal))
    v.LocalTransparencyModifier=0
   end
   d.back=metrics(.6,empty)
   table.insert(row.samples,d)
   clone.Parent=nil
  end
  clone:Destroy()
  active=nil
  table.insert(result.rows,row)
 end
end)
if active then active:Destroy() end
cam.CFrame=old cam.Focus=focus cam.CameraType=mode cam.FieldOfView=fov
if not ok then result.error=tostring(err) end
return game.HttpService:JSONEncode(result)
