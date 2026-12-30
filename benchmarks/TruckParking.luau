local rs=game:GetService("RunService")
assert(game.PlaceId==5690559708 and rs:IsRunning() and rs:IsStudio() and rs:IsServer() and #game.Players:GetPlayers()==1)
local truck=workspace.Roads["Amish Truck"]
local seat=truck["2018 Kenworth W900"].Body.VehicleSeat
local src=seat.ATSGiver
local char=game.Players:GetPlayers()[1].Character
local root=char.HumanoidRootPart
local start,was=char:GetPivot(),root.Anchored
local position=seat.Position
assert(not seat.Occupant and not char.Humanoid.SeatPart and (position-root.Position).Magnitude>400)
assert(src:GetAttribute("AutoPark")==true)
src:SetAttribute("AutoPark",false)
task.wait(1)
local parts,seats={},{}
for _,p in truck:GetDescendants() do
	if p:IsA("BasePart") and not p.Anchored then
		table.insert(parts,p)
		if p:IsA("Seat") then table.insert(seats,p) end
	end
end
local result={slices={},checks={}}
local function sample(key)
	local anchored=0
	for _,part in parts do if part.Anchored then anchored+=1 end end
	table.insert(result.slices,{key,anchored,game.Stats.MovingPrimitivesCount,game.Stats.PhysicsStepTime*1000,(position-seat.Position).Magnitude})
	return anchored
end
local other

local ok,err=pcall(function()
	assert(#parts>=348)
	src:SetAttribute("AutoPark",true)
	task.wait(10)
	result.checks.parks=sample("at spawn")>0
	-- The adjacent parking pad has the same height under all eight wheels.
	local pivot=truck:GetPivot()
	truck:PivotTo(pivot+Vector3.new(0,0,14))
	task.wait(0.9)
	result.checks.moved=sample("position changed")==0
	task.wait(9.6)
	result.checks.newSpot=sample("parked at second spot")>0
	position=seat.Position
	root.Anchored=true
	char:PivotTo(CFrame.new(position+Vector3.new(250,20,0)))
	task.wait(.85)
	result.checks.nearby=sample("player approaches")==0
	char:PivotTo(start)
	task.wait(9.5)
	result.checks.reparks=sample("far again")>0
	other=Instance.new("Model")
	other.Name="ParkingPassenger"
	local torso=Instance.new("Part") torso.Name="Torso" torso.Size=Vector3.new(2,2,1) torso.CanCollide=false torso.CanTouch=false torso.Parent=other
	local hrp=torso:Clone() hrp.Name="HumanoidRootPart" hrp.Parent=other
	local link=Instance.new("WeldConstraint") link.Part0=hrp link.Part1=torso link.Parent=hrp
	local hum=Instance.new("Humanoid") hum.RequiresNeck=false hum.Parent=other
	other.PrimaryPart=hrp
	local visitor=seats[1]
	other:PivotTo(visitor.CFrame+Vector3.new(0,3,0)) other.Parent=workspace
	visitor:Sit(hum)
	task.wait(.8)
	result.checks.passenger=visitor.Occupant==hum and sample("passenger only")==0
	task.wait(9)
	result.checks.held=visitor.Occupant==hum and sample("occupied after 9 seconds")==0
	other:Destroy()
	other=nil
	task.wait(10)
	result.checks.afterExit=sample("after exit")>0
	local block=Instance.new("Part")
	other=block
	block.Name="ParkingProximityProbe" block.CanCollide=false block.CanTouch=false
	block.Position=position+Vector3.new(24,18,0)
	local force=Instance.new("BodyPosition") force.Position=block.Position force.Parent=block
	block.Parent=workspace
	task.wait(.9)
	result.checks.traffic=sample("nearby moving part")==0
	block:Destroy() other=nil
end)
if other then other:Destroy() end
char:PivotTo(start) root.Anchored=was
src:SetAttribute("AutoPark",true)
assert(ok,err)
return game.HttpService:JSONEncode(result)
