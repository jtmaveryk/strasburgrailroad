-- Isolated Server Play only. Test parking without changing the saved truck.
local rs=game:GetService("RunService")
assert(rs:IsRunning() and rs:IsServer() and rs:IsStudio() and game.PlaceId==5690559708)
assert(#game.Players:GetPlayers()==1)
local truck=workspace.Roads["Amish Truck"]
local spot=truck["2018 Kenworth W900"].Body.VehicleSeat
local stats=game.Stats
local roots,seats={},{}
for _,o in truck:GetDescendants() do
 if o:IsA("BasePart") and not o.Anchored then
  if o:IsA("Seat") or o:IsA("VehicleSeat") then assert(not o.Occupant) table.insert(seats,o) end
  local r=o.AssemblyRootPart
  if r then assert(r:IsDescendantOf(truck) and r.AssemblyLinearVelocity.Magnitude<.3) roots[r]=r.CFrame end
 end
end
local function park(enable)
 for _,o in seats do assert(not o.Occupant) end
 for o in roots do o.Anchored=enable end
end
local out,initial={},spot.Position
local function q(samples,n)
 table.sort(samples) return samples[math.ceil(#samples*n)]
end
local function sample(parked)
 task.wait(1.2)
 local v={cpu={},heartbeat={},moving={},contacts={},frame={}}
 local start=os.clock()
 repeat
  local dt=rs.Heartbeat:Wait()
  table.insert(v.cpu,stats.PhysicsStepTime*1000)
  table.insert(v.heartbeat,stats.HeartbeatTime*1000)
  table.insert(v.moving,stats.MovingPrimitivesCount)
  table.insert(v.contacts,stats.ContactsCount)
  table.insert(v.frame,dt*1000)
 until os.clock()-start>=3.5
 local row={parked=parked,drift=(spot.Position-initial).Magnitude}
 for key,s in v do row[key]={q(s,.5),q(s,.95),q(s,1)} end
 table.insert(out,row)
end
local ok,err=pcall(function()
 sample(false)
 for _,enabled in {true,false,true,false} do park(enabled) sample(enabled) end
end)
for o in roots do if o.Parent then o.Anchored=false end end
assert(ok,err)
return game.HttpService:JSONEncode(out)
