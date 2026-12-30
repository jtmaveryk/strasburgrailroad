-- Studio Play Solo client. Inspect the real cloned cab and send packets through
-- the same seat and tool RemoteEvents as the controls. No rank overrides.
local player=game.Players.LocalPlayer
local run=game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsRunning() and run:IsClient())
local event=assert(game.ReplicatedStorage:WaitForChild("RailFleetCabTest",6))
local function waitFor(fn,label)
	local start=os.clock()
	repeat
		local result=fn()
		if result then return result end
		task.wait(.03)
	until os.clock()-start>5
	error(label)
end
local function check(role,id)
	local char=player.Character
	local human=char.Humanoid
	local tool
	local pg=player.PlayerGui
	if role=="remote" then
		tool=assert(char:WaitForChild("Train Remote",4))
		tool.Link:FireServer("Select",id)
	end
	local gui=waitFor(function()
		local car=pg:FindFirstChild("Car")
		if car and car:GetAttribute("RemoteCab")== (role=="remote") and car:GetAttribute("FiremanCab")== (role=="fireman")
			and car:FindFirstChild("RunningGear") and car.Frame:FindFirstChild("Status") and car.Frame.Status.Text~="" then return car end
	end,"no "..role.." HUD")
	task.wait(.13)
	local s=assert(gui.Frame.Seat.Value,"no seat")
	local screen=gui.Steam
	assert(s:GetAttribute("TrainId")==id,"crossed cab")
	if tool then
		assert(s==gui.RemoteState and tool:GetAttribute("SelectedId")==id,"selection")
	elseif role=="fireman" then
		assert(human.SeatPart==gui.CrewSeat.Value and gui.Fireman.Visible and not gui.Driver.Visible,"crew seat")
	else
		assert(human.SeatPart==s and s.Occupant==human,"driver seat")
	end
	local title=gui.Frame.Nameplate
	local message=gui.Frame.Status
	local label=assert(s:GetAttribute("CabRailroad"))
	assert(s:GetAttribute("PhysicsMode")=="Rail Drive" and label~="" and not label:find("Rail Drive",1,true),"duplicate name")
	assert(gui.Frame.TrainName.Text==label,"wrong name in cab")
	local heading=screen.Crew.Text
	assert(not heading:find("Rail Drive",1,true),"mode in heading")
	if role=="driver" then assert(heading==label,"driver label "..heading.." expected "..label) end
	local data={name=title.Text,display=label,heading=heading,status=message.Text,boiler=screen.BoilerTitle.Text,air=screen.AirTitle.Text}
	if not (title.TextFits and message.TextFits and gui.Frame.Consist.TextFits) then
		data.fit={name=title.TextFits,status=message.TextFits,consist=gui.Frame.Consist.TextFits}
	end
	if s:GetAttribute("WaterCapacityGal") then
		local supplies=gui.Fireman.Tending
		if role=="fireman" then
			assert(supplies.Tender.TextFits and supplies.Tender.Text:find("gal") and supplies.Tender.Text:find("lb"),"supply gauges")
			data.stores=supplies.Tender.Text
		end
		assert(supplies.Refill.Text==(if s:GetAttribute("TankEngine") then "Refill supplies" else "Refill tender"),"refill control")
	else
		assert(s:GetAttribute("Diesel") or s:GetAttribute("RequiresHelper"),"missing supplies")
	end
	if s:GetAttribute("RequiresHelper") then
		assert(not gui.Driver.Visible and not gui.Quick.Emergency.Visible and not gui.Fireman.Visible,"replica controls")
		assert(data.status:find("HELPER") and screen:FindFirstChild("Whistle") and screen:FindFirstChild("Bell"),"helper status")
	elseif role~="fireman" then
		assert(gui.Driver.Visible and not gui.Fireman.Visible,"engine controls")
		if s:GetAttribute("Diesel") then
			assert(gui.Driver.Whistle.Caption.Text=="Horn" and data.boiler=="P O W E R","diesel UI")
			local panel=gui.RunningGear
			assert(not panel.Visible,"running panel open before charge")
			assert(s:GetAttribute("FuelCapacityGal")==s:GetAttribute("FuelGallons") and s:GetAttribute("FuelGPH")==0,"diesel fuel")
			assert(panel.Title.TextFits and panel.Title.Text==s:GetAttribute("BrakeSchedule").." BRAKES","brake schedule")
			assert(panel.Refuel.Visible and panel.Rating.Text:find("gal") and panel.Rating.TextFits and panel.Refuel.TextFits,"diesel instruments")
			data.fuel=panel.Rating.Text
			data.coldLock=true
		else
			assert(not data.boiler:find("P O W E R") and not data.boiler:find("C Y L"),"steam UI")
		end
	end
	-- Check the actual first-person event in the occupied seat, including
	-- the second crew position. A remote has no camera link to a seat.
	if not tool then
		local chair=human.SeatPart
		local body=assert(chair.AssemblyRootPart)
		assert(body.Name=="RailEngine","cab root")
		local cam=workspace.CurrentCamera
		local before=cam.CameraType
		local subject,mode=cam.CameraSubject,player.CameraMode
		local head=assert(char:FindFirstChild("Head"))
		local torso=assert(char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso"))
		local headBefore,torsoBefore=head.LocalTransparencyModifier,torso.LocalTransparencyModifier
		local view=player.PlayerScripts:WaitForChild("EngineerView",2)
		assert(before~=Enum.CameraType.Scriptable,"camera still captured")
		view:Fire(chair,true)
		waitFor(function() return cam.CameraType==Enum.CameraType.Scriptable end,"cab view")
		run.RenderStepped:Wait()
		run.RenderStepped:Wait()
		local rel=body.CFrame:ToObjectSpace(cam.CFrame)
		local function round(v) return math.round(v*1000)/1000 end
		local dir=rel.LookVector
		local _,ahead=cam:WorldToViewportPoint(body.CFrame:PointToWorldSpace(Vector3.new(130,.2,0)))
		local d=(cam.CFrame.Position-chair.Position).Magnitude
		data.view={round(rel.X),round(rel.Y),round(rel.Z),round(dir.X),round(dir.Y),round(dir.Z),ahead,round(d)}
		local hidden=head.LocalTransparencyModifier==1 and torso.LocalTransparencyModifier==1
		view:Fire(chair,false)
		waitFor(function() return cam.CameraType==before end,"restore camera")
		assert(hidden,"crew rig in driver view")
		assert(cam.CameraSubject==subject and player.CameraMode==mode,"camera subject or mode")
		assert(head.LocalTransparencyModifier==headBefore and torso.LocalTransparencyModifier==torsoBefore,"crew not restored")
		data.restored=true
		assert(ahead and dir.X>.94 and d>=2 and d<5,"sight line "..game.HttpService:JSONEncode(data.view))
	end
	local function send(t) s.Controller:FireServer(t) end
	send({Action="SetDirection",Value=1})
	send({Action="Power",Value=1})
	send({Signal="H",Down=true})
	send({Signal="B"})
	if s:GetAttribute("RequiresHelper") then send({Start="Fire"}) end
	if role~="fireman" then waitFor(function() return s:GetAttribute("BellActive")==true end,"bell control") end
	task.wait(.17)
	assert(not s:GetAttribute("WhistleActive") and not s:GetAttribute("Ready") and (s:GetAttribute("Regulator") or 0)==0,"cold bypass")
	if role=="fireman" then
		assert(not s:GetAttribute("BellActive") and s:GetAttribute("FiremanAboard"),"fireman role")
		send({Start="Fire"})
		waitFor(function() return s:GetAttribute("FireLit") end,"crew cannot light fire")
	else
		assert(not s:GetAttribute("FireLit") and not s:GetAttribute("EngineRunning"),"unpowered start")
		send({Signal="B"})
		waitFor(function() return not s:GetAttribute("BellActive") end,"bell release")
	end
	if tool then
		send("Deselect")
		waitFor(function() return not tool:GetAttribute("SelectedId") and not pg:FindFirstChild("Car") end,"deselect")
	end
	return data
end
event.OnClientInvoke=function(role,id)
	local ok,result=pcall(check,role,id)
	return if ok then result else {error=tostring(result)}
end
return "Cab client ready"
