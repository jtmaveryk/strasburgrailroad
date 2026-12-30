-- Studio Play Solo Client. Create the test-only RemoteFunction on the Play
-- server first. Simulate replicated frame translations at rest and
-- compare the visible axle poses with signed displacement over the rail.
local run=game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsClient())
local event=assert(game.ReplicatedStorage:WaitForChild("RailCarRenderTest",8))
local player=game.Players.LocalPlayer
local cam=workspace.CurrentCamera
local old={cam.CameraType,cam.CFrame,cam.FieldOfView}
local target=nil
run:BindToRenderStep("FleetCamera",Enum.RenderPriority.Last.Value+50,function()
	if target and target.Parent then
		cam.CameraType=Enum.CameraType.Scriptable
		cam.FieldOfView=31
		cam.CFrame=target.CFrame*CFrame.lookAt(Vector3.new(0,7,22),Vector3.new(0,5,0))
	end
end)
local function restore()
	target=nil
	run:UnbindFromRenderStep("FleetCamera")
	cam.CameraType,cam.CFrame,cam.FieldOfView=table.unpack(old)
end
event.Destroying:Connect(restore)

local function ready(id)
	local start=os.clock()
	repeat
		for _,unit in game.CollectionService:GetTagged("RailCoach") do
			if unit:GetAttribute("CarProbe")==id and unit:FindFirstChild("RailBody") then
				target=unit.RailBody
				return unit
			end
		end
		task.wait(.035)
	until os.clock()-start>7
	error("missing client car "..id)
end

local function test(id)
	local unit=ready(id)
	local frames,wheels={},{}
	for _,root in unit:GetChildren() do
		if not root:IsA("BasePart") or not root.Name:match("^Rail") then continue end
		frames[root]=root.CFrame
		for _,motor in root:GetChildren() do
			if not motor:IsA("Motor6D") or motor.Name~="CoachAxle" then continue end
			assert(motor.Active and motor.Part0==root and motor.Part1.Transparency<.98,"mount")
			local radius=motor:GetAttribute("Radius")
			assert(radius>1.25 and radius<2.25 and math.abs(motor.C0.Y-radius)<.005,"radius")
			assert(unit:FindFirstChild("RailFront") and unit:FindFirstChild("RailRear") and root~=unit.RailBody,"axle on body")
			assert(math.abs(motor.C0.Z)<.005,"axle off center")
			local discs={}
			for _,disc in motor.Part1.Parent:GetChildren() do
				local weld=disc:FindFirstChildWhichIsA("WeldConstraint")
				if weld and weld.Part0==motor.Part1 and disc:IsA("BasePart") then
					assert(weld.Active,"bad wheel weld")
					discs[disc]=motor.Part1.CFrame:ToObjectSpace(disc.CFrame)
				end
			end
			if motor.Part1:IsA("Part") or id:match("^stock%-028/") then
				local n=0
				for _ in discs do n+=1 end
				assert(n==2,"missing wheel disc")
			end
			table.insert(wheels,{m=motor,r=radius,discs=discs})
		end
	end
	assert(#wheels==(unit.RailBody:GetAttribute("WheelsetCount") or 0),"count")
	local row={id=id,unit=unit.Name,axles=#wheels,trucks=unit:FindFirstChild("RailFront")~=nil,worst=0,angle=0,samples=0}
	assert(#wheels==4 or #wheels==6,"missing wheelsets")
	task.wait(.11)
	local function measure(expected,actual)
		local delta=expected:ToObjectSpace(actual)
		local _,angle=delta:ToAxisAngle()
		row.worst=math.max(row.worst,delta.Position.Magnitude)
		row.angle=math.max(row.angle,math.abs(angle))
		row.samples+=1
	end
	for _,data in wheels do
		local m=data.m
		data.start=(m.Part0.CFrame*m.C0):ToObjectSpace(m.Part1.CFrame*m.C1)
	end
	for _,d in {1.8,-1.2,0} do
		for root,origin in frames do root.CFrame=origin*CFrame.new(d,0,0) end
		local start=os.clock()
		repeat
			run.PostSimulation:Wait()
			if (unit.RailBody.Position-(frames[unit.RailBody]*Vector3.new(d,0,0))).Magnitude<.005 then break end
		until os.clock()-start>.6
		run.PostSimulation:Wait()
		for _,data in wheels do
			local m=data.m
			local posed=m.Part0.CFrame*m.C0*data.start*CFrame.Angles(0,0,-d/data.r)*m.C1:Inverse()
			measure(posed,m.Part1.CFrame)
			for disc,offset in data.discs do measure(posed*offset,disc.CFrame) end
		end
	end
	return row
end
event.OnClientInvoke=function(id)
	if id=="restore" then restore() return true end
	local ok,data=pcall(test,id)
	return if ok then data else {id=id,error=tostring(data)}
end
return "Client sampler ready"
