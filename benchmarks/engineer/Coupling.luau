local run = game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsRunning() and run:IsServer() and #game.Players:GetPlayers()==1)
local lib=game.ServerStorage.RailroadStock
local factory=require(game.ServerScriptService.StockFactory)
local engine=workspace["90 (Engineer V2)"]
assert(engine:GetAttribute("CabTrial"))
local seat=engine:FindFirstChild("Drive",true)
assert(seat.Occupant )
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
local train=workspace.PilotCoach
local x,y=coupler(train,true),coupler(engine,false)
local connected=x.RopeConstraint.Attachment1==y.Attachment or y.RopeConstraint.Attachment1==x.Attachment
return game.HttpService:JSONEncode({connected=connected,dist=x.Position.X-train:GetAttribute("TrialX"),car=x.AssemblyLinearVelocity.X,engine=seat.AssemblyLinearVelocity.X,gear=seat:GetAttribute("Direction")})
