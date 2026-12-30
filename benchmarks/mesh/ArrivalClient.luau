-- Studio Play client. Begin one sample from a fixed yard camera before running
-- ArrivalServer. Wait for the server result, then pass its starts array into
-- PlayerScripts.RailArrivalSampler:Invoke(starts). Invoke({}) to cancel.
local run = game:GetService("RunService")
assert(game.PlaceId == 5690559708 and run:IsStudio() and run:IsRunning() and run:IsClient())
local player = game.Players.LocalPlayer
local scripts = player.PlayerScripts
local stats = game.Stats
local camera = workspace.CurrentCamera
local oldFrame, oldType, oldFocus = camera.CFrame, camera.CameraType, camera.Focus
local names={"N&W Class J #611","SRC 90 Present Day","Hourly Coaches","Half Hourly Coaches","Santa Fe Coaches","BoxCar Freight Set","Mixed Freight Set","Empty FlatCar Freight Set Paradise","Mixed Freight Set Paradise","FlatCar Freight Set Paradise"}
assert(not scripts:FindFirstChild("RailArrivalSampler"))
local wanted = {}
for index, name in names do
	assert(not workspace:FindFirstChild(name), "Client still has "..name)
	wanted[name] = index
end

local function now()
	return workspace:GetServerTimeNow()
end
local handle = Instance.new("BindableFunction")
handle.Name = "RailArrivalSampler"
local connections, samples, arrivals = {}, {}, {}
local saved = {
	viewport = tostring(camera.ViewportSize), quality = tostring(settings().Rendering.QualityLevel),
	clock = game.Lighting.ClockTime, brightness = game.Lighting.Brightness,
	fov = camera.FieldOfView, streaming = workspace.StreamingEnabled,
}
local lockName = "StrasburgArrivalCamera"
local closed = false
local function close()
	if closed then return end
	closed = true
	run:UnbindFromRenderStep(lockName)
	for _, connection in connections do connection:Disconnect() end
	camera.CFrame, camera.Focus, camera.CameraType = oldFrame, oldFocus, oldType
	task.defer(function() handle:Destroy() end)
end
task.delay(150, close)
local aim = Vector3.new(-350,7,1)
local yard = CFrame.lookAt(Vector3.new(-840,60,92),aim)
camera.CameraType = Enum.CameraType.Scriptable
camera.CFrame, camera.Focus = yard, CFrame.new(aim)
-- Studio can restore its camera when a command ends. Check after the
-- camera update and restore the test view only if it has changed.
local corrections = {}
local function aimed()
	return camera.CameraType == Enum.CameraType.Scriptable
		and (camera.CFrame.Position-yard.Position).Magnitude < .001
		and camera.CFrame.LookVector:Dot(yard.LookVector) > .99999
end
run:BindToRenderStep(lockName, Enum.RenderPriority.Camera.Value+1,function()
	if not aimed() then
		table.insert(corrections,now())
		camera.CameraType=Enum.CameraType.Scriptable
		camera.CFrame, camera.Focus=yard,CFrame.new(aim)
	end
end)
task.wait(2)
saved.initial = {tri = stats.SceneTriangleCount, draw = stats.SceneDrawcallCount}
local began = now()
connections[1] = workspace.ChildAdded:Connect(function(child)
	if child:IsA("Model") and wanted[child.Name] then
		table.insert(arrivals, {name = child.Name, at = now()})
	end
end)
connections[2] = run.RenderStepped:Connect(function(dt)
	samples[#samples+1] = {now(), math.round(dt*1000000), stats.SceneTriangleCount,
		stats.SceneDrawcallCount, stats.RenderCPUFrameTime*1000, stats.RenderGPUFrameTime*1000}
end)

handle.OnInvoke = function(starts)
	local finish = now()
	local lastFrame = camera.CFrame
	close()
	if not starts or #starts == 0 then return "cancelled" end
	assert(#starts == #names and starts[1] > began and finish >= starts[#starts]+3.5, "Missing arrival window")
	assert((lastFrame.Position-yard.Position).Magnitude < .001 and lastFrame.LookVector:Dot(yard.LookVector)>.99999)
	assert(tostring(camera.ViewportSize)==saved.viewport and camera.FieldOfView==saved.fov)
	local result = {setup = saved, observations = {}, arrivals = arrivals, streamed = {}, corrections=corrections,
		started=began, ended=finish}
	for i, name in names do
		local work = {name = name, us = {}}
		local final = {tri={},draw={},cpu={},gpu={}}
		for _, p in samples do
			local t = p[1] - starts[i]
			if t >= 0 and t < 3.5 then
				table.insert(work.us, p[2])
				-- Use the last second for scene counters. All frames count for pacing.
				if t >= 2.5 then
					table.insert(final.tri,p[3])
					table.insert(final.draw,p[4])
					table.insert(final.cpu,p[5])
					table.insert(final.gpu,p[6])
				end
			end
		end
		assert(#work.us > 0 and #final.tri > 0, "Empty observation")
		for field, values in final do
			table.sort(values)
			work[field] = values[math.ceil(#values*.5)]
		end
		table.insert(result.observations,work)
		local m = workspace:FindFirstChild(name)
		if m then
			table.insert(result.streamed,{name=name, id=m:GetAttribute("StockId"),
				mesh=m:GetAttribute("RailMeshVersion") or 0})
		end
	end
	return game.HttpService:JSONEncode(result)
end
handle.Parent = scripts
return game.HttpService:JSONEncode(saved)
