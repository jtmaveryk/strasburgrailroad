local camera = workspace.CurrentCamera
local cf,focus,ct = camera.CFrame,camera.Focus,camera.CameraType
local player = game.Players.LocalPlayer
local root=player.Character.HumanoidRootPart
local start=root.CFrame
local saved=root.Anchored
local stats=game.Stats
local sa=game:GetService("SceneAnalysisService")
local rs=game:GetService("RunService")
local points={{"spawn",630,28,26},{"station",255,11,-39},{"gift shop",-403,11,-80},{"engines",-726,15,-73},{"freight",-949,11,68},{"hoppers",-1970,12,110},{"red caboose",-3933,35,65},{"Esbenshade",-10014,35,-13},{"Leamans",-19803,14,5564},{"Paradise",-17195,21,9062},{"turntable",954,24,-335}}
local results={}
local function quantile(a,f)
	table.sort(a)
	return a[math.max(1,math.ceil(#a*f))]
end
local ok,msg=pcall(function()
	camera.CameraType=Enum.CameraType.Scriptable
	root.Anchored=true
	for _,p in points do
		local origin=Vector3.new(p[2],p[3],p[4])
				local t=os.clock()
		if workspace.StreamingEnabled then player:RequestStreamAroundAsync(origin, 6) end
		local request=(os.clock()-t)*1000
		root.CFrame=CFrame.new(origin-Vector3.yAxis*4)
		task.wait(1.4)
		for dirIndex,dir in {Vector3.xAxis,-Vector3.xAxis,Vector3.zAxis,-Vector3.zAxis} do
		camera.CFrame=CFrame.lookAlong(origin,dir-Vector3.yAxis*.04)
		camera.Focus=CFrame.new(origin+dir*55)
		task.wait(0.45)
		local d,cpu,gpu,physics,heartbeat,draw,tri,rx,tx={},{},{},{},{},{},{},{},{}
		local elapsed=0
		rs.RenderStepped:Wait()
		repeat
			local dt=rs.RenderStepped:Wait()
			elapsed+=dt
			table.insert(d,dt*1000)
			table.insert(cpu,stats.RenderCPUFrameTime*1000)
			table.insert(gpu,stats.RenderGPUFrameTime*1000)
			table.insert(physics,stats.PhysicsStepTime*1000)
			table.insert(heartbeat,stats.HeartbeatTime*1000)
			table.insert(draw,stats.SceneDrawcallCount)
			table.insert(tri,stats.SceneTriangleCount)
			table.insert(rx,stats.DataReceiveKbps)
			table.insert(tx,stats.DataSendKbps)
		until elapsed>=1.05
		local data={name=p[1],dir=({"+X","-X","+Z","-Z"})[dirIndex],frames=#d,fps=#d/elapsed,median=quantile(d,.5),p95=quantile(d,.95),worst=quantile(d,1),cpu=quantile(cpu,.5),gpu=quantile(gpu,.5),physics=quantile(physics,.5),heartbeat=quantile(heartbeat,.5),draw=quantile(draw,.5),tri=quantile(tri,.5),rx=quantile(rx,.5),tx=quantile(tx,.5),memory=stats:GetTotalMemoryUsageMb(),instances=stats.InstanceCount,world=#workspace:GetDescendants(),parts=stats.PrimitivesCount,moving=stats.MovingPrimitivesCount,request=request}
		local passes=sa:GetTriangleCompositionAsync()
		for _,v in passes.Children do data[v.Name]={v.Sizes.Drawcalls,v.Sizes.Triangles} end
		table.insert(results,data)
		end
	end
end)
if workspace.StreamingEnabled then pcall(function() player:RequestStreamAroundAsync(start.Position,6) end) end
root.CFrame=start root.Anchored=saved
camera.CFrame=cf camera.Focus=focus camera.CameraType=ct
if not ok then return tostring(msg) end
return game.HttpService:JSONEncode({results,tostring(camera.ViewportSize),camera.FieldOfView,workspace.StreamingEnabled})
