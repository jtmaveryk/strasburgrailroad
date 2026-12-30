-- Run once in Studio Edit on the 765 cab revision with the pilot posts removed.
local ss=game:GetService("ServerStorage")
local e=ss.RailroadStock["765"]
local A=game:GetService("AssetService")
local V=Vector3.new
local offset=V(0,0,-23.34495)
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning() and e:GetAttribute("RailDrive"))

local function install(model,items)
 assert(model:GetAttribute("NKP765Cab")==1 and not model:GetAttribute("NKP765Controls"))
 assert(model.NKP_Casting.MeshId=="rbxassetid://83856053234993&version=1" and model.NKP_Firebox.MeshId=="rbxassetid://129559666089926&version=1")
 local h=model.AHandle
 local seat=model["GUI Drive"].Drive
 local function point(x,y,z) return V(-600-x,y,z)+offset end
 local function trim(parent,name,frame,size)
  local p=Instance.new("Part")
  p.Name=name
  p.Anchored,p.Massless=true,true
  p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
  p.CastShadow=false
  p.Size,p.CFrame=size,frame
  p.Transparency=1
  p.Parent=parent
  return p
 end
 local pivots={FireLever=point(84.46,15.143,-.459),FireLeft=point(83.84,14.513,-.298),FireRight=point(83.84,14.513,.298)}
 for name,rec in items do
  local p=model:FindFirstChild("NKP_"..name,true)
  if pivots[name] then
   local unit=Instance.new("Model")
   unit.Name=name
   unit.Parent=model
   p=rec.part:Clone()
   p.Name="NKP_"..name
   p.Anchored,p.Massless=true,true
   p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
   p.Color=model.NKP_Firebox.Color
   model.NKP_Firebox:FindFirstChildOfClass("SurfaceAppearance"):Clone().Parent=p
   p.Parent=unit
   unit.PrimaryPart=p
  elseif name=="Firebed" then
   p=rec.part:Clone()
   p.Name="NKP_Firebed"
   p.Anchored,p.Massless=true,true
   p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
   p.Color=Color3.new(1,1,1)
   p.Material=Enum.Material.Neon
   p.Transparency=1
   p.CastShadow=false
   p.Parent=model
  else
   p:ApplyMesh(rec.part)
  end
  p.Size,p.CFrame=rec.size,rec.cf
  if pivots[name] then
   local pivot=CFrame.new(pivots[name])
   local motor=Instance.new("Motor6D")
   motor.Name=name
   motor.Part0,motor.Part1=h,p
   motor.C0=h.CFrame:ToObjectSpace(pivot)
   motor.C1=p.CFrame:ToObjectSpace(pivot)
   motor.Parent=h
   if name=="FireLever" then
    local pick=trim(p.Parent,"FiredoorHandle",CFrame.new(point(84.814,15.825,-1.57))*CFrame.Angles(.551,0,0),V(.23,.275,2.59))
    pick.CanQuery=true
    local detector=Instance.new("ClickDetector")
    detector.MaxActivationDistance=13
    detector.Parent=pick
   end
  elseif name=="Firebed" then
   p.Position-=V(.011,0,0)
  elseif name=="WhistleLever" then
   local j=h.WhistleLever
   local pivot=h.CFrame*j.C0
   j.C1=p.CFrame:ToObjectSpace(pivot)
   p.CabGrip.WorldPosition=point(87.81,19.132,5.43)
   seat:SetAttribute("WhistleGripOffset",pivot:PointToObjectSpace(p.CabGrip.WorldPosition))
  end
 end
 local function lens(parent,name,x,y,d)
  local p=trim(parent,name,CFrame.new(point(x,y,0)),V(.021,d,d))
  p.Shape=Enum.PartType.Cylinder
  p.Material=Enum.Material.Neon
  p.Color=Color3.fromRGB(255,208,136)
  return p
 end
 -- The moving reflector carries the Mars bulb. Both lower filaments are fixed.
 for i,y in {15.321,16.17} do
  lens(model,"HeadGlass"..i,17.794,y,.713)
  lens(model,"HeadCore"..i,17.776,y,.432)
 end
 lens(model.Mars,"MarsCore",18.066,18.301,.48)
 lens(model.Mars,"MarsGlow",18.13,18.301,1.38)
 for _,a in {h.Headlamp,model.Mars.NKP_Mars.MarsBeam} do
  local light=a:FindFirstChildOfClass("SpotLight")
  light:RemoveTag("RailDownlight")
  light.Enabled=false
  light.Color=Color3.fromRGB(255,225,178)
  light.Angle=if a==h.Headlamp then 34 else 16
  light.Range=60
  light.Shadows=true
  -- Aim the steady light just below the horizon, tracking the rails.
  a.WorldCFrame=CFrame.lookAt(a.WorldPosition,a.WorldPosition+V(1,if a==h.Headlamp then -.106 else -.052,0))
 end
 for i,z in {-4.77,4.77} do
  local globe=trim(model,"CabGlobe"..i,CFrame.new(point(86.21,20.439,z)),V(.375,.427,.375))
  globe.Shape=Enum.PartType.Ball
  globe.Transparency=1
  globe.Color=Color3.fromHex("ffdc9f")
  globe.Material=Enum.Material.Neon
  local bulb=Instance.new("PointLight")
  bulb.Name="CabLamp"
  bulb.Color=Color3.fromRGB(255,209,147)
  bulb.Shadows=false
  bulb.Enabled=false
  bulb.Range=12
  bulb.Brightness=1.45
  bulb.Parent=globe
 end
 seat:SetAttribute("Lighting765",true)
 for _,name in {"Headlight","MarsLight","CabLight","FiredoorOpen"} do seat:SetAttribute(name,false) end
 model:SetAttribute("NKP765Controls",1)
