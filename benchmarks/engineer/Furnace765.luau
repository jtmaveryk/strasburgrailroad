-- Exercise the installed motion code on an isolated Rail Drive copy in Edit mode.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local m=game.ServerStorage.RailroadStock["765"]:Clone()
assert(m:GetAttribute("NKP765Furnace") and m:GetAttribute("RailDrive"))
local seat=m["GUI Drive"].Drive
local module=game.ServerScriptService.RailDrive90
local rig=assert(loadstring("local script=game.ServerScriptService.RailDrive90\n"..module.Source))()
local rail=rig.new(m,seat,seat.Parent.GOING)
local bed=m.NKP_Firebed
local pile=m.Tender.NKP_Coal
local pileAsset=if m:GetAttribute("NKP765Graphite") then "99561902631967" else "97023911334805"
assert(pile.MeshId:find(pileAsset) and pile.Size.X>24)
assert((pile.Position-m.Tender["Coal bunker"].Position).Magnitude<2)
assert((m.NKP_GrateCoal.Position-bed.Position).Magnitude<.3)
assert(bed.Size.X>1.5 and bed.TextureID=="" and m.NKP_GrateCoal.Size.Y>.4)
for _,p in {bed,m.NKP_GrateCoal,m.NKP_Hearth,m.NKP_Flame1,m.NKP_Flame2,m.NKP_Flame3} do
 local joint=p:FindFirstChild("FireDraft") or p.WeldConstraint
 assert(joint.Part0==m.RailEngine and not p.CanCollide and p.Massless,p.Name)
 assert(p:IsA("MeshPart") and not p:FindFirstChildWhichIsA("Decal") and not p:FindFirstChildWhichIsA("SurfaceGui"))
end
local src=game.StarterPlayer.StarterPlayerScripts.BerkshireMotion.Source
local start=assert(src:find("local function furnace",1,true))
local last=assert(src:find("local function register",start,true))
local bind,run=assert(loadstring("local sin,cos=math.sin,math.cos\n"..src:sub(start,last-1).."return furnace,stoke"))()
local spill=m.AHandle.Firedoor.FireboxGlow
local f=bind(m)
local t=120
local function step(heat,draft,effort,fuel,lit,opening,dist)
 seat:SetAttribute("FireLit",lit)
 seat:SetAttribute("Heat",heat)
 seat:SetAttribute("Firebed",fuel)
 seat:SetAttribute("Draft",draft)
 seat:SetAttribute("Effort",effort)
 t+=.05
 run(f,spill,seat,t,opening,dist or 10)
 assert(bed.Transparency==0 and m.NKP_GrateCoal.Transparency==0 and m.NKP_Hearth.Transparency==0)
end
step(0,0,0,65,false,1)
assert(not f.light.Enabled and not spill.Enabled and f.jets[1].Transparency==1)
step(18,20,0,65,true,0)
local low=bed.Color.G
local small=f.jets[1].Size.Y
step(84,95,17,65,true,0)
assert(f.light.Enabled and spill.Enabled and bed.Color.G>low and f.jets[1].Size.Y>small)
local shut=spill.Brightness
local sz=f.jets[1].Size
local tilt=f.jets[1].FireDraft.C1
assert(#f.sparks==18)
local positions={}
for i,p in f.sparks do positions[i]=p.Weld.C0.Position end
for i=1,10 do step(84,95,17,65,true,0) end
local moved=0
for i,p in f.sparks do if positions[i]~=p.Weld.C0.Position then moved+=1 end end
assert(moved>4 and tilt~=f.jets[1].FireDraft.C1)
assert(sz~=f.jets[1].Size and f.jets[2].Transparency<1)
step(84,95,17,65,true,1)
assert(spill.Brightness>shut*10)
step(84,95,17,65,true,0)
assert(spill.Brightness<shut*2 and f.light.Enabled and f.jets[3].Transparency<1)
step(40,0,0,0,false,0)
assert(f.light.Enabled and bed.Color.R>.5 and f.jets[1].Transparency==1)
step(0,0,0,0,false,0)
assert(not f.light.Enabled and bed.Color.R<.1)
for _,p in f.sparks do assert(p.Transparency==1) end
assert(rail:move(3,3,.1) and rail:move(0,0,.1))
m:Destroy()
return "765 physical bed, welds, ignition, low/high draft, motion, shut-door burn, residual heat, burnout and travel passed"
