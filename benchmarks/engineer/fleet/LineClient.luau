-- Pause the simulated run on a tight curve. Inspect both replicated
-- castings while the live RailKnuckles renderer still controls the pair.
local run=game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsClient())
local event=assert(game.ReplicatedStorage:WaitForChild("FleetLatch",8))
local player=game.Players.LocalPlayer
local cam=workspace.CurrentCamera
local old={cam.CameraType,cam.CFrame,cam.FieldOfView}
local head=player.PlayerScripts.CouplerMotion.Head
local target
run:BindToRenderStep("FleetCamera",Enum.RenderPriority.Last.Value+50,function()
	if target and target.Parent then
		cam.CameraType=Enum.CameraType.Scriptable
		cam.FieldOfView=42
		cam.CFrame=target.CFrame*CFrame.lookAt(Vector3.new(9,1.5,0),Vector3.zero)
	end
end)
local function restore()
	target=nil
	run:UnbindFromRenderStep("FleetCamera")
	cam.CameraType,cam.CFrame,cam.FieldOfView=table.unpack(old)
end
event.Destroying:Connect(restore)
local function sample(id,index)
	local p,q
	local function ready()
		for _,part in game.CollectionService:GetTagged("MovingCoupler") do
			if part:GetAttribute("TrialLatch")==id then
				target,p=part,part
				local rope=p:FindFirstChild("RopeConstraint")
				q=rope and rope.Enabled and rope.Attachment1 and rope.Attachment1.Parent
				-- With streaming, one end may have received the other
				-- attachment first. Require a real link in either direction
				-- just as the renderer does. The server checks both.
				if not q or q==p then
					q=nil
					for _,mate in game.CollectionService:GetTagged("MovingCoupler") do
						local r=mate:FindFirstChild("RopeConstraint")
						if mate~=p and r and r.Enabled and r.Attachment1 and r.Attachment1.Parent==p then
							q=mate
							break
						end
					end
				end
				if not q then return false end
				return p:FindFirstChild("WorkingCoupler") and q:FindFirstChild("WorkingCoupler")
			end
		end
	end
	local start=os.clock()
	repeat task.wait(.03) until ready() or os.clock()-start>8
	assert(p and q and p~=q and ready(),"missing coupled castings "..id.." at "..index)
	-- Wait for the closing stroke and the final pose correction.
	task.wait(.54)
	run.PreRender:Wait()
	local function read(port)
		local h=port.WorkingCoupler.Head
		local jaw=port.WorkingCoupler.Knuckle
		local size=h.Size/head.Size
		local cf=h.CFrame*CFrame.new(-h:GetAttribute("Offset")*size)
		local scale=size.X
		local contact=cf*CFrame.new(0,0,-.088*scale)
		local tail=h.Size.Z*.5+h:GetAttribute("Offset").Z*size.Z+.088*scale
		local pocket=port.Attachment.WorldPosition-port.CFrame.ZVector*math.sign(port.Attachment.Position.Z)*tail
		local shank=contact:PointToObjectSpace(pocket)-Vector3.zAxis*tail
		local grip=cf*CFrame.new(jaw:GetAttribute("Offset")*size)
		local _,rotation=grip:ToObjectSpace(jaw.CFrame):ToAxisAngle()
		assert(h.Transparency<.1 and jaw.Transparency<.1,"invisible coupler")
		return {cf=contact,yawError=Vector2.new(shank.X,shank.Y).Magnitude,stroke=math.abs(shank.Z),
			jaw=(jaw.Position-grip.Position).Magnitude,rotation=math.abs(rotation)}
	end
	local a,b=read(p),read(q)
	local r={index=index,oneSided=p.RopeConstraint.Attachment1~=q.Attachment or q.RopeConstraint.Attachment1~=p.Attachment,
		closure=(a.cf.Position-b.cf.Position).Magnitude,alignment=math.max(a.yawError,b.yawError),
		travel=math.max(a.stroke,b.stroke),jaw=math.max(a.jaw,b.jaw),rotation=math.max(a.rotation,b.rotation)}
	assert(a.cf.LookVector:Dot(b.cf.LookVector)<-.9999,"opposed casting axes")
	return r
end
event.OnClientInvoke=function(id,index)
	if id=="restore" then restore() return true end
	local ok,r=pcall(sample,id,index)
	target=nil
	return if ok then r else {error=tostring(r)}
end
return "Line client ready"
