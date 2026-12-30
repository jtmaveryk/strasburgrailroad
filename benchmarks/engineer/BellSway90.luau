-- Play Solo client. Sit in a parked Rail Drive 90 with its bell off.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsClient())
local seat=game.Players.LocalPlayer.Character.Humanoid.SeatPart
assert(seat and not seat:GetAttribute("BellActive") and seat:GetAttribute("RailSpeed")==0)
local model=seat
while model and not model:HasTag("RailGuided90") do model=model.Parent end
local bell,clapper=model.RailEngine.Bell,model.RailEngine.Clapper
local loop=seat.Parent.GOING.BellAttack.BellLoop
assert(loop.IsReady and not loop.IsPlaying and loop.Asset=="rbxassetid://6391405059")
local rest={[bell]=bell.C0,[clapper]=clapper.C0}
local function pose(motor)
	-- Measure the visible pieces relative to their original pivots.
	local frame=(motor.Part0.CFrame*rest[motor]):ToObjectSpace(motor.Part1.CFrame*motor.C1)
	return select(3,frame:ToOrientation())
end
local peaks={}
local start=os.clock()
local frames,holds,turns,wraps=0,0,0,0
local prev,lastAngle,lastSpeed=nil,nil,0
seat.Controller:FireServer({Signal="B"})
repeat
	local dt=run.RenderStepped:Wait()
	if not loop.IsPlaying then continue end
	local pos=loop.TimePosition
	if prev and pos<prev-1 then wraps+=1 end
	prev=pos
	local y=pose(bell)
	local relative=pose(clapper)-y
	if lastAngle and math.abs(y)<.48 and math.abs(lastAngle)<.48 then
		local velocity=(y-lastAngle)/dt
		if math.abs(velocity)<.05 then holds+=1 end
		if velocity*lastSpeed<0 then turns+=1 end
		lastSpeed=velocity
	else lastSpeed=0 end
	lastAngle=y
	frames+=1
	local elapsed=pos+wraps*loop.TimeLength
	for i,beat in {.001,1.127,2.221,3.352} do
		local cycle=math.round((elapsed-beat)/loop.TimeLength)
		local delta=elapsed-beat-cycle*loop.TimeLength
		local index=4*cycle+i
		if math.abs(delta)<.11 and (not peaks[index] or math.abs(relative)>peaks[index].angle) then
			peaks[index]={angle=math.abs(relative),ms=math.round(delta*1000)}
		end
	end
until os.clock()-start>10.5
seat.Controller:FireServer({Signal="B"})
task.wait(2.2)
assert(math.abs(pose(bell))+math.abs(pose(clapper))<.001,"did not settle")
assert(wraps>=2 and holds==0 and turns==0,"check swing continuity")
return game.HttpService:JSONEncode({frames=frames,wraps=wraps,holds=holds,turns=turns,peaks=peaks})
