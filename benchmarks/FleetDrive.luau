assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsServer())
local model=workspace:FindFirstChild("SRC 90 Present Day")
local s=model:FindFirstChild("GOING",true)
local motors={}
for _,o in model:GetDescendants() do if o:IsA("HingeConstraint") and o.ActuatorType==Enum.ActuatorType.Motor then table.insert(motors,o) end end
local data={}
local start=s.Position
local old={s.Throttle,s.MaxSpeed}
for _,p in {{1,5},{0,0},{-1,5},{0,0}} do
	s.MaxSpeed=p[2] s.Throttle=p[1]
	task.wait(1.3)
	local r={s.Throttle,s.MaxSpeed,(s.Position-start).Magnitude,s.Position.Y,s.AssemblyLinearVelocity.Magnitude}
	for _,o in motors do table.insert(r,o.AngularVelocity) end
	table.insert(data,r)
end
s.MaxSpeed=old[2] s.Throttle=old[1]
return game.HttpService:JSONEncode(data)
