local run = game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsRunning() and run:IsServer() and #game.Players:GetPlayers()==1)
local lib=game.ServerStorage.RailroadStock
local factory=require(game.ServerScriptService.StockFactory)
local engine=workspace["90 (Engineer V2)"]
assert(engine:GetAttribute("CabTrial") and not workspace:FindFirstChild("PilotCoach"))
local seat=engine:FindFirstChild("Drive",true)
assert(seat.Occupant and seat.AssemblyLinearVelocity.Magnitude<.3)
local center,rail=.404,28.3448
local cars={["stock-026"]='SRC "Cherry Crest" Coach Car w/ regen'}
local function coupler(model, front)
	local best
	for _,p in model:GetDescendants() do
		if p.Name=="Connect" and p:IsA("BasePart") and p:GetAttribute("StockCoupler") then
			if not best or (front and p.Position.X>best.Position.X) or (not front and p.Position.X<best.Position.X) then
				best=p
			end
		end
	end
	assert(best and best.CanTouch and best:FindFirstChild("RopeConstraint") and best:FindFirstChild("Attachment"))
	return best
end
local function isWheel(p)
	return p:IsA("Part") and p.CanCollide and p.Shape==Enum.PartType.Cylinder and
		(p.Name=="Wheel Collide" or p.Name=="Collider") and p.Size.Y<5
end
local function truncate(copy,id)
	assert(cars[id] and not copy.Parent)
	local choice
	for _,child in copy:GetChildren() do
		if child:IsA("Model") then
			if child.Name==cars[id] or child:FindFirstChild(cars[id]) then
				assert(not choice)
				choice=child
			else
				child:Destroy()
			end
		end
	end
	assert(choice, "Expected single car missing")
	local top=coupler(copy,true)
	local n,y,z=0,0,0
	for _,p in copy:GetDescendants() do
		if isWheel(p) then
			n+=1
			y+=p.Position.Y-p.Size.Y*.5
			z+=p.Position.Z
		end
	end
	assert(n==8)
	-- Translate only the detached template to the clear straight. Orientations stay authored.
	copy:PivotTo(copy:GetPivot()+Vector3.new(coupler(engine,false).Position.X-9-top.Position.X,rail+.05-y/n,center-z/n))
end

local copy
for _,m in lib:GetChildren() do if m:GetAttribute("StockId")=="stock-026" then copy=m:Clone() end end
assert(copy)
truncate(copy,"stock-026")
copy.Name="PilotCoach"
copy:SetAttribute("StockId","pilot-coach")
local train=assert(factory.spawn(copy,game.Players:GetPlayers()[1]))
copy:Destroy()
task.wait(.75)
local x=coupler(train,true)
train:SetAttribute("TrialX",x.Position.X)
return tostring(x.Position).." "..tostring(coupler(engine,false).Position)
