local names={"N&W Class J #611","SRC 90 Present Day","Hourly Coaches","Half Hourly Coaches","Santa Fe Coaches","BoxCar Freight Set","Mixed Freight Set","Empty FlatCar Freight Set Paradise","Mixed Freight Set Paradise","FlatCar Freight Set Paradise"}
local rs=game:GetService("RunService")
assert(rs:IsStudio() and rs:IsRunning() and rs:IsServer())
local stats=game.Stats
local t=0
local samples={}
local peak=0
while t<4 do
	local dt=rs.Heartbeat:Wait()
	t+=dt
	peak=math.max(peak,dt)
	for name,value in {physics=stats.PhysicsStepTime*1000,heartbeat=stats.HeartbeatTime*1000,tx=stats.DataSendKbps,step=dt*1000,moving=stats.MovingPrimitivesCount,contacts=stats.ContactsCount} do
		samples[name]=samples[name] or {}
		table.insert(samples[name],value)
	end
end
local result={world=#workspace:GetDescendants(),instances=stats.InstanceCount,mem=stats:GetTotalMemoryUsageMb(),stock={}}
for name,values in samples do
	table.sort(values)
	result[name]=values[math.ceil(#values*.5)]
	result[name.."95"]=values[math.ceil(#values*.95)]
	result[name.."Peak"]=values[#values]
end
for _,n in names do
	local m=workspace:FindFirstChild(n)
	if not m then continue end
	local a={name=n,parts=0,welds=0,scripts=0,collidable=0,anchored=0,hinges=0,position=tostring(m:GetPivot().Position)}
	local all=m:GetDescendants()
	a.total=#all+1
	for _,o in all do
		if o:IsA("BasePart") then
			a.parts+=1
			if o.CanCollide then a.collidable+=1 end
			if o.Anchored then a.anchored+=1 end
		elseif o:IsA("Weld") or o:IsA("WeldConstraint") or o:IsA("ManualWeld") then a.welds+=1
		elseif o:IsA("HingeConstraint") then a.hinges+=1
		elseif o.ClassName=="Script" and o.Enabled then a.scripts+=1 end
	end
	table.insert(result.stock,a)
	task.wait()
end
return game.HttpService:JSONEncode(result)
