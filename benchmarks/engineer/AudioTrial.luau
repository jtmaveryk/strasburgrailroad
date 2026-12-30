-- Play client. Start with one seated V2 engine, charged and ready.
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsClient())
local pl=game.Players.LocalPlayer
local seat=pl.Character.Humanoid.SeatPart
assert(seat and seat:GetAttribute("EngineerV2") and seat:GetAttribute("Ready"))
local bus=game.SoundService.EngineerV2Audio
local analyzer=Instance.new("AudioAnalyzer")
analyzer.Name="Measure"
analyzer.Parent=bus
local w=Instance.new("Wire")
w.SourceInstance=bus.AudioLimiter
w.TargetInstance=analyzer
w.Parent=analyzer
local function signals()
local ctl=seat.Controller local b=game.SoundService.EngineerV2Audio local meter=b.Measure local l=workspace.CurrentCamera.EngineerListener local p=seat.Parent.GOING local w=p.WhistleMouth.SteamWhistle local bell=p.BellAttack.BellLoop
local r={}
local function check(k)
 local peak,rms=0,0
 for i=1,12 do task.wait(.04) peak=math.max(peak,meter.PeakLevel) rms=math.max(rms,meter.RmsLevel) end
 table.insert(r,{k,peak,rms,w.IsPlaying,w.Volume,w.TimePosition,bell.IsPlaying,bell.Volume,w.Parent.Whistle:GetAudibilityFor(l),w.Parent.ToneWhistle.HighGain})
end
check("idle")
ctl:FireServer({Signal="B"}) check("bell")
ctl:FireServer({Signal="H",Down=true}) check("both")
task.wait(.5) check("hold")
ctl:FireServer({Signal="B"}) ctl:FireServer({Signal="H",Down=false}) task.wait(1.25) check("off")
return game.HttpService:JSONEncode(r)
end
local function sweep()
local ctl=seat.Controller local b=game.SoundService.EngineerV2Audio local meter=b.Measure local l=workspace.CurrentCamera.EngineerListener local p=seat.Parent.GOING
local w=p.WhistleMouth local r={} local cam=workspace.CurrentCamera local old,kind=cam.CFrame,cam.CameraType
cam.CameraType=Enum.CameraType.Scriptable
ctl:FireServer({Signal="H",Down=true}) task.wait(.55)
for _,d in {15,60,120,250,500,900,1200,1500,1820,2030} do
 cam.CFrame=CFrame.lookAt(w.WorldPosition+Vector3.new(0,0,d),w.WorldPosition)
 task.wait(.3)
 local peak=0
 for i=1,8 do task.wait(.04) peak=math.max(peak,meter.PeakLevel) end
 local function reading(x) return math.round(x*100000)/100000 end
 table.insert(r,{d,reading(w.Whistle:GetAudibilityFor(l)),reading(peak),reading(w.ToneWhistle.HighGain),reading(p.BellAttack.Bell:GetAudibilityFor(l)),reading(p.EngineerStack.Stack:GetAudibilityFor(l))})
end
cam.CFrame,cam.CameraType=old,kind
ctl:FireServer({Signal="H",Down=false}) return game.HttpService:JSONEncode(r)
end
local toggle=pl.PlayerScripts.EngineerView
local cam=workspace.CurrentCamera
local cf,kind=cam.CFrame,cam.CameraType
toggle:Fire(seat,true)
task.wait(.9)
local ok,result=pcall(function()
	local data=signals()
	toggle:Fire(seat,false)
	task.wait(.45)
	return {signals=data,sweep=sweep()}
end)
toggle:Fire(seat,false)
seat.Controller:FireServer({Signal="H",Down=false})
if seat:GetAttribute("BellActive") then seat.Controller:FireServer({Signal="B"}) end
cam.CFrame,cam.CameraType=cf,kind
analyzer:Destroy()
assert(ok,result)
return result
