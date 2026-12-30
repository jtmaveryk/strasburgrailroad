-- Studio Edit. Test the real client pose and server switches on a detached 765.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local m=game.ServerStorage.RailroadStock["765"]:Clone()
local seat=m["GUI Drive"].Drive
local rail=require(game.ServerScriptService.RailDrive90).new(m,seat,seat.Parent.GOING)
local h=m.AHandle
assert(m.FireLever.FiredoorHandle.WeldConstraint.Part0==m.FireLever.PrimaryPart)
assert(m.Mars.MarsCore.WeldConstraint.Part0==m.Mars.NKP_Mars)
assert(m.CabGlobe1.WeldConstraint.Part0==m.RailEngine)
assert(rail:move(3,3,.1) and rail:move(0,0,.1))
local client=game.StarterPlayer.StarterPlayerScripts.BerkshireMotion.Source
local src=client:sub(1,assert(client:find("tags:GetInstanceAddedSignal",1,true))-1)
src=src:gsub("if not m:IsDescendantOf%(workspace%) then return end","")
local pose=assert(loadstring(src.."\n return function(m) register(m) return function(t) position(engines[m],t,15) end end"))()(m)
local server=game.ServerScriptService.StockControls.Source
local first=assert(server:find("local function bindFillers",1,true) or server:find("local function bind765",1,true))
local last=assert(server:find("-- All inputs are intents",first,true))
local toggle=assert(loadstring(server:sub(first,last-1).."return bind765"))()(m,seat)
local t=workspace:GetServerTimeNow()
local function step(n)
 for i=1,n do t+=1/60 pose(t) end
end
local function neutral(motor)
 return motor.Transform.RightVector:Dot(Vector3.xAxis)>.99999 and motor.Transform.UpVector:Dot(Vector3.yAxis)>.99999
end
local head=h.Headlamp.Headlamp
local mars=m.Mars.NKP_Mars.MarsBeam.MarsBeam
step(1)
assert(not head.Enabled and not mars.Enabled and neutral(h.Mars))
toggle("Headlight",true)
toggle("MarsLight",true)
toggle("Ready",false)
assert(not seat:GetAttribute("Ready") and not seat:GetAttribute("Headlight") and not seat:GetAttribute("MarsLight"))
toggle("Headlight",false)
toggle("CabLight",true)
toggle("FiredoorOpen",true)
step(65)
assert(head.Enabled and m.CabGlobe2.CabLamp.Enabled and not mars.Enabled and neutral(h.Mars))
assert(m.NKP_Firebed.Transparency==0 and not h.Firedoor.FireboxGlow.Enabled and not m.NKP_Firebed.Coals.Enabled)
assert(h.FireLever.Transform.UpVector.Z<-.88 and h.FireLeft.Transform.UpVector.Z>.54 and h.FireRight.Transform.UpVector.Z<-.54)
seat:SetAttribute("FireLit",true)
toggle("MarsLight",false)
step(47)
assert(m.NKP_Firebed.Transparency<.2 and h.Firedoor.FireboxGlow.Enabled)
local min,max=Vector3.one,-Vector3.one
for i=1,90 do
 step(1)
 local beam=h.Mars.Transform.RightVector
 min,max=min:Min(beam),max:Max(beam)
end
assert(min.Z<-.14 and max.Z>.14 and min.Y<-.067 and max.Y>.067)
assert(mars.Enabled and head.Enabled)
task.wait(.34)
toggle("Headlight",false)
toggle("FiredoorOpen",false)
step(70)
assert(not head.Enabled and mars.Enabled and m.CabGlobe1.CabLamp.Enabled)
assert(neutral(h.FireLeft) and neutral(h.FireRight) and neutral(h.FireLever) and m.NKP_Firebed.Transparency==0)
assert(m.NKP_Firebed.Coals.Enabled and m.NKP_Flame1.Transparency<1)
toggle("MarsLight",false)
toggle("CabLight",false)
step(65)
assert(neutral(h.Mars) and not mars.Enabled and not m.CabGlobe1.CabLamp.Enabled)
m:Destroy()
return "765 headlight, two-axis Mars travel, cab lights, cold and hot doors, switch permissions and welds passed"
