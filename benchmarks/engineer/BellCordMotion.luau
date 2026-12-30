-- Play Solo client. Sit in a parked Rail Drive engine with its bell off.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsClient())
local seat=game.Players.LocalPlayer.Character.Humanoid.SeatPart
assert(seat and not seat:GetAttribute("BellActive") and seat:GetAttribute("RailSpeed")==0)
local model=seat
while model and not model:HasTag("RailGuided90") do model=model.Parent end
local pull=assert(model.RailEngine:FindFirstChild("BellPull1"),"Missing cab pull")
local home=pull.Position
local spans,tail={},nil
for _,r in model:GetDescendants() do
	if r.Name=="BellRope" then
		spans[r]={rest=r.Length,lo=math.huge,hi=0}
	elseif r.Name=="BellPull" and r.Attachment1==pull then
		tail=r
	end
end
assert(tail and next(spans))
local free=tail.Length
local travel,errorMax,frames=0,0,0
local function toggle() seat.Controller:FireServer({Signal="B"}) end
toggle()
task.wait(.5)
assert(seat:GetAttribute("BellActive"))
local started=os.clock()
repeat
	run.RenderStepped:Wait()
	local delta=tail.Length-free
	for rope,span in spans do
		local length=rope.Length
		delta+=length-span.rest
		span.lo=math.min(span.lo,length)
		span.hi=math.max(span.hi,length)
	end
	travel=math.max(travel,(pull.Position-home).Magnitude)
	errorMax=math.max(errorMax,math.abs(delta))
	frames+=1
until os.clock()-started>2.45
toggle()
task.wait(2.2) -- No. 90 coasts to rest after the last pull.
assert(not seat:GetAttribute("BellActive") and (pull.Position-home).Magnitude<.001)
assert(travel>.05 and errorMax<.001 and tail.Length==free)
local ranges={}
for rope,span in spans do
	assert(rope.Length==span.rest and span.hi-span.lo>.003,"Check "..rope:GetFullName())
	table.insert(ranges,span.hi-span.lo)
end
return game.HttpService:JSONEncode({frames=frames,travel=travel,lengthError=errorMax,ranges=ranges})
