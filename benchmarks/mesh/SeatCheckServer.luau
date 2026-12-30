-- Single Studio test player. The two versions use the same installed lounge car.
-- Substitute the selected client source in the detached template only.
local run=game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsServer() and run:IsRunning())
local player=game.Players:GetPlayers()[1]
assert(player and #game.Players:GetPlayers()==1)
local char=assert(player.Character)
local hum=assert(char:FindFirstChildOfClass("Humanoid"))
local factory=require(game.ServerScriptService.StockFactory)
local lib=game.ServerStorage.RailroadStock
local json=game.HttpService
local function find(id)
 local value
 for _,m in lib:GetChildren() do
  if m:GetAttribute("StockId")==id then assert(not value) value=m end
 end
 return assert(value)
end
local function fixtures()
 local found={}
 for _,m in workspace:GetChildren() do
  if not m:GetAttribute("StockId") then continue end
  local key=m:GetAttribute("PassengerRemovalTest")
  assert((key=="car" or key=="neighbor") and not found[key],"Unrelated train in workspace")
  found[key]=m
 end
 return found
end
local action="start"
local current=fixtures()
if action=="move" then
 local car=current.car
 local seat=hum.SeatPart
 assert(car and seat and seat:IsDescendantOf(car) and not current.neighbor)
 assert(seat:CanSetNetworkOwnership())
 seat:SetNetworkOwner(nil)
 task.wait(.25)
 -- Give this detached test car an initial speed on its straight. No other train is present.
 seat:ApplyImpulse(-Vector3.xAxis*seat.AssemblyMass*12)
 local start=seat.Position
 local peak,side=0,0
 local deadline=os.clock()+1.8
 while os.clock()<deadline do
  run.Heartbeat:Wait()
  peak=math.max(peak,seat.AssemblyLinearVelocity.Magnitude)
  side=math.max(side,math.abs(seat.Position.Z-start.Z))
 end
 return json:JSONEncode({peak=peak,side=side,travel=(start-seat.Position).Magnitude,aboard=hum.SeatPart==seat,slow=seat.AssemblyLinearVelocity.Magnitude})
elseif action=="vanish" then
 assert(current.car and not current.neighbor)
 local old=current.car:GetAttribute("PassengerOrigin")
 local aboard=hum.SeatPart and hum.SeatPart:IsDescendantOf(current.car)
 current.car:Destroy()
 task.wait(.8)
 if old and char.Parent and not hum.SeatPart then
   char:PivotTo(old) char.HumanoidRootPart.AssemblyLinearVelocity=Vector3.zero
   char.HumanoidRootPart.AssemblyAngularVelocity=Vector3.zero
 end
 return json:JSONEncode({seatedBefore=aboard or false,removed=not fixtures().car,out=not hum.SeatPart,health=hum.Health})
elseif action=="cleanup" then
 if current.neighbor then current.neighbor:Destroy() end
 if current.car then
  local old=current.car:GetAttribute("PassengerOrigin")
  if hum.SeatPart and hum.SeatPart:IsDescendantOf(current.car) then hum.Sit=false task.wait(.4) end
  current.car:Destroy()
  if old and char.Parent and not hum.SeatPart then
   char:PivotTo(old) char.HumanoidRootPart.AssemblyLinearVelocity=Vector3.zero
  end
 end
 task.wait(.2)
 return json:JSONEncode({cleaned=not next(fixtures()) and not hum.SeatPart,health=hum.Health})
elseif action=="other" then
 assert(current.car and hum.SeatPart and hum.SeatPart:IsDescendantOf(current.car) and not current.neighbor)
 local train=assert(factory.spawn(find("stock-029"),nil))
 train:SetAttribute("PassengerRemovalTest","neighbor")
 task.wait(3.5)
 return json:JSONEncode({items=#train:GetDescendants(),rider=hum.SeatPart and hum.SeatPart:IsDescendantOf(current.car) or false})
elseif action=="remove" then
 assert(current.car and current.neighbor)
 current.neighbor:Destroy()
 task.wait(1.1)
 return json:JSONEncode({removed=not fixtures().neighbor,rider=hum.SeatPart and hum.SeatPart:IsDescendantOf(current.car) or false})
end
assert(action=="start" and not next(current) and hum.Health>0 and not hum.SeatPart)
local copy=find("stock-061"):Clone()
local s=copy:FindFirstChild("RemainSeated",true)
assert(s and s:IsA("LocalScript") and s.Parent.Name=="Control")
local code=s.Source
local useOriginal=false
if useOriginal then
 local old
 for _,m in game.ServerStorage.RideOriginals:GetChildren() do
  if m:GetAttribute("StockId")=="stock-061" then old=m:FindFirstChild("RemainSeated",true) end
 end
 code=assert(old).Source
end
local samples=[==[local changes=0
script:SetAttribute("SeatChecks",0)
task.spawn(function()
 while script.Parent do
  script:SetAttribute("SeatChecks",changes)
  task.wait(.2)
 end
end)
]==]
local n=0
if code:find("workspace.DescendantRemoving",1,true) then
 code,n=code:gsub("workspace%.DescendantRemoving:connect%(function%(P%)","workspace.DescendantRemoving:connect(function(P) changes+=1")
else
 code,n=code:gsub("local function checkSeat%(%)","local function checkSeat() changes+=1")
end
assert(n==1)
s.Source=samples..code
local origin=char:GetPivot()
local car=assert(factory.spawn(copy,nil))
copy:Destroy()
car:SetAttribute("PassengerRemovalTest","car")
car:SetAttribute("PassengerOrigin",origin)
local seat=assert(car:FindFirstChildWhichIsA("Seat",true))
if workspace.StreamingEnabled then player:RequestStreamAroundAsync(seat.Position,5) end
task.wait(.5)
char.HumanoidRootPart.Anchored=false
char:PivotTo(seat.CFrame*CFrame.new(0,2.25,0))
char.HumanoidRootPart.AssemblyLinearVelocity=Vector3.zero
char.HumanoidRootPart.AssemblyAngularVelocity=Vector3.zero
seat:Sit(hum)
task.wait(1.5)
return json:JSONEncode({seated=hum.SeatPart==seat and seat.Occupant==hum,seat=seat.Name,created=char:FindFirstChild("RemainSeated")~=nil})
