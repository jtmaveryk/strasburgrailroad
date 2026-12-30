-- Studio Play Client only. Interleave paired originals and conversions. Use the
-- same broadside view for both and measure a blank sky between every model.
local keys={83,29,41}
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
local function show(m,offset,camera,target)
 local misses={}
 local copy=m:Clone()
 active=copy
 assert(#copy:GetDescendants()==m:GetAttribute("CheckDescendants"))
 copy:PivotTo(copy:GetPivot()+offset)
 local start=os.clock()
 local ok,err=pcall(function()
  provider:PreloadAsync({copy},function(id,status)
   if status~=Enum.AssetFetchStatus.Success then table.insert(misses,tostring(id)) end
  end)
 end)
 assert(ok,tostring(err))
 local loadSec=os.clock()-start
 cam.CFrame=camera
 cam.Focus=CFrame.new(target)
 task.wait(.40)
 local blank=take(.27)
 copy.Parent=workspace
 task.wait(.85)
 local perf=take(1.85)
 if perf.triP90-perf.triP10>math.max(80,perf.tri*.005) then
  task.wait(1.2)
  perf=take(1.85)
  perf.resampled=true
 end
 copy:Destroy()
 active=nil
 perf.blankTri=blank.tri
 perf.blankDraw=blank.draw
 perf.loadSec=loadSec
 perf.misses=misses
 perf.netTri=perf.tri-blank.tri
 perf.netDraw=perf.draw-blank.draw
 perf.valid=perf.netTri>200 and perf.netDraw>0 and blank.tri<20000 and perf.frames>=18
  and perf.triP90-perf.triP10<=math.max(80,perf.tri*.005)
 return perf
end
local ok,err=pcall(function()
 cam.CameraType=Enum.CameraType.Scriptable
 cam.FieldOfView=result.fov
 for _,n in keys do
  local id=string.format("stock-%03d",n)
  local a,b=folder[id.."A"],folder[id.."B"]
  local origin,size=field(a)
  local current=field(b)
  local camera,distance=framing(size)
  local row={id=id,span={size.X,size.Y,size.Z},range=distance,centerChange=(current-origin).Magnitude,
   sequence=if n%2==1 then "AB" else "BA"}
  for letter in row.sequence:gmatch(".") do
   local p=show(if letter=="A" then a else b,center-origin,camera,center)
   row[letter]=p
   if not p.valid then row.invalid=letter break end
  end
  table.insert(result.rows,row)
  if row.invalid then break end
 end
end)
if active then active:Destroy() end
cam.CFrame=old cam.Focus=focus cam.CameraType=mode cam.FieldOfView=fov
if not ok then result.error=tostring(err) end
return game.HttpService:JSONEncode(result)
