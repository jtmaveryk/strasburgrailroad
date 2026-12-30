-- Studio Play Server. Set step to "remove" to dismount and dispose only the trial fixture.
local step="sample"
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning() and game.PlaceId==5690559708)
local people=game.Players:GetPlayers()
assert(#people==1)
local player=people[1]
local model
for _,m in workspace:GetChildren() do if m:GetAttribute("CabTrial") and m:GetAttribute("TrialSource") then assert(not model) model=m end end
if not model and step=="remove" then return '{"missing":true}' end
assert(model and model:GetAttribute("SpawnedBy")==player.UserId)
local seat
for _,v in model:GetDescendants() do if v:GetAttribute("StockCab") then seat=v break end end
local p=assert(seat.Parent:FindFirstChild("GOING",true))
local char=assert(player.Character)
local hum=assert(char:FindFirstChildOfClass("Humanoid"))
local start=model:GetAttribute("TrialStart")
local owner=p:GetNetworkOwner()
local report={id=model:GetAttribute("StockId"),source=model:GetAttribute("TrialSource"),step=step,
 occupied=seat.Occupant==hum,hasPanel=player.PlayerGui:FindFirstChild("Car")~=nil,throttle=p.Throttle,maxSpeed=p.MaxSpeed,
 distance=(p.Position-start).Magnitude,signedX=p.Position.X-start.X,y=p.Position.Y,deltaZ=p.Position.Z-start.Z,
 speed=p.AssemblyLinearVelocity.Magnitude,velocityX=p.AssemblyLinearVelocity.X,owner=if owner==player then "driver" else "server",
 motors={},supports=0,secure=true}
for _,v in model:GetDescendants() do
 if v:IsA("HingeConstraint") and v.ActuatorType==Enum.ActuatorType.Motor then table.insert(report.motors,v.AngularVelocity) end
 if v:IsA("ObjectValue") and v.Name=="StockRigSupport" then
  report.supports+=1
  if not v.Value or v.Parent.Anchored or v.Parent.AssemblyRootPart~=v.Value.AssemblyRootPart then report.secure=false end
 end
end
if step=="remove" then
 hum.Sit=false
 task.wait(.35)
 local old=model:GetAttribute("TrialPlayerStart")
 report.cleared=not player.PlayerGui:FindFirstChild("Car") and seat.Occupant==nil
 report.reset=p.MaxSpeed==0 and p.Throttle==0
 model:Destroy()
 task.wait(.1)
 if char.Parent then char:PivotTo(old) char.HumanoidRootPart.AssemblyLinearVelocity=Vector3.zero end
 report.cleaned=model.Parent==nil and not require(game.ServerScriptService.StockRetirement).tracked(model)
end
return game.HttpService:JSONEncode(report)
