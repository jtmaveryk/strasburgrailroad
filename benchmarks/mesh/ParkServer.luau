-- Keep the sole Studio avatar outside every berth on both sides of the simulation.
-- After a seated test, the server can retain a different character position from the client.
local run=game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsRunning() and run:IsServer())
local players=game.Players:GetPlayers()
assert(#players==1)
local char=assert(players[1].Character)
local root=char.HumanoidRootPart
assert(char.Humanoid.Health>0 and not char.Humanoid.Sit and not char.Humanoid.SeatPart)
local park=true
if park then
 if not root:GetAttribute("RailBenchStart") then
  assert(not root.Anchored)
  root:SetAttribute("RailBenchStart",char:GetPivot())
 end
 root.Anchored=true
 char:PivotTo(CFrame.new(-702,12,-68))
else
 local origin=assert(root:GetAttribute("RailBenchStart"))
 root:SetAttribute("RailBenchStart",nil)
 root.Anchored=false
 char:PivotTo(origin)
 root.AssemblyLinearVelocity=Vector3.zero
 root.AssemblyAngularVelocity=Vector3.zero
end
task.wait(.3)
return game.HttpService:JSONEncode({parked=root.Anchored,position=tostring(root.Position)})
