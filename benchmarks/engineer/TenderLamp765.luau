-- Detached rig with the installed headlamp controller. Does not touch a running train.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local m=game.ServerStorage.RailroadStock["765"]:Clone()
local t=m.Tender
local mount=t.AHandle.TenderLamp
local l=mount.TenderLamp
local seat=m["GUI Drive"].Drive
assert(mount.Driver.Value==seat and l:GetAttribute("Optic")=="Rear")
assert(l:HasTag("RailHeadlamp") and not l:HasTag("RailDownlight") and not l.Enabled)
local delta=mount.WorldPosition-t.BackupLens.Position
assert(math.abs(delta.Y)<.001 and math.abs(delta.Z)<.001 and delta.X<-.05 and delta.X>-.15)
assert(mount.WorldCFrame.LookVector.X<-.96 and mount.WorldCFrame.LookVector.Y<-.15)
assert(t.BackupBulb.Position.X-t.BackupBulb.Size.X/2>t.BackupLens.Position.X)
local src=game.StarterPlayer.StarterPlayerScripts.VehicleLighting.Source
local body=src:sub(assert(src:find("local function enabled",1,true)),assert(src:find("local function roadMarker",1,true))-1)
local update=assert(loadstring(body.."return update"))()
local state={mount=mount,role="Rear",power=l.Brightness,halo={},glow={}}
local function check(ready,rev,on)
 seat:SetAttribute("Ready",ready)
 seat:SetAttribute("Direction",rev)
 update(l,state,mount.WorldPosition+mount.WorldCFrame.LookVector*16,true)
 assert(l.Enabled==on and state.halo.Enabled==on,"beam "..rev.." ready "..tostring(ready))
 assert((t.BackupBulb.Material==Enum.Material.Neon)==on and (t.BackupGlow.Transparency<1)==on)
 assert(not m.AHandle.Headlamp.Headlamp.Enabled and not m.Mars.NKP_Mars.MarsBeam.MarsBeam.Enabled)
end
check(false,-1,false)
check(true,1,false)
check(true,-1,true)
check(true,0,false)
check(true,-1,true)
check(false,0,false)
local rig=assert(loadstring("local script=game.ServerScriptService.RailDrive90\n"..game.ServerScriptService.RailDrive90.Source))()
local rail=rig.new(m,seat,seat.Parent.GOING)
for _,p in {t.BackupBulb,t.BackupGlow,t.BackupLens,t.BackupReflector} do
 assert(p.WeldConstraint.Part0==m.RailTender and p.Massless and not p.CanCollide and not p.CanQuery)
end
assert(rail:move(3,3,.1) and rail:move(0,0,.1))
m:Destroy()
return "765 tender beam, rear lens, readiness, reverse, neutral, forward, shutdown and RailTender welds passed"
