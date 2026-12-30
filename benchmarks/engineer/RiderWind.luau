-- Solo Studio Play client, seated in a parked enclosed car in the open.
-- Simulates movement locally. Restores speed, truck marker and camera.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsClient())
local char=game.Players.LocalPlayer.Character
local seat=char.Humanoid.SeatPart
assert(seat,"Sit in a parked, closed Rail Drive passenger car")
local unit=seat.Parent
while unit and not unit:HasTag("RailCoach") do unit=unit.Parent end
local body=unit.RailBody
assert(body:GetAttribute("OpenAir")==false and (body:GetAttribute("RailSpeed") or 0)==0)
local bus=game.SoundService.EngineerV2Audio
local cam=workspace.CurrentCamera
local orig,mode=cam.CFrame,cam.CameraType
local starting=body:GetAttribute("RailSpeed")
local offset=CFrame.new(0,10,0)
local logs={}
local wind=bus.CoachSlipstream
local mark
for _,o in body.Parent:GetDescendants() do if o:HasTag("WheelTruck") then mark=o break end end
assert(mark,"Choose a car with WheelTruck markers")
local zero=mark.CFrame
local function check(name,view,speed)
	offset=view
	body:SetAttribute("RailSpeed",speed)
	task.wait(1.9)
	local eq=mark.Parent:FindFirstChild("JointMuffle",true)
	table.insert(logs,string.format("%s wind %.3f walls %.1f joint %s seat %s",name,wind.Volume,bus.CoachWalls.HighGain,tostring(eq and eq.HighGain),tostring(char.Humanoid.SeatPart)))
	return eq
end
local function test()
	cam.CameraType=Enum.CameraType.Scriptable
	run:BindToRenderStep("RiderWindCheck",3000,function()
		cam.CFrame=body.CFrame*offset
		-- Exercise the actual WheelTruck joint/squeal graph on parked stock.
		mark.CFrame=zero*CFrame.new(4*math.sin(os.clock()*6),0,0)
	end)
	local close=CFrame.new(0,10,0)
	local far=CFrame.new(0,44,78)
	local eq=check("inside",close,36)
	assert(eq and eq.HighGain< -13 and eq.MidGain< -7 and wind.Volume<.025,"inside")
	assert(eq.Parent.RailJoint1.Wire.TargetInstance==eq and eq.Parent.FlangeSqueal.Wire.TargetInstance==eq.Parent.ToneContact,"routing")
	eq=check("beside",CFrame.new(0,11,11),36)
	assert(eq.HighGain==0 and wind.IsPlaying and wind.Volume>.04 and wind.Volume<.075 and bus.CoachWalls.HighGain==0,"beside")
	eq=check("far reverse",far,-36)
	assert(eq.HighGain==0 and wind.IsPlaying and wind.Volume>.04 and wind.Volume<.075,"far reverse")
	check("stopped",far,0)
	assert(not wind.IsPlaying,"stop")
	assert(char.Humanoid.SeatPart==seat)
	body:SetAttribute("OpenAir",true)
	eq=check("open",close,36)
	assert(eq.HighGain==0 and wind.IsPlaying and wind.Volume>.04 and wind.Volume<.075,"open")
	body:SetAttribute("OpenAir",false)
	eq=check("return",close,36)
	assert(eq.HighGain< -13 and wind.Volume<.025,"return")
end
local ok,err=pcall(test)
run:UnbindFromRenderStep("RiderWindCheck")
cam.CFrame,cam.CameraType=orig,mode
mark.CFrame=zero
body:SetAttribute("OpenAir",false)
body:SetAttribute("RailSpeed",starting)
assert(ok,tostring(err).."\n"..table.concat(logs,"\n"))
return table.concat(logs,"\n")
