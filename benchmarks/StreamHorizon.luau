-- Client Play partner. Observe the server-controlled character, without streaming requests while moving.
local rs=game:GetService("RunService")
assert(rs:IsClient() and rs:IsStudio() and rs:IsRunning() and game.PlaceId==5690559708)
local stats=game.Stats
local player=game.Players.LocalPlayer
local root=player.Character.HumanoidRootPart
local cam=workspace.CurrentCamera
local cf,focus,kind=cam.CFrame,cam.Focus,cam.CameraType
local waitUntil=os.clock()+6
while not player:GetAttribute("StreamProbe") and os.clock()<waitUntil do task.wait() end
local start=assert(player:GetAttribute("StreamProbe"),"No start time")
local dt,rx,tri,draw,cpu,gpu={},{},{},{},{},{}
local ranges={0,128,256,512,768,832,896,960,1024,1088}
if workspace.StreamingTargetRadius>1024 then
	ranges={0,256,512,768,1024,1280,1536,1792,1920,2048,2176}
end
local out={radius=workspace.StreamingTargetRadius,minimum=workspace.StreamingMinRadius,misses=table.create(#ranges,0),observations=0,examples={},left=0,right=-1e8}
out.outbound=table.create(#ranges,0)
out.returning=table.create(#ranges,0)
local nextCheck=0
local function observe(x,look)
	out.observations+=1
	for i,d in ranges do
		local sample=x+look*d
		local left,right=false,false
		for _,p in workspace:GetPartBoundsInBox(CFrame.new(sample,15,0.4),Vector3.new(6,52,13)) do
			if p.Name~="MeshRail" or not p.CanCollide then continue end
			if p.Position.Z<0 then left=true else right=true end
		end
		if not left or not right then
			out.misses[i]+=1
			local leg=if look<0 then out.outbound else out.returning
			leg[i]+=1
			if #out.examples<10 then table.insert(out.examples,{x,look,d,left,right}) end
		end
	end
end
local ok,msg=pcall(function()
	cam.CameraType=Enum.CameraType.Scriptable
	repeat
		local delta=rs.RenderStepped:Wait()
		local t=workspace:GetServerTimeNow()-start
		local at=root.Position
		local look=if t<18.25 then -1 else 1
		cam.CFrame=CFrame.lookAlong(at+Vector3.new(0,6,0),Vector3.new(look,-.1,0))
		cam.Focus=CFrame.new(at+Vector3.new(90*look,0,0))
		if t>=0 and t<=36.45 then
			table.insert(dt,delta*1000)
			table.insert(rx,stats.DataReceiveKbps)
			table.insert(tri,stats.SceneTriangleCount)
			table.insert(draw,stats.SceneDrawcallCount)
			table.insert(cpu,stats.RenderCPUFrameTime*1000)
			table.insert(gpu,stats.RenderGPUFrameTime*1000)
			out.left=math.min(out.left,at.X) out.right=math.max(out.right,at.X)
			if t>=nextCheck then observe(at.X,look) nextCheck=t+0.1 end
		end
	until t>=36.45 or not player:GetAttribute("StreamProbe")
end)
cam.CFrame=cf cam.Focus=focus cam.CameraType=kind
assert(ok,msg)
assert(#dt>0)
local duration=0
for _,v in dt do duration+=v end
out.frames=#dt out.seconds=duration/1000 out.fps=#dt/out.seconds out.distances=ranges
for k,values in {dt=dt,rx=rx,tri=tri,draw=draw,cpu=cpu,gpu=gpu} do
	table.sort(values)
	out[k]={values[1],values[math.ceil(#dt*.5)],values[math.ceil(#dt*.95)],values[#dt]}
end
return game.HttpService:JSONEncode(out)
