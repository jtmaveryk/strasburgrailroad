-- Studio Play Solo Client. Create the test-only RemoteFunction on the Play
-- server first. This sampler drives the replicated odometer input at rest
-- and reads the actual moving parts back after the render and physics steps.
local run=game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsClient())
local event=assert(game.ReplicatedStorage:WaitForChild("RailFleetRenderTest",8))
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
		for _,m in workspace:GetChildren() do
			if m:GetAttribute("StockId")==id and m:GetAttribute("RailCalibration") and m:FindFirstChild("RailEngine") then
				target=m.RailEngine
				local seat=m:FindFirstChild("Drive",true)
				local proxy=seat and seat.Parent:FindFirstChild("GOING")
				if proxy and proxy:FindFirstChild("WhistleMouth") and proxy:FindFirstChild("BrakePipe") then return m,seat,proxy end
			end
		end
		task.wait(.05)
	until os.clock()-start>8
	error("no mounted client "..id)
end

local function delta(a,b)
	local rel=a:ToObjectSpace(b)
	local _,angle=rel:ToAxisAngle()
	return rel.Position.Magnitude,math.abs(angle)
end

local function test(id)
	local m,s,proxy=ready(id)
	local root=m.RailEngine
	local motors,welds={},{}
	local row={id=id,worst=0,radians=0,motors=0,visible=0,valves=0,stacks=0,drains=0,hidden={},still={}}
	for _,o in m:GetDescendants() do
		if o:IsA("Motor6D") and o:GetAttribute("Radius") then
			table.insert(motors,{m=o,turn=0})
		elseif o:IsA("WeldConstraint") and o.Part0 and o.Part1 then
			local parts=welds[o.Part0] or {}
			welds[o.Part0]=parts
			table.insert(parts,o.Part1)
		end
	end
	row.motors=#motors
	assert(row.motors>0,"no motors")
	local call=assert(proxy.WhistleMouth:FindFirstChild("SteamWhistle"))
	local bellLoop=assert(proxy.BellAttack:FindFirstChild("BellLoop"))
	local diesel=s:GetAttribute("Diesel")
	local replica=s:GetAttribute("RequiresHelper")
	local steam=not (diesel or replica)
	local radius=m:GetAttribute("RollingRadius")
	local stacks,vents,cores={}, {}, {}
	local function close(point,expect)
		assert(expect and (point.Position-expect).Magnitude<.004,point.Name.." source mismatch")
	end
	-- Check the face that actually emits particles. Attachment.LookVector
	-- alone describes only the Front face. Stacks normally use Top.
	row.emitterChecks,row.minDot=0,1
	local function checkEmission(jet,expected)
		local normal=Vector3.FromNormalId(jet.EmissionDirection)
		local axis=jet.Parent.CFrame:VectorToWorldSpace(normal)
		local dot=axis:Dot(expected.Unit)
		assert(dot>.999,jet.Parent.Name.."/"..jet.Name.." emission "..dot)
		row.emitterChecks+=1
		row.minDot=math.min(row.minDot,dot)
	end
	local up=proxy.CFrame:VectorToObjectSpace(root.CFrame.UpVector)
	for _,port in proxy:GetChildren() do
		if not port:IsA("Attachment") then continue end
		local k=port.Name
		if k=="EngineerStack" or k=="SecondStack" then
			close(port,s:GetAttribute(if k=="EngineerStack" then "StackOffset" else "SecondStack"))
			local jet=assert(port:FindFirstChild(if diesel then "DieselExhaust" else "Steam"),k)
			checkEmission(jet,up)
			checkEmission(if diesel then port.DieselPickup else port.ExhaustSteam,up)
			table.insert(stacks,jet)
		elseif k:match("^SafetyValve%d") then
			close(port,s:GetAttribute(k.."Port"))
			local axis=s:GetAttribute(k.."Axis") or up
			checkEmission(port.Steam,axis)
			checkEmission(port.ValveJet,axis)
			if id=="stock-094" then
				local v=root.CFrame:PointToObjectSpace(port.WorldPosition)
				local axis=root.CFrame:VectorToObjectSpace(port.WorldCFrame.LookVector)
				local side=if k=="SafetyValve1" then -1 else 1
				assert((v-Vector3.new(-6,12.43,.08+side*1.82)).Magnitude<.005,"Porter pop valve seat")
				assert(axis.Y>.90 and axis.Z*side>.42 and math.abs(axis.X)<.01,"Porter pop valve lean")
				for _,jet in {port.Steam,port.ValveJet} do
					assert(jet.EmissionDirection==Enum.NormalId.Front,"Porter valve direction")
				end
			end
			table.insert(vents,port.Steam)
			table.insert(cores,port.ValveJet)
		elseif k=="CylinderDrain" or k=="RearCylinderDrain" then
			local stem=if k=="CylinderDrain" then "DrainPort" else "RearDrainPort"
			local z=if (port.Position-s:GetAttribute(stem.."-1")).Magnitude<.004 then "-1" else "1"
			close(port,s:GetAttribute(stem..z))
			assert(port.WorldCFrame.LookVector.Y<0,"drain points upward")
			local lead=if k=="CylinderDrain" then .57 else -.57
			checkEmission(port.Steam,s:GetAttribute("DrainAxis"..z)+s:GetAttribute("NoseAxis")*lead)
			row.drains+=1
		elseif k=="WhistleMouth" or k=="BellAttack" then
			close(port,s:GetAttribute(if k=="WhistleMouth" then "WhistlePort" else "BellPort"))
			if steam and k=="WhistleMouth" then checkEmission(port.WhistleSteam,s:GetAttribute("WhistleAxis")) end
		elseif k=="AirPump" and steam then
			close(port,s:GetAttribute("AirPumpPort"))
			-- The compressor sound also has an AudioEmitter named Steam.
			checkEmission(assert(port:FindFirstChildOfClass("ParticleEmitter")),up)
		end
	end
	row.stacks,row.valves=#stacks,#vents
	assert(#stacks==(if replica then 0 elseif s:GetAttribute("SecondStack") then 2 else 1),"stack count")
	assert(#vents==(if steam then s:GetAttribute("ValveCount") else 0) and #cores==#vents,"safety count")
	assert(row.drains==(if steam then 4 else 0),"drain count")
	if steam then
		assert(proxy:FindFirstChild("AirPump") and proxy:FindFirstChild("FireboxDoor"),"missing firebox")
		s:SetAttribute("FireLit",true)
		s:SetAttribute("Heat",88)
		s:SetAttribute("Pressure",100)
		s:SetAttribute("SafetyValves",1)
	elseif diesel then
		s:SetAttribute("EngineRunning",true)
		s:SetAttribute("Effort",0)
		s:SetAttribute("EngineRPM",if #stacks==2 then 400 else 275)
	end
	if not steam then
		assert(not proxy:FindFirstChild("AirPump") and not proxy:FindFirstChild("FireboxDoor") and not proxy:FindFirstChild("CylinderSteamPort"),"steam equipment")
	end
	local function visible(o)
		return o.Transparency<.98 and o.LocalTransparencyModifier<.98
	end
	local jet=proxy.WhistleMouth:FindFirstChild("WhistleSteam")
	assert((jet~=nil)==steam,"whistle port")
	if steam then
		assert(proxy.WhistleMouth.CFrame.LookVector:Dot(s:GetAttribute("WhistleAxis"))>.999,"whistle axis")
	end
	if not steam then s:SetAttribute("AirPSI",90) end
	local prime=if diesel then assert(proxy.EngineerStack:FindFirstChild("PrimeMover")) else nil
	local second=if not diesel then nil elseif #stacks==2 then proxy.SecondStack.RearPrimeMover else proxy.EngineerStack.PrimeMoverRun
	-- Wait for first-use streaming separately. The production loop retries
	-- IsReady each tick. Do not retrigger EngineRunning to make this pass.
	local mounted=os.clock()
	while not (call.IsReady and bellLoop.IsReady and (not prime or prime.IsReady and second.IsReady)) do
		assert(os.clock()-mounted<10,"stream prompt, bell or engine audio")
		task.wait(.04)
	end
	row.audioWaitSeconds=os.clock()-mounted
	-- Inspect both the returned cord and the actual yoke parts. Some
	-- variants have only a cord. Leave the cast-in bells alone.
	local yoke,clapper=root:FindFirstChild("Bell"),root:FindFirstChild("Clapper")
	local function bellPose(joint)
		return (joint.Part0.CFrame*joint.C0):ToObjectSpace(joint.Part1.CFrame*joint.C1)
	end
	local function bellAngle(joint)
		local _,angle=bellPose(joint):ToAxisAngle()
		return math.abs(angle)
	end
	assert((yoke~=nil)==(clapper~=nil),"incomplete bell linkage")
	local spans=0
	for _,part in m:GetDescendants() do
		if part:IsA("RopeConstraint") and part.Name=="BellRope" then
			assert(part.Visible and part.Attachment0 and part.Attachment1,"disconnected bell rope")
			spans+=1
		end
	end
	local grip,rest
	row.cordSpans=spans
	local function sampleBell()
		if yoke then
			row.swing=math.max(row.swing or 0,bellAngle(yoke))
			row.strike=math.max(row.strike or 0,bellAngle(clapper))
		end
		if grip then row.cordTravel=math.max(row.cordTravel or 0,(grip.Position-rest).Magnitude) end
	end
	local visibleMotion={}
	local variable=(m:GetAttribute("ValveLinks") or 0)>0
	local angles={0,math.pi*.5,math.pi,math.pi*1.5,-math.pi*.34,0}
	if variable then
		table.insert(angles,-math.pi*.5)
		table.insert(angles,math.pi*.52)
		table.insert(angles,0)
	end
	local direction={0,1,1,1,0,-1,-1,-1,0}
	local cutoff={75,75,75,25,75,75,75,30,75}
	for idx,angle in angles do
		if variable then
			s:SetAttribute("Direction",direction[idx])
			s:SetAttribute("CutoffPct",cutoff[idx])
		end
		if idx==2 then
			s:SetAttribute("WhistleStart",workspace:GetServerTimeNow())
			s:SetAttribute("WhistleActive",true)
			if steam then s:SetAttribute("SafetyValves",2) end
			if diesel then
				s:SetAttribute("EngineRPM",if #stacks==2 then 1000 else 800)
				s:SetAttribute("Effort",20)
			end
		elseif idx==3 then
			s:SetAttribute("WhistleActive",false)
			s:SetAttribute("BellStart",workspace:GetServerTimeNow())
			s:SetAttribute("BellActive",true)
		elseif idx==5 then
			s:SetAttribute("BellActive",false)
		end
		root:SetAttribute("Odometer",Vector3.new(angle*radius,angle*radius,0))
		local waitAt=if variable then .54 else .43
		if idx==3 or idx==4 then
			local start=os.clock()
			repeat run.PostSimulation:Wait() sampleBell() until os.clock()-start>=waitAt
		else
			task.wait(waitAt)
		end
		if idx==1 and spans>0 then
			grip=assert(root:FindFirstChild("BellPull1"),"missing pull")
			rest=grip.Position
		end
		run.Heartbeat:Wait()
		run.RenderStepped:Wait()
		for _,d in motors do
			local o=d.m
			local actual=(o.Part0.CFrame*o.C0):ToObjectSpace(o.Part1.CFrame*o.C1)
			local p,a=delta(o.Transform,actual)
			row.worst=math.max(p,row.worst)
			row.radians=math.max(a,row.radians)
			if idx==1 then
				d.base=actual
				local part=o.Part1
				if not visible(part) then
					for _,v in welds[part] or {} do if visible(v) then part=v break end end
				end
				if visible(part) then
					d.visible=part
					d.initial=o.Part0.CFrame:ToObjectSpace(part.CFrame)
				else
					table.insert(row.hidden,o.Name.." / "..o.Part1.Name)
				end
			else
				local diff,rad=delta(d.base,actual)
				d.turn=math.max(d.turn,diff,rad)
				if d.visible then
					local c,b=delta(d.initial,o.Part0.CFrame:ToObjectSpace(d.visible.CFrame))
					if c>.002 or b>.002 then visibleMotion[d]=true end
				end
				if o.Name=="Driver" or o.Name=="RailAxle" then
					local expected=CFrame.Angles(0,0,-angle*radius/o:GetAttribute("Radius"))
					local _,angleError=delta(expected,actual)
					assert(angleError<.025,o.Name.." angle "..angleError)
				end
			end
		end
		if idx==1 then
			local up=0
			for _,j in vents do if j.Enabled then up+=1 end end
			assert(up==#vents/2,"first valve stage")
			if prime then
				assert(prime.IsPlaying and prime.Volume>0,"silent diesel start")
				row.idlePitch=prime.PlaybackSpeed
				row.idleGain=prime.Volume
				row.pickupPipes=0
				for _,j in stacks do assert(not j.Parent.DieselPickup.Enabled,"excess smoke at idle") end
				s:SetAttribute("Regulator",8)
				task.wait(.28)
				for _,j in stacks do
					assert(j.Parent.DieselPickup.Enabled,"no pickup under load")
					row.pickupPipes+=1
				end
			end
			assert(not jet or not jet.Enabled,"spurious whistle plume")
		elseif idx==2 then
			assert(call.IsPlaying and call.Volume>0,"silent signal")
			assert(not jet or jet.Enabled,"missing whistle plume")
			if prime then
				assert(second.IsPlaying and second.Volume>0,"silent loaded diesel")
				row.loadPitch=prime.PlaybackSpeed
				row.loadGain=second.Volume
				row.runPitch=second.PlaybackSpeed
				assert(row.loadPitch>row.idlePitch,"fixed pitch")
				for _,j in stacks do assert(not j.Parent.DieselPickup.Enabled,"pickup at rated rpm") end
			end
			for _,j in stacks do assert(j.Enabled,"no stack output") end
			for _,j in vents do assert(j.Enabled,"no safety") end
			for _,j in cores do assert(j.Enabled,"no valve jet") end
			s:SetAttribute("FireLit",false)
			s:SetAttribute("EngineRunning",false)
			s:SetAttribute("SafetyValves",0)
		elseif idx==4 then
			assert(not jet or not jet.Enabled,"stuck whistle plume")
			assert(bellLoop.IsPlaying and bellLoop.Volume>0,"silent bell")
			for _,j in stacks do assert(not j.Enabled,"stack stuck") end
			for _,j in vents do assert(not j.Enabled,"safety stuck") end
			for _,j in cores do assert(not j.Enabled,"jet stuck") end
		end
	end
	for _,d in motors do
		if visibleMotion[d] then row.visible+=1 end
		if d.turn<.002 or (d.visible and not visibleMotion[d]) then table.insert(row.still,d.m.Name.." / "..d.m.Part1.Parent.Name.." / "..tostring(d.m:GetAttribute("ValveIndex")).." / "..string.format("%.5f",d.turn)) end
	end
	if yoke then
		assert(row.swing>.08 and row.strike>.08,"frozen bell or clapper")
		row.bellRest=math.max(bellAngle(yoke),bellAngle(clapper))
		assert(row.bellRest<.01,"bell did not return")
	end
	if grip then
		row.cordRest=(grip.Position-rest).Magnitude
		assert(row.cordTravel>.02 and row.cordRest<.01,"cord stroke")
	end
	if prime then assert(not prime.IsPlaying and not second.IsPlaying,"diesel sound while off") end
	row.samples=#angles
	row.errors={}
	if #row.hidden>0 or #row.still>0 or row.visible~=row.motors then table.insert(row.errors,"motion") end
	if row.worst>.001 or row.radians>.0015 then table.insert(row.errors,"motor pose") end
	row.missingAudio={}
	row.audio=0
	for _,o in proxy:GetDescendants() do
		if o:IsA("AudioPlayer") then
			row.audio+=1
			if not o.IsReady then table.insert(row.missingAudio,o.Name.." "..tostring(o.Asset)) end
		end
	end
	local bell=assert(proxy.BellAttack:FindFirstChild("BellLoop"),"missing bell")
	local whistle=assert(proxy.WhistleMouth:FindFirstChild("SteamWhistle"),"missing whistle")
	row.bell=tostring(bell.Asset)
	row.whistle=tostring(whistle.Asset)
	row.bellLoaded=bell.IsReady
	row.whistleLoaded=whistle.IsReady
	if not row.bellLoaded or not row.whistleLoaded or #row.missingAudio>0 then table.insert(row.errors,"audio") end
	return row
end
event.OnClientInvoke=function(id)
	if id=="restore" then restore() return true end
	local ok,data=pcall(test,id)
	return if ok then data else {id=id,error=tostring(data)}
end
return "Client sampler ready"
