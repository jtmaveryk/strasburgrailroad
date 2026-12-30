-- Studio Play Solo Client. Sit in a freshly spawned Rail Drive stock-094.
-- Keep the train stopped in the close exterior view for this entire test.
local pl=game.Players.LocalPlayer
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsClient() and game.PlaceId==5690559708)
local s=assert(pl.Character.Humanoid.SeatPart)
local m=s
repeat m=m.Parent until m.Parent==workspace
assert(m:GetAttribute("StockId")=="stock-094" and m:GetAttribute("RailCalibration")=="Porter" and s.Name=="Drive")
local root=m.RailEngine
local p=s.Parent.GOING
local function packet(t) s.Controller:FireServer(t) end
local function a(name) return s:GetAttribute(name) end
local function start(key,v) packet({Start=key,Value=v}) end
local function signal(k,down) packet({Signal=k,Down=down}) end
local function waitFor(f,seconds)
	local at=os.clock()
	repeat
		if not m.Parent then error("train removed") end
		if f() then return true end
		task.wait(.05)
	until os.clock()-at>seconds
	return false
end
local function mph() return (a("RailSpeed") or 0)*56/12/6.4*3600/5280 end
local function round(v) return math.round(v*100)/100 end
local function status()
 local t={mph=round(mph()),x=round(root.Position.X),crew=a("OperatorCount"),name=m.Name}
 for _,key in {"Ready","WorkingPSI","BoilerPSI","Pressure","AirPSI","SafetyValves","Direction","TrainParted","Cars","Brake","PowerLocked","Regulator","BrakePipePSI","CylinderPSI","WhistleActive","BellActive","EngineRPM","RimForceLbf","RailEnd","Emergency","Drain"} do t[key]=a(key) end
 return t
end

local function vector(v) return {round(v.X),round(v.Y),round(v.Z)} end
local function point(key,kind)
	local pt=p[key]
	local em=pt[kind or "Steam"]
	local axis=pt.WorldCFrame:VectorToWorldSpace(Vector3.FromNormalId(em.EmissionDirection))
	local ray={origin=vector(root.CFrame:PointToObjectSpace(pt.WorldPosition)),axis=vector(root.CFrame:VectorToObjectSpace(axis)),cloud=em.Enabled}
	if pt:FindFirstChild("ValveJet") then
		local core=pt.ValveJet
		assert(core.LockedToPart and not em.LockedToPart and core.EmissionDirection==em.EmissionDirection,"jet mount")
		ray.jet=core.Enabled
	end
	return ray
end
local function capture(vent,signalOn)
	local matched=waitFor(function()
		if a("SafetyValves")~=(if vent then 2 else 0) or (vent and a("BoilerPSI")~=180) then return false end
		for _,pt in {p.SafetyValve1,p.SafetyValve2} do
			if pt.Steam.Enabled~=vent or pt.ValveJet.Enabled~=vent then return false end
		end
		return not not a("WhistleActive")==signalOn and p.WhistleMouth.WhistleSteam.Enabled==signalOn
	end,if vent then 48 else 15)
	assert(matched and (workspace.CurrentCamera.CFrame.Position-p.Position).Magnitude<275,"missing plume or camera too far")
	local row=status()
	row.valves={point("SafetyValve1"),point("SafetyValve2")}
	row.stack=point("EngineerStack")
	row.whistle=point("WhistleMouth","WhistleSteam")
	assert(row.mph==0 and row.Brake==4 and row.WorkingPSI==180 and row.BoilerPSI<=180,"unexpected cab state")
	return row
end

assert(not a("Ready") and not a("FireLit") and mph()==0,"fresh engine required")
local result={}
local ok,issue=xpcall(function()
	start("Fire")
	assert(waitFor(function() return (a("BoilerPSI") or 0)>=20 end,16),"no fire")
	start("Blower")
	assert(waitFor(function() return a("BoilerPSI")>=70 end,22),"no blower")
	start("Pump")
	assert(waitFor(function() return a("Ready") and a("BoilerPSI")>=175 end,46),"startup")
	result.closed=capture(false,false)
	signal("H",true)
	result.whistle=capture(false,true)
	signal("H",false)
	start("Auto",false)
	task.wait(.15)
	start("Draft",1)
	task.wait(.1)
	start("Stoker",.48)
	task.wait(.1)
	start("Injector",0)
	result.safety=capture(true,false)
	start("Auto",true)
	result.reset=capture(false,false)
	assert(result.reset.BoilerPSI<180,"no pressure drop")
end,debug.traceback)
signal("H",false)
start("Auto",true)
if not ok then error(issue) end
return game.HttpService:JSONEncode(result)
