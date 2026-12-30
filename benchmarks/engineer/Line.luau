-- Studio Play Server. Use once with only the private test player and no other trains.
-- Start the train through the normal factory. Finish with CabRead.luau using step="remove".
local id="stock-102"
local source="RailroadStock"
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning() and game.PlaceId==5690559708)
local people=game.Players:GetPlayers()
assert(#people==1)
local player=people[1]
local char=assert(player.Character)
local hum=assert(char:FindFirstChildOfClass("Humanoid"))
assert(not hum.Sit and hum.Health>0 and not player.PlayerGui:FindFirstChild("Car"))
for _,m in workspace:GetChildren() do assert(not m:GetAttribute("StockId") and m.Name~="CabTrial") end
local storage=game.ServerStorage
local template
for _,m in storage[source]:GetChildren() do if m:GetAttribute("StockId")==id then assert(not template) template=m end end
assert(template and template:GetAttribute("StockBuild")==1)
local factory=require(game.ServerScriptService.StockFactory)
local x,y,z=-9050,28.3448,.404
local function cab(m)
 local seat
 for _,v in m:GetDescendants() do
  if v:GetAttribute("StockCab") then assert(not seat) seat=v end
 end
 return seat,seat and seat.Parent:FindFirstChild("GOING",true)
end

local function lineup(m)
 local seat,proxy=cab(m)
 assert(seat and proxy and seat.MaxSpeed>0 and seat.Torque>0)
 local lo,hi=math.huge,-math.huge
 local n=0
 for _,p in m:GetDescendants() do
  if not (p:IsA("Part") and p.CanCollide and p.CollisionGroup=="Default"
    and p.Shape==Enum.PartType.Cylinder and math.abs(p.CFrame.RightVector.Z)>.95
    and p.Position.Y-p.Size.Y*.5<2.5) then continue end
  lo=math.min(lo,p.Position.Z) hi=math.max(hi,p.Position.Z)
  n+=1
 end
 assert(n>=4 and hi-lo<10,"Unexpected wheel gauge")
 m:PivotTo(m:GetPivot()+Vector3.new(x-proxy.Position.X,y-1.3284,z-(lo+hi)*.5))
 m:SetAttribute("UsesStockMouse",nil)
 return n
end

local copy=template:Clone()
lineup(copy)
local model=assert(factory.spawn(copy,player))
copy:Destroy()
player:RequestStreamAroundAsync(Vector3.new(x,y,z),4)
local old=char:GetPivot()
local function reset()
 if hum.Parent then hum.Sit=false end
 task.wait(.15)
 if model then model:Destroy() end
 if char.Parent then char:PivotTo(old) end
end
local ok,data=pcall(function()
 model:SetAttribute("CabTrial",true)
 model:SetAttribute("TrialPlayerStart",old)
 model:SetAttribute("TrialSource",source)
 local seat
 for _,o in model:GetDescendants() do
  if o:GetAttribute("StockCab") then assert(not seat) seat=o end
 end
 assert(seat and seat:IsA("VehicleSeat") and not seat.Occupant)
 local proxy=assert(seat.Parent:FindFirstChild("GOING",true))
 task.wait(2)
 model:SetAttribute("TrialStart",proxy.Position)
 local root=char.HumanoidRootPart
 root.Anchored=false
 char:PivotTo(seat.CFrame*CFrame.new(0,2.5,0))
 root.AssemblyLinearVelocity=Vector3.zero
 root.AssemblyAngularVelocity=Vector3.zero
 seat:Sit(hum)
 local gui=assert(player.PlayerGui:WaitForChild("Car",6),"Missing drive panel")
 task.wait(.4)
 assert(gui.Frame.Seat.Value==seat and seat.Occupant==hum,"Seat failed")
 return {id=id,source=source,name=model.Name,caption=gui.Frame.TrainName.Text,
  y=proxy.Position.Y,seat=seat.Name,maxSpeed=seat.MaxSpeed,anchored=proxy.Anchored}
end)
if not ok then reset() error(data) end
return game.HttpService:JSONEncode(data)