end

local catalog=game.HttpService:JSONDecode([==[{
 "Firebed": {
  "cf": [
   -683.5880126953125,
   13.685999870300293,
   -23.34494972229004,
   1,
   0,
   0,
   0,
   1,
   0,
   0,
   0,
   1
  ],
  "faces": 2112,
  "uri": "rbxassetid://97961179130152&version=1",
  "size": [
   0.01600000075995922,
   1.5099999904632568,
   2.2853078842163086
  ]
 },
 "Firebox": {
  "cf": [
   -682.8685302734375,
   16.031023025512695,
   -23.34494972229004,
   -1,
   0,
   -8.742277657347586e-8,
   0,
   1,
   0,
   8.742277657347586e-8,
   0,
   -1
  ],
  "faces": 4680,
  "uri": "rbxassetid://129687287380048&version=1",
  "size": [
   5.145598411560059,
   10.730057716369629,
   10.167771339416504
  ]
 },
 "FireLever": {
  "cf": [
   -684.4629516601562,
   15.737750053405762,
   -24.767536163330078,
   -1,
   0,
   -8.742277657347586e-8,
   0,
   1,
   0,
   8.742277657347586e-8,
   0,
   -1
  ],
  "faces": 118,
  "uri": "rbxassetid://106819177049765&version=1",
  "size": [
   0.8190690875053406,
   1.4906244277954102,
   2.2288594245910645
  ]
 },
 "WhistleLever": {
  "cf": [
   -686.830810546875,
   19.81012535095215,
   -17.89444923400879,
   1,
   0,
   0,
   0,
   1,
   0,
   0,
   0,
   1
  ],
  "faces": 552,
  "uri": "rbxassetid://107919863667566&version=1",
  "size": [
   2.8895719051361084,
   1.4677541255950928,
   0.33100035786628723
  ]
 },
 "Casting": {
  "cf": [
   -653.8563232421875,
   10.970320701599121,
   -23.34494972229004,
   -1,
   0,
   -8.742277657347586e-8,
   0,
   1,
   0,
   8.742277657347586e-8,
   0,
   -1
  ],
  "faces": 6380,
  "uri": "rbxassetid://107218978893347&version=1",
  "size": [
   78.18446350097656,
   17.097339630126953,
   14.810057640075684
  ]
 },
 "FireLeft": {
  "cf": [
   -683.7119750976562,
   13.774267196655273,
   -24.041765213012695,
   -1,
   0,
   -8.742277657347586e-8,
   0,
   1,
   0,
   8.742277657347586e-8,
   0,
   -1
  ],
  "faces": 1208,
  "uri": "rbxassetid://136852933586440&version=1",
  "size": [
   0.38125813007354736,
   1.8746036291122437,
   1.3579742908477783
  ]
 },
 "FireRight": {
  "cf": [
   -683.7119750976562,
   13.774267196655273,
   -22.648134231567383,
   -1,
   0,
   -8.742277657347586e-8,
   0,
   1,
   0,
   8.742277657347586e-8,
   0,
   -1
  ],
  "faces": 1204,
  "uri": "rbxassetid://127203479530218&version=1",
  "size": [
   0.38125813007354736,
   1.8746036291122437,
   1.3579742908477783
  ]
 }
}]==])
local function prepare()
 local items={}
 for name,rec in catalog do
  local fidelity=if name=="WhistleLever" then Enum.CollisionFidelity.PreciseConvexDecomposition
   elseif name=="Firebox" or name=="Casting" then Enum.CollisionFidelity.Default else Enum.CollisionFidelity.Box
  local p=A:CreateMeshPartAsync(Content.fromUri(rec.uri),{RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=fidelity})
  local mesh=A:CreateEditableMeshAsync(p.MeshContent)
  assert(#mesh:GetFaces()==rec.faces,name.." triangle count")
  if name=="WhistleLever" or name=="Firebed" then assert(#mesh:GetColors()>0,name) else assert(#mesh:GetUVs()>0,name) end
  local size=V(unpack(rec.size))
  assert((p.MeshSize*(if name=="Firebed" then 1 else 1/.28)-size).Magnitude<.015,name.." "..tostring(p.MeshSize))
  mesh:Destroy()
  items[name]={part=p,cf=CFrame.new(unpack(rec.cf)),size=size}
 end
 return items
end

local function verify(m)
 local h=m.AHandle
 local seat=m["GUI Drive"].Drive
 assert(m:GetAttribute("NKP765Controls")==1 and seat:GetAttribute("Lighting765"))
 assert(m.FireLever.FiredoorHandle.ClickDetector.MaxActivationDistance==13 and m.FireLever.FiredoorHandle.CanQuery)
 for _,n in {"FireLeft","FireRight","FireLever","WhistleLever","Mars"} do
  local j=h[n]
  assert(j.Part0==h and j.Part1.Parent==m[n] and ((h.CFrame*j.C0).Position-(j.Part1.CFrame*j.C1).Position).Magnitude<.001,n)
 end
 assert(not m.Mars.NKP_Mars.MarsBeam.MarsBeam:HasTag("RailDownlight") and not h.Headlamp.Headlamp:HasTag("RailDownlight"))
 assert(not m.CabGlobe1.CabLamp.Enabled and not m.CabGlobe2.CabLamp.Enabled)
 assert(m.NKP_Firebed.Transparency==1)
 local cf,size=m:GetBoundingBox()
 assert((size-m:GetAttribute("StockSpawnSize")).Magnitude<.002)
end

local items=prepare()
local clone=e:Clone()
install(clone,items)
verify(clone)
local d=require(game.ServerScriptService.RailDrive90).new(clone,clone["GUI Drive"].Drive,clone["GUI Drive"].GOING)
assert(clone.FireLever.FiredoorHandle.WeldConstraint.Part0==clone.FireLever.PrimaryPart)
assert(clone.Mars.MarsCore.WeldConstraint.Part0==clone.Mars.NKP_Mars)
for _,p in {clone.HeadGlass1,clone.HeadCore2,clone.CabGlobe2,clone.NKP_Firebed} do assert(p.WeldConstraint.Part0==clone.RailEngine) end
clone:Destroy()
assert(not game:GetService("RunService"):IsRunning())
install(e,items)
verify(e)
for _,r in items do r.part:Destroy() end
return "765 fittings installed"
