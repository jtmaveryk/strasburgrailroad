-- Start in a private Studio client with the character at rest before PassengerRide.
-- A temporary client-only StringValue stores the result until PassengerRead runs.
local run=game:GetService("RunService")
assert(run:IsClient() and run:IsStudio() and game.PlaceId==5690559708)
local stats=game:GetService("Stats")
local player=game.Players.LocalPlayer
local char=assert(player.Character)
local hum=char.Humanoid
local root=char.HumanoidRootPart
local json=game.HttpService
local parent=player.PlayerScripts
assert(hum.Health>0 and not hum.Sit and not parent:FindFirstChild("RailPassengerSample"))
if workspace.StreamingEnabled then player:RequestStreamAroundAsync(Vector3.new(-9440,35,.404),6) end
local marker=Instance.new("StringValue")
marker:SetAttribute("StudioSample",true)
marker.Name="RailPassengerSample" marker.Parent=parent
root.Anchored=false
local entry,exit=-9732.23,-10222.904
local forward=Vector3.new(-1,0,0)
-- Centerline through the 24 paired rail segments. Last straight descends at 0.25 degrees.
local path = {
	Vector3.new(-8400.000, 28.3448, 0.404),
	Vector3.new(-9732.230, 28.3448, 0.404),
	Vector3.new(-9742.829, 28.3448, 0.543),
	Vector3.new(-9764.154, 28.3448, 0.962),
	Vector3.new(-9785.471, 28.3448, 1.660),
	Vector3.new(-9806.776, 28.3448, 2.637),
	Vector3.new(-9828.066, 28.3448, 3.893),
	Vector3.new(-9849.338, 28.3448, 5.427),
	Vector3.new(-9870.592, 28.3448, 7.240),
	Vector3.new(-9891.820, 28.3448, 9.331),
	Vector3.new(-9912.972, 28.3448, 11.741),
	Vector3.new(-9934.035, 28.3448, 14.561),
	Vector3.new(-9954.982, 28.3448, 17.878),
	Vector3.new(-9975.833, 28.3448, 21.743),
	Vector3.new(-9996.579, 28.3448, 26.154),
	Vector3.new(-10017.200, 28.3448, 31.104),
	Vector3.new(-10037.684, 28.3448, 36.593),
	Vector3.new(-10058.019, 28.3448, 42.617),
	Vector3.new(-10078.189, 28.3448, 49.170),
	Vector3.new(-10098.180, 28.3448, 56.250),
	Vector3.new(-10117.981, 28.3448, 63.851),
	Vector3.new(-10137.576, 28.3448, 71.968),
	Vector3.new(-10156.953, 28.3448, 80.595),
	Vector3.new(-10176.097, 28.3448, 89.727),
	Vector3.new(-10194.997, 28.3448, 99.356),
	Vector3.new(-10213.639, 28.3448, 109.477),
	Vector3.new(-10222.904, 28.3448, 114.670),
	Vector3.new(-11170.000, 23.5713, 661.471),
}
local outgoing=(path[#path]-path[#path-1]).Unit
local function segment(x)
	if x>=entry then return 1 end
	if x<=exit then return #path-1 end
	local lo,hi=2,#path-1
	while hi-lo>1 do
		local j=math.floor((lo+hi)*.5)
		if x>path[j].X then hi=j else lo=j end
	end
	return lo
end
local function railAt(p)
	local i=segment(p.X)
	local a,b=path[i],path[i+1]
	local d=b-a
	local center=a+d*((p.X-a.X)/d.X)
	return center.Y, math.abs((p-center):Dot(Vector3.yAxis:Cross(d).Unit))
end
-- Estimate the local direction separately at each measurement point. A
-- centered 24-stud chord smooths the change between short rail segments.
local function centerline(x)
	local i=segment(x)
	local a,b=path[i],path[i+1]
	return a+(b-a)*((x-a.X)/(b.X-a.X))
end
local function trackAxes(x)
	if x>=entry+12 then return Vector3.yAxis,Vector3.zAxis end
	local f=(centerline(x-12)-centerline(x+12)).Unit
	local side=Vector3.yAxis:Cross(f).Unit
	return f:Cross(side).Unit,side
end

local function statsFor(samples)
 local frames,tris,draw,vel={}, {}, {}, {}
 local squared={avatar=0,seat=0,camera=0}
 local length,count,slow=0,0,0
 local prev,nextN=1,1
 local worst=0
 local function mid(a,b,k,t)
  return a[k]:Lerp(b[k],math.clamp((t-a.t)/(b.t-a.t),0,1))
 end
 for i,p in samples do
  if p.t-samples[1].t<.125 or samples[#samples].t-p.t<.125 then continue end
  while samples[prev+1].t<p.t-.125 do prev+=1 end
  while nextN+1<#samples and samples[nextN+1].t<p.t+.125 do nextN+=1 end
  for key in squared do
   local a=mid(samples[prev],samples[prev+1],key,p.t-.125)
   local b=mid(samples[nextN],samples[nextN+1],key,p.t+.125)
   local v=p[key]-(a+b)*.5
   squared[key]+=v:Dot(v)*p.dt
  end
  table.insert(frames,p.dt*1000)
  table.insert(tris,p.tri)
  table.insert(draw,p.draw)
  table.insert(vel,p.speed)
  if p.dt>.032 then slow+=1 end
  length+=p.dt count+=1 worst=math.max(worst,p.dt*1000)
 end
 assert(length>12 and count>180,"Short client run")
 local function pct(t,p) table.sort(t) return t[math.ceil(#t*p)] end
 return {frames=count,seconds=length,fps=count/length,over32=slow,p95=pct(frames,.95),peak=worst,
  tri=pct(tris,.5),draw=pct(draw,.5),speed=pct(vel,.5),avatar=math.sqrt(squared.avatar/length),
  seat=math.sqrt(squared.seat/length),camera=math.sqrt(squared.camera/length)}
end
local function offset(pos)
 local up,side=trackAxes(pos.X)
 local delta=pos-centerline(pos.X)
 return Vector2.new(delta:Dot(up),delta:Dot(side))
end
task.spawn(function()
 local row={}
 local cam=workspace.CurrentCamera
 local previous={camera=cam.CameraType,subject=cam.CameraSubject,fov=cam.FieldOfView,mode=player.CameraMode}
 local ok,why=pcall(function()
  local deadline=os.clock()+165
  local function waitSeat()
   while os.clock()<deadline-100 and marker.Parent do
    local s=hum.SeatPart
    if s and s:GetAttribute("RailRideSeat") then return s end
    task.wait(.1)
   end
  end
  local seat=assert(waitSeat(),"Missing seat on client")
  cam.CameraType=Enum.CameraType.Custom
  cam.CameraSubject=hum
  cam.FieldOfView=70
  player.CameraMode=Enum.CameraMode.LockFirstPerson
  run.RenderStepped:Wait()
  local v=seat.CFrame.LookVector
  cam.CFrame=CFrame.lookAt(char.Head.Position,char.Head.Position+Vector3.new(v.X,0,v.Z))
  task.wait(.25)
  row.mode=tostring(player.CameraMode)
  row.quality=tostring(settings().Rendering.QualityLevel)
  row.viewport=tostring(cam.ViewportSize)
  row.fov=cam.FieldOfView row.cameraType=tostring(cam.CameraType)
  row.speedLimit=21.6
  local samples={}
  local minTri,maxTri=math.huge,0
  local minDraw,maxDraw=math.huge,0
  local aimed,total=0,0
  local look=Vector3.zero
  local routeLook=Vector3.zero
  local headDistance=0
  local t=0
  while marker.Parent and seat.Position.X>exit do
   assert(os.clock()<deadline and hum.SeatPart==seat,"Lost seat or time")
   local dt=run.RenderStepped:Wait()
   local here=seat.Position
   t+=dt
   if here.X<=entry then
    minTri,maxTri=math.min(minTri,stats.SceneTriangleCount),math.max(maxTri,stats.SceneTriangleCount)
    minDraw,maxDraw=math.min(minDraw,stats.SceneDrawcallCount),math.max(maxDraw,stats.SceneDrawcallCount)
    if (cam.CFrame.Position-char.Head.Position).Magnitude<1.5 then aimed+=1 end
    look+=seat.CFrame:VectorToObjectSpace(cam.CFrame.LookVector)*dt
    routeLook+=cam.CFrame.LookVector*dt
    headDistance=math.max(headDistance,(cam.CFrame.Position-char.Head.Position).Magnitude)
    total+=1
    table.insert(samples,{t=t,dt=dt,avatar=offset(root.Position),seat=offset(here),camera=offset(cam.CFrame.Position),
     speed=seat.AssemblyLinearVelocity.Magnitude,tri=stats.SceneTriangleCount,draw=stats.SceneDrawcallCount})
   end
  end
  assert(marker.Parent and #samples>2)
  row.motion=statsFor(samples)
  row.firstPerson=aimed/total
  row.maxHeadDistance=headDistance
  local function unit(a) return {a.Unit.X,a.Unit.Y,a.Unit.Z} end
  if look.Magnitude>.1 then row.viewLocal=unit(look) end
  if routeLook.Magnitude>.1 then row.viewWorld=unit(routeLook) end
  row.range={tri={minTri,maxTri},draw={minDraw,maxDraw}}
  row.live=minTri<maxTri and minDraw<maxDraw
  row.seated=hum.SeatPart==seat
 end)
 player.CameraMode=previous.mode
 cam.CameraType=previous.camera
 if previous.subject and previous.subject.Parent then cam.CameraSubject=previous.subject end
 cam.FieldOfView=previous.fov
 row.passed=ok and row.seated
 if not ok then row.error=tostring(why) end
 if marker.Parent then marker.Value=json:JSONEncode(row) end
end)
return "ready"
