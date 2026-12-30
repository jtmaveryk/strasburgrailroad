local camera=workspace.CurrentCamera
local priorFov=camera.FieldOfView
local before,focus,ct=camera.CFrame,camera.Focus,camera.CameraType
local frames=game:GetService("RunService").RenderStepped
local stats=game.Stats
local result={}
local player=game.Players.LocalPlayer
local root=player.Character.HumanoidRootPart
local origin,anchored=root.CFrame,root.Anchored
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
		until t>=2.5
		local function value(series,p)
			table.sort(series)
			return series[math.ceil(#series*(p or .5))]
		end
		table.insert(result,{view=label,fps=#ms/t,frames=#ms,median=value(ms),p95=value(ms,.95),peak=value(ms,1),cpu=value(cpu),gpu=value(gpu),draw=value(draw),tri=value(tri),rx=value(recv),world=#workspace:GetDescendants(),instances=stats.InstanceCount,mem=stats:GetTotalMemoryUsageMb(),moving=stats.MovingPrimitivesCount})
	end
	root.Anchored=true
 camera.FieldOfView=70
 for _,spec in {{"PRR",547,55,-72,493,9,-174},{"Metroliner",1042,32,-209,1078,10,-270},{"Vintage",-524,38,32,-508,10,-44},{"Coach",1466,31,50,1498,11,1},{"SW9",-1689,35,-31,-1628,10,-79},{"Hoppers",-1848,39,50,-2007,9,110},{"HoppersBroad",-1948,50,247,-2007,9,110},{"Cabooses",-4018,74,430,-4069,36,585},{"Wagons",-19520,52,6224,-19591,17,6280},{"NW",-19786,39,5624,-19835,14,5671}} do
 local eye=Vector3.new(spec[2],spec[3],spec[4])
 local target=Vector3.new(spec[5],spec[6],spec[7])
 player:RequestStreamAroundAsync(target,8)
 root.CFrame=CFrame.new(eye+Vector3.yAxis*10)
 task.wait(1.5)
 view(spec[1],eye,target)
 end
end)
root.CFrame=origin root.Anchored=anchored
camera.CFrame=before camera.Focus=focus camera.CameraType=ct camera.FieldOfView=priorFov
if not ok then return tostring(errorMessage) end
return game.HttpService:JSONEncode(result)
