-- Studio Play client. Prepare the same keys in PrepareRenderPairs. Use the
-- original camera but suppress one category at a time on fresh local duplicates
-- of the installed meshes. The source in ReplicatedStorage stays unchanged.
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
local function classify(p)
 if p:IsA("Seat") or p:IsA("VehicleSeat") then return "seat" end
 if p:GetAttribute("RailMeshFaces") then return "new" end
 if p.Transparency>0 or p.Material==Enum.Material.Glass then return "glass" end
 if p:IsA("UnionOperation") then return "union" end
 if p:IsA("MeshPart") or p:FindFirstChildWhichIsA("DataModelMesh") then return "legacyMesh" end
 return "other"
end
local function diagnostic(m,delta,stage)
 assert(m.Name:sub(-1)=="B")
 local copy=m:Clone()
 active=copy
 assert(#copy:GetDescendants()==m:GetAttribute("CheckDescendants"))
 copy:PivotTo(copy:GetPivot()+delta)
 local count=0
 local names={}
 for _, v in copy:GetDescendants() do
  if stage=="image" and (v:IsA("Decal") or v:IsA("Texture")) and v.Transparency<1 then
   v.Transparency=1
   count+=1
   names[v.Name]=(names[v.Name] or 0)+1
  elseif stage=="ui" and v:IsA("SurfaceGui") and v.Enabled then
   v.Enabled=false
   count+=1
   names[v.Name]=(names[v.Name] or 0)+1
  elseif v:IsA("BasePart") and v.Transparency<1 and classify(v)==stage then
   v.Transparency=1
   count+=1
   names[v.Name]=(names[v.Name] or 0)+1
  end
 end
 if count==0 and stage~="full" and stage~="repeatFull" then
  copy:Destroy()
  active=nil
  return nil
 end
 local missed={}
 if stage=="full" then
  provider:PreloadAsync({copy},function(id,status)
   if status~=Enum.AssetFetchStatus.Success then table.insert(missed,tostring(id)) end
  end)
 end
 copy.Parent=workspace
 task.wait(.55)
 local result=take(.7)
 if result.triP90-result.triP10>math.max(80,result.tri*.005) then
  task.wait(.65)
  result=take(.8)
  result.resampled=true
 end
 copy:Destroy()
 active=nil
 local top={}
 for name,n in names do table.insert(top,{name,n}) end
 table.sort(top,function(a,b) if a[2]~=b[2] then return a[2]>b[2] else return a[1]<b[1] end end)
 while #top>8 do table.remove(top) end
 result.examples=top
 result.count=count
 result.missed=missed
 result.stage=stage
 return result
end
local ok,err=pcall(function()
 cam.CameraType=Enum.CameraType.Scriptable
 cam.FieldOfView=result.fov
 for _,n in keys do
  local id=string.format("stock-%03d",n)
  local a,b=folder[id.."A"],folder[id.."B"]
  local origin,size=field(a)
  field(b)
  local camera,distance=framing(size)
  cam.CFrame=camera
  cam.Focus=CFrame.new(center)
  task.wait(.55)
  local row={id=id,range=distance,blank=take(.4),trials={}}
  assert(row.blank.tri<20000,"Stale background")
  for _,stage in {"full","image","ui","seat","glass","union","legacyMesh","other","new","repeatFull"} do
   local data=diagnostic(b,center-origin,stage)
   if data then
    data.netDraw=data.draw-row.blank.draw
    data.netTri=data.tri-row.blank.tri
    table.insert(row.trials,data)
   end
  end
  table.insert(result.rows,row)
 end
end)
if active then active:Destroy() end
cam.CFrame=old cam.Focus=focus cam.CameraType=mode cam.FieldOfView=fov
if not ok then result.error=tostring(err) end
return game.HttpService:JSONEncode(result)
