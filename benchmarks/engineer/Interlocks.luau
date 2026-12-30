-- Play Solo client. Start a disposable 90 V2 or 765, with the brakes set,
-- on clear track. Sit as engineer or select it on the Train Remote.
-- This moves the engine briefly. Never run on a live server.
local run=game:GetService("RunService")
local players=game:GetService("Players")
assert(run:IsStudio() and run:IsClient() and run:IsRunning() and #players:GetPlayers()==1)
local gui=players.LocalPlayer.PlayerGui
local car=gui.Car
assert(car:GetAttribute("EngineerV2") and not car:GetAttribute("FiremanCab"))
local seat=car.Frame.Seat.Value
local remote=car:GetAttribute("RemoteCab")
local function speed()
	return if remote then seat:GetAttribute("Speed") else seat.AssemblyLinearVelocity.Magnitude
end
assert(speed()<.4 and seat:GetAttribute("Ready") and seat:GetAttribute("Direction")==0)
assert(seat:GetAttribute("Brake")==4 and not seat:GetAttribute("Emergency") and not seat:GetAttribute("YardHold"))
local function trial()
	local ctl=seat.Controller
	local function act(a,v) ctl:FireServer({Action=a,Value=v}) end
	local function get(k) return seat:GetAttribute(k) end
	local function waitFor(f)
	 local now=os.clock()
	 repeat task.wait(.07) until f() or os.clock()-now>8
	 assert(f(),gui.Car.Frame.Status.Text)
	end
	act("RevDn")
	for i=1,4 do act("BlendUp") task.wait(.12) end
	waitFor(function() return not get("PowerLocked") end)
	act("Power",.5)
	waitFor(function() return get("Regulator")==4 end)
	ctl:FireServer({Start="Independent",Value=.75})
	waitFor(function() return get("Independent")==6 and get("Regulator")==0 end)
	act("Power",.875)
	task.wait(.55)
	assert(get("Regulator")==0)
	ctl:FireServer({Start="Independent",Value=0})
	waitFor(function() return not get("PowerLocked") end)
	assert(get("Regulator")==0)
	act("Emergency")
	waitFor(function() return get("Emergency") and speed()<.6 end)
	act("BlendUp")
	task.wait(.55)
	assert(get("Emergency"))
	act("Release")
	waitFor(function() return not get("Emergency") and not get("PowerLocked") end)
	assert(get("Regulator")==0)
	return {get("Brake"),get("Independent"),get("Regulator"),get("Direction"),get("Emergency"),get("BrakePipePSI")}
end
local ok,result=pcall(trial)
if seat and seat.Parent then
	seat.Controller:FireServer({Action="Brake",Value=1})
	seat.Controller:FireServer({Action="Neutral"})
end
assert(ok,result)
return result
