local m=workspace:FindFirstChild("90 (Engineer V2)") if not m then return "missing" end local p=m:FindFirstChild("GOING",true) local seat=p.Parent.Drive local pl=game.Players:GetPlayers()[1] local f=pl.PlayerGui.Car.Frame
local a=p.AirPump.No90Pump
local t=os.clock() local function start(k) seat.Controller:FireServer({Start=k}) end local function waitFor(k,n) repeat task.wait(.08) until (seat:GetAttribute(k) or 0)>=n or os.clock()-t>32 end
local r={cold={seat:GetAttribute("BoilerPSI"),seat:GetAttribute("AirPSI"),f.Status.Text},duration=a.TimeLength,ready=false}
start("Fire") waitFor("BoilerPSI",20) start("Blower") waitFor("BoilerPSI",70) start("Pump")
local peak,top,wraps,prev=0,0,0,0
repeat task.wait(.1)
if a.IsPlaying then
 peak=math.max(peak,a.PlaybackLoudness) top=math.max(top,a.TimePosition)
 if a.TimePosition<prev then wraps+=1 end prev=a.TimePosition
end
until seat:GetAttribute("Ready") or os.clock()-t>32
r.ready=seat:GetAttribute("Ready") r.time=os.clock()-t r.peak=peak r.top=top r.wraps=wraps r.pressure=seat:GetAttribute("BoilerPSI") r.air=seat:GetAttribute("AirPSI")
return game.HttpService:JSONEncode(r)
