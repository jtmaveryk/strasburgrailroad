-- Play Solo client. Sit in a parked Rail Drive 90 with the bell off.
-- Measure actual per-frame angular speed, including the central part of each swing.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsClient())
local seat=game.Players.LocalPlayer.Character.Humanoid.SeatPart
assert(seat and not seat:GetAttribute("BellActive") and seat:GetAttribute("RailSpeed")==0)
local model=seat
while model and not model:HasTag("RailGuided90") do model=model.Parent end
local loop=seat.Parent.GOING.BellAttack.BellLoop
assert(loop.IsReady and not loop.IsPlaying and loop.Asset=="rbxassetid://6391405059")
local function track(motor)
	local zero=motor.C0
	local center,outer={},{}
	local prev
	local function sample(dt)
		local relative=(motor.Part0.CFrame*zero):ToObjectSpace(motor.Part1.CFrame*motor.C1)
		local y=select(3,relative:ToOrientation())
		if prev then
			local angle=math.abs((prev+y)*.5)
			local rate=math.abs(y-prev)/dt
			if angle<.1 then table.insert(center,rate)
			elseif angle>=.4 and angle<.5 then table.insert(outer,rate) end
		end
		prev=y
	end
	local function report()
		table.sort(center)
		table.sort(outer)
		assert(#center>5 and #outer>5)
		local bottom=center[math.ceil(#center/2)]
		local shoulder=outer[math.ceil(#outer/2)]
		assert(bottom>shoulder and center[1]>.88*bottom and center[#center]<1.12*bottom,motor.Name.." speed dip")
		assert(motor.C0==zero,"Rest pivot changed")
		return {samples=#center,slowest=center[1],fastest=center[#center],median=bottom,outerMedian=shoulder}
	end
	return sample,report
end
local bowl,bowlReport=track(model.RailEngine.Bell)
local clapper,clapperReport=track(model.RailEngine.Clapper)
seat.Controller:FireServer({Signal="B"})
local start=os.clock()
repeat
	local dt=run.RenderStepped:Wait()
	if loop.IsPlaying then bowl(dt) clapper(dt) end
until os.clock()-start>10.3
seat.Controller:FireServer({Signal="B"})
task.wait(2.2)
return game.HttpService:JSONEncode({bell=bowlReport(),clapper=clapperReport()})
