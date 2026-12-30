-- Disposable play client with 10 vehicles, on the same level 21 yard camera.
assert(game:GetService("RunService"):IsClient() and game:GetService("RunService"):IsStudio() and game.PlaceId==5690559708)
local camera=workspace.CurrentCamera
local before,focus,ct=camera.CFrame,camera.Focus,camera.CameraType
local frames=game:GetService("RunService").RenderStepped
local stats=game.Stats
local result={}
local originals={}
local seen=0
for _,m in workspace:GetChildren() do
	if not m:GetAttribute("StockId") then continue end
	for _,obj in m:GetDescendants() do
		if obj:IsA("Texture") and obj.Texture:match("%d+")=="321649430"
			and obj.Parent:IsA("BasePart") and obj.Transparency>=0.55 then
			originals[obj]=obj.LocalTransparencyModifier
			seen+=1
		end
	end
end
assert(seen>=300,"Expected loaded locomotives")
local function apply(origin,cutoff)
	local count=0
	for o,v in originals do
		if o.Parent then
			local hidden=(origin-o.Parent.Position).Magnitude>cutoff
			o.LocalTransparencyModifier=if hidden then 1 else v
			if hidden then count+=1 end
		end
	end
	return count
end
local ok,errorMessage=pcall(function()
	camera.CameraType=Enum.CameraType.Scriptable
	local function sample(label,origin,target,cutoff)
		local count=apply(origin,cutoff)
		camera.CFrame=CFrame.lookAt(origin,target)
		camera.Focus=CFrame.new(target)
		task.wait(.68)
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
		until t>=1.65
		local function value(series,p)
			table.sort(series)
			return series[math.ceil(#series*(p or .5))]
		end
		local passes={}
		for _,p in game:GetService("SceneAnalysisService"):GetTriangleCompositionAsync().Children do
			if p.Name=="Transparent" or p.Name=="Opaque" then passes[p.Name]={p.Sizes.Drawcalls,p.Sizes.Triangles} end
		end
		table.insert(result,{passes=passes,total=seen,hidden=count,cutoff=cutoff,view=label,fps=#ms/t,frames=#ms,median=value(ms),p95=value(ms,.95),peak=value(ms,1),cpu=value(cpu),gpu=value(gpu),draw=value(draw),tri=value(tri),rx=value(recv),world=#workspace:GetDescendants(),instances=stats.InstanceCount,mem=stats:GetTotalMemoryUsageMb(),moving=stats.MovingPrimitivesCount})
	end
	local function view(label,origin,target)
		for _,limit in {99999,175,105,99999,175,99999} do sample(label,origin,target,limit) end
	end
	view("engines",Vector3.new(-630,24,-108),Vector3.new(-683,11,-45))
	view("yard",Vector3.new(-840,60,92),Vector3.new(-350,7,1))
end)
for o,v in originals do if o.Parent then o.LocalTransparencyModifier=v end end
camera.CFrame=before camera.Focus=focus camera.CameraType=ct
if not ok then return tostring(errorMessage) end
return game.HttpService:JSONEncode(result)
