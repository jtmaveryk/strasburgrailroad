local where="shed"
local user=game.Players.LocalPlayer
local root=user.Character.HumanoidRootPart
local level=if where=="shed" then Vector3.new(-702,5,-110) else Vector3.new(-170,5,-68)
assert(not root.Anchored and (root.Position-level).Magnitude<1 and not user.Character.Humanoid.SeatPart)
local camera=workspace.CurrentCamera
local before,focus,ct=camera.CFrame,camera.Focus,camera.CameraType
local frames=game:GetService("RunService").RenderStepped
local stats=game.Stats
local result={}
local ok,errorMessage=pcall(function()
	camera.CameraType=Enum.CameraType.Scriptable
	local function view(label,origin,target)
		camera.CFrame=CFrame.lookAt(origin,target)
		camera.Focus=CFrame.new(target)
		task.wait(1)
		local t=0
		local ms,cpu,gpu,draw,tri,recv={},{},{},{},{},{}
		frames:Wait()
		repeat
			local dt=frames:Wait()
			t+=dt
			table.insert(ms,dt*1000)
			table.insert(cpu,stats.RenderCPUFrameTime*1000)
			table.insert(gpu,stats.RenderGPUFrameTime*1000)
			table.insert(draw,stats.SceneDrawcallCount)
			table.insert(tri,stats.SceneTriangleCount)
			table.insert(recv,stats.DataReceiveKbps)
		until t>=3.5
		local function value(series,p)
			table.sort(series)
			return series[math.ceil(#series*(p or .5))]
		end
		table.insert(result,{view=label,fps=#ms/t,frames=#ms,median=value(ms),p95=value(ms,.95),peak=value(ms,1),cpu=value(cpu),gpu=value(gpu),draw=value(draw),tri=value(tri),rx=value(recv),world=#workspace:GetDescendants(),instances=stats.InstanceCount,mem=stats:GetTotalMemoryUsageMb(),moving=stats.MovingPrimitivesCount})
	end
	view("engines",Vector3.new(-630,24,-108),Vector3.new(-683,11,-45))
	view("yard",Vector3.new(-840,60,92),Vector3.new(-350,7,1))
	view("person",level+Vector3.yAxis*1.5,level+Vector3.new(35,4,63))
end)
camera.CFrame=before camera.Focus=focus camera.CameraType=ct
if not ok then return tostring(errorMessage) end
return game.HttpService:JSONEncode(result)
