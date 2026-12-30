-- Disposable Studio server test. Reverse through the yard using actual switch geometry.
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsRunning() and game:GetService("RunService"):IsServer() and #game.Players:GetPlayers()==1)
local template=game.ServerStorage.RailroadStock["765"]
for _,v in workspace:GetChildren() do if v.Name=="Door" then for _,o in v:GetDescendants() do if o.Name=="Button" and o:IsA("BasePart") and (o.Position-Vector3.new(-767,5,-23)).Magnitude<3 then o.Parent.isSwitched.Value=true end end end end task.wait(.25) 
local function run(x,branch,travel,speed,short)
 local m=template:Clone()
 local main=m["GUI Drive"].GOING
 m:PivotTo(m:GetPivot()+Vector3.new(x-main.Position.X,if short then .068 else -.032,(if short then -36.345 else -23.345)-main.Position.Z))
 local b=m.Tender.AHandle
 local last=m["TankWheel5 axle"].AHandle
 local first=m["TankWheel0 axle"].AHandle
 local drives={}
 for _,obj in game.CollectionService:GetTagged("RailTurnout") do
  local pos=obj:GetAttribute("PointFrame").Position
  if math.abs(pos.X+998)<2 or math.abs(pos.X+1395)<2 then obj.isSwitched.Value=false end
  if math.abs(pos.X+1480)<2 then obj.isSwitched.Value=branch end
 end
 for _,v in m:GetDescendants() do
  if v:IsA("HingeConstraint") and v.Name=="VS2Motor" then table.insert(drives,v) end
 end
 -- The test uses the stock template guides as installed.
 m.Name="ReverseTrial"
 m.Parent=workspace
 require(game.ServerScriptService.StockRig).assemble(m,m:GetDescendants())
 main:SetNetworkOwner(nil)
 local init=os.clock()
 local rows,peak,minimum,maximum={},0,10,0
 local nextRow=0
 while os.clock()-init<travel/speed*1.6+5 do
  local t=os.clock()-init
  for _,h in drives do h.MotorMaxTorque=255000000 h.MotorMaxAcceleration=100 h.AngularVelocity=math.clamp((t-.7)*4,0,speed)/3.942857 end
  task.wait(.05)
  local roll=math.abs(math.deg(math.asin(b.CFrame.ZVector.Y)))
  local dist=x-main.Position.X
  peak=math.max(peak,roll)
  minimum=math.min(minimum,last.Position.Y,first.Position.Y)
  maximum=math.max(maximum,last.Position.Y,first.Position.Y)
  if dist>=nextRow  then
   table.insert(rows,string.format("%.1f x%.1f z%.2f y%.2f f%.2f r%.2f v%.1f",t,last.Position.X,last.Position.Z,last.Position.Y,first.Position.Y,roll,main.AssemblyLinearVelocity.X))
   nextRow+=50
  end
  if dist>=travel or roll>5 or minimum<2.8 or maximum>3.6 then break end
 end
 local report={distance=x-main.Position.X,peakRoll=peak,minY=minimum,maxY=maximum,rows=rows}
 m:Destroy()
 return report
end
-- For a short, slow run use run(-1240,true,340,6,true).
return game.HttpService:JSONEncode(run(-654.118,true,935,11,false))
