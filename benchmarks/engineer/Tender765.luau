-- Disposable single-player Studio Play Server. Direct motor ramp for roll measurements.
-- Set curve to true for the bend on the westbound track. The straight trial
-- can also be run against a pre-revision template for the baseline.
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsServer()
 and game:GetService("RunService"):IsRunning() and #game.Players:GetPlayers()==1)
assert(game.PlaceId==5690559708 and not workspace:FindFirstChild("BerkshireTrial"))
local curve=false
local svc=game.ServerScriptService
local template=game.ServerStorage.RailroadStock["765"]
local function run(template)
 local test=template:Clone()
 local proxy=test["GUI Drive"].GOING
 if curve then
 test:PivotTo(CFrame.new(-9615,28.3448-1.26,.404)*CFrame.Angles(0,math.pi,0)*CFrame.new(-proxy.Position.X,0,-proxy.Position.Z)*test:GetPivot())
 else
 test:PivotTo(test:GetPivot()+Vector3.new(-9050-proxy.Position.X,28.3448-1.26,.404-proxy.Position.Z))
 end
 local body=test.Tender.AHandle
 local main=test.AHandle
 local motors,bolsters={},{}
 for _,p in test:GetDescendants() do
  if p:IsA("HingeConstraint") and p.Name=="VS2Motor" then table.insert(motors,p) end
  if p:IsA("UniversalConstraint") then table.insert(bolsters,p) end
 end
 test.Name="BerkshireTrial"
 test.Parent=workspace
 require(svc.StockRig).assemble(test,test:GetDescendants())
 main:SetNetworkOwner(nil)
 local s=os.clock()
 local n,total,worst,peak,rest,rollSq,slow,grade,side=0,0,0,0,0,0,0,0,0
 local start=main.Position
 local last=-1 local yaw=0 local hoseGap=0
 local samples={}
 while os.clock()-s<(if curve then 39 else 14) and body.Position.X > -10275 do
  local dt=os.clock()-s
  local speed=if curve then math.clamp((dt-1)*6,0,38) else math.clamp((dt-2)*6,0,46)
  for _,h in motors do h.MotorMaxTorque=255000000 h.MotorMaxAcceleration=100 h.AngularVelocity=-speed/3.942857 end
  task.wait(.05)
  local roll=math.deg(math.asin(body.CFrame.ZVector.Y))
  local vel=if curve then main.AssemblyLinearVelocity.Magnitude else main.AssemblyLinearVelocity.X
  for _,v in bolsters do
   local left=v.Attachment0.WorldAxis local right=v.Attachment1.WorldAxis
   yaw=math.max(yaw,math.deg(math.acos(math.clamp(left:Dot(right),-1,1))))
  end
  for _,side in {"L","R"} do
   local u=main["WaterIn"..side] local v=main["WaterOut"..side]
   local dist=(body.CFrame*v:GetAttribute("Socket")-main.CFrame*u.C0.Position).Magnitude
   hoseGap=math.max(hoseGap,dist-u:GetAttribute("ToBend").Magnitude-v:GetAttribute("ToBend").Magnitude)
  end
  if dt>1 and dt<=2 then rest=math.max(rest,math.abs(roll)) end
  if dt>2 then
   n+=1 total+=math.abs(roll) worst=math.max(worst,math.abs(roll))
   peak=math.max(peak,math.abs(vel)) rollSq+=roll*roll
   side=math.max(side,math.abs(body.Position.Z-.404))
  end
  if dt-last>=1 then last=dt table.insert(samples,{math.round(dt),math.round(roll*1000)/1000,math.round(vel*10)/10,math.round(body.Position.Y*100)/100}) end
  if body.Position.Y<20 or math.abs(roll)>12 or (not curve and math.abs(body.Position.Z-.404)>4) then break end
 end
 local data={hoseGap=hoseGap,truckAngle=yaw,exitX=body.Position.X,exitZ=body.Position.Z,n=n,dx=main.Position.X-start.X,peakSpeed=peak,peakRoll=worst,restRoll=rest,meanRoll=total/math.max(n,1),rms=math.sqrt(rollSq/math.max(n,1)),side=side,samples=samples}
 test:Destroy()
 return game.HttpService:JSONEncode(data)
end
return run(template)
