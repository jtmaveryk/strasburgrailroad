-- Play Solo client, with TowPrepare running on Server. All power, whistle,
-- startup and brake changes below use the installed seat RemoteEvent.
local rs=game:GetService("RunService")
assert(game.PlaceId==5690559708 and rs:IsRunning() and rs:IsStudio() and rs:IsClient())
local pl=game.Players.LocalPlayer
local event=assert(game.ReplicatedStorage:WaitForChild("FleetTow",6))
local function waitFor(fn,limit,label)
	local t=os.clock()
	repeat
		local result=fn()
		if result then return result end
		task.wait(.04)
	until os.clock()-t>limit
	error(label)
end
local function round(x) return math.round(x*100)/100 end

local function tow(key,dummy,port,dir)
	local gui=assert(pl.PlayerGui:WaitForChild("Car",5),"cab")
	local s=gui.Frame.Seat.Value
	assert(s:GetAttribute("TrainId")==key and pl.Character.Humanoid.SeatPart==s,"seat mismatch")
	local d=dummy:FindFirstChild("Drive",true)
	assert(d:GetAttribute("RequiresHelper") and not d:GetAttribute("HelperConnected"),"solo")
	local function a(k) return s:GetAttribute(k) end
	local function b(k) return d:GetAttribute(k) end
	local function mph() return (a("RailSpeed") or 0)*56/12/6.4*3600/5280 end
	local function start(k,v) s.Controller:FireServer({Start=k,Value=v}) end
	local function act(k,v) s.Controller:FireServer({Action=k,Value=v}) end
	local function stopped(psi,pipe)
		local engine=a("CylinderPSI")
		local applied=if pipe==0 then engine>=68 and engine<=77 else engine==psi
		return mph()==0 and b("RailSpeed")==0 and applied and b("CylinderPSI")==psi
			and a("BrakePipePSI")==pipe and b("BrakePipePSI")==pipe and a("CarCylinderPSI")==psi
	end
	local function release()
		if a("Emergency") then act("Release") else act("Brake",0) end
		waitFor(function() return not a("PowerLocked") and a("BrakePipePSI")==90 and a("CylinderPSI")==0 end,15,"release")
	end
	local function powerless()
		assert(not b("Ready") and b("Regulator")==0 and b("RimForceLbf")==0 and not b("BoilerPSI") and not b("EngineRunning"),"powered display")
	end
	local report={}
	start("Fire")
	if not a("Diesel") then
		waitFor(function() return (a("BoilerPSI") or 0)>=20 end,12,"fire")
		start("Blower")
		waitFor(function() return (a("BoilerPSI") or 0)>=70 end,15,"blower")
		start("Pump")
	end
	waitFor(function() return a("Ready") end,38,"charge")
	act("SetDirection",if dir>0 then 1 else 0)
	release()
	local before=dummy.RailEngine.Position
	act("Power",.125)
	waitFor(function() return b("HelperConnected") and a("Cars")==1 end,15,"coupling")
	report.contact=round(mph())
	assert(math.abs(report.contact)<4,"pickup speed")
	waitFor(function()
		return a("Engines")==1 and a("EnginesReady")==1 and a("LimitMPH")==20 and b("LimitMPH")==20
	end,.75,"helper limit")
	report.limit=a("LimitMPH")
	powerless()
	waitFor(function() return not a("PowerLocked") and b("BrakePipePSI")==90 and b("AirPSI")>=85 end,6,"air hose")
	local joints={}
	for _,j in dummy:GetDescendants() do
		if j:IsA("Motor6D") and j:GetAttribute("Radius") then joints[j]=j.Part0.CFrame:ToObjectSpace(j.Part1.CFrame) end
	end
	-- Roll the unpowered car under helper control. Compare the angular
	-- change of each visible wheel with the position change of the car.
	local function roll(sign)
		act("Power",.125)
		local function angle(j)
			local x=(j.Part0.CFrame*j.C0):ToObjectSpace(j.Part1.CFrame*j.C1).RightVector
			return -math.atan2(x.Y,x.X)
		end
		local axles={}
		for j in joints do
			if j.Name=="Driver" then table.insert(axles,{motor=j,last=angle(j),arc=0}) end
		end
		assert(#axles==dummy:GetAttribute("PoweredAxles"),"replica axle count")
		local begin,first=os.clock(),dummy.RailEngine.CFrame
		local samples,largest,slip=0,0,0
		repeat
			rs.PostSimulation:Wait()
			assert(os.clock()-begin<12 and sign*mph()>2 and b("HelperConnected"),"replica roll")
			powerless()
			samples+=1
			if b("Slipping") then slip+=1 end
			for _,w in axles do
				local current=angle(w.motor)
				local delta=current-w.last
				local step=math.atan2(math.sin(delta),math.cos(delta))
				w.arc+=step
				w.last=current
				largest=math.max(largest,math.abs(step))
			end
		until sign*axles[1].arc>=3.12*math.pi*2
		local function precise(x) return math.round(x*10000)/10000 end
		local wheels={}
		for _,w in axles do
			local r=w.motor:GetAttribute("Radius")
			table.insert(wheels,{"D",precise(r),precise(w.arc),precise(r*w.arc)})
		end
		return {wheels=wheels,samples=samples,maxStep=round(largest),slip=slip,
			studs=precise(first:PointToObjectSpace(dummy.RailEngine.Position).X)}
	end
	act("Power",.625)
	waitFor(function() return mph()*dir>6 end,15,"towing")
	report.speed=round(mph())
	report.travel=round((dummy.RailEngine.Position-before).Magnitude*56/12/6.4)
	report.air=b("BrakePipePSI")
	report.load=a("TrailingWeightLb")
	report.moving=0
	for j,cf in joints do
		local delta=cf:ToObjectSpace(j.Part0.CFrame:ToObjectSpace(j.Part1.CFrame))
		local _,angle=delta:ToAxisAngle()
		if math.abs(angle)>.001 or delta.Position.Magnitude>.002 then report.moving+=1 end
	end
	assert(report.moving>0 and report.travel>1 and a("RimForceLbf")>0 and math.abs(b("RailSpeed")-a("RailSpeed"))<.25,"tow travel")
	powerless()
	report[if dir>0 then "rollForward" else "rollReverse"]=roll(dir)
	act("Brake",1)
	waitFor(function() return stopped(64,64) end,22,"service with trailer")
	report.service=b("CylinderPSI")
	act("SetDirection",if dir>0 then 0 else 1)
	release()
	act("Power",.625)
	waitFor(function() return mph()*dir< -6 end,15,"return")
	report.returnSpeed=round(mph())
	powerless()
	report[if dir>0 then "rollReverse" else "rollForward"]=roll(-dir)
	act("Emergency")
	waitFor(function() return stopped(77,0) and b("Emergency") end,22,"dump with trailer")
	report.dump=b("CylinderPSI")
	release()
	waitFor(function() return b("AirPSI")==90 and b("BrakePipePSI")==90 end,14,"recharge")
	-- Displayed pressures are rounded to the nearest pound. Let the
	-- remaining half pound charge before asking for a full 64 psi.
	task.wait(.35)
	act("SetDirection",.5)
	act("Brake",1)
	waitFor(function() return stopped(64,64) end,14,"park")
	assert(port.RopeConstraint.Attachment1~=port.Attachment and b("HelperConnected"),"lost coupling")
	powerless()
	return report
end

local function cut(key,dummy,port)
	local tool=assert(pl.Character:WaitForChild("Train Remote",3),"tool")
	tool.Link:FireServer("Select",key)
	local gui=waitFor(function()
		local card=pl.PlayerGui:FindFirstChild("Car")
		if card and card:GetAttribute("RemoteCab") and card.Frame:FindFirstChild("Status") and card.Frame.Status.Text:find("TOWED") then return card end
	end,6,"towed HUD")
	local s=gui.RemoteState
	local d=dummy:FindFirstChild("Drive",true)
	local function send(t) s.Controller:FireServer(t) end
	assert(s:GetAttribute("TrainId")==key and s:GetAttribute("HelperConnected") and s:GetAttribute("AirPSI")>=40,"no parked air")
	assert(not gui.Driver.Visible and gui.Frame.Status.TextFits,"helper controls")
	send({Start="Fire"})
	send({Action="SetDirection",Value=1})
	send({Action="Power",Value=1})
	send({Signal="H",Down=true})
	waitFor(function() return d:GetAttribute("WhistleActive") and d.Parent.GOING.WhistleMouth.SteamWhistle.IsPlaying end,5,"air signal")
	assert(not d:GetAttribute("Ready") and d:GetAttribute("Regulator")==0 and d:GetAttribute("RailSpeed")==0,"remote bypass")
	local before=gui.Frame.Status.Text
	game.ReplicatedStorage.UncoupleStock:FireServer(port)
	waitFor(function()
		return not d:GetAttribute("HelperConnected") and gui.Frame.Status.Text:find("HELPER REQUIRED")
			and not d:GetAttribute("WhistleActive") and d:GetAttribute("AirPSI")==0
	end,6,"uncouple")
	send({Action="Power",Value=1})
	send({Signal="H",Down=true})
	task.wait(.34)
	assert(not d:GetAttribute("WhistleActive") and not d:GetAttribute("Ready") and d:GetAttribute("RailSpeed")==0,"parted bypass")
	local after=gui.Frame.Status.Text
	send("Deselect")
	waitFor(function() return not tool:GetAttribute("SelectedId") and not pl.PlayerGui:FindFirstChild("Car") end,5,"deselect")
	return {before=before,after=after,signal=true,solo=0}
end
event.OnClientInvoke=function(mode,...)
	local ok,result=pcall(if mode=="tow" then tow else cut,...)
	return if ok then result else {error=tostring(result)}
end
return "Tow client ready"
