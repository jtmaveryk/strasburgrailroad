-- Requires Exterior765 and the versioned group meshes from tools/mesh/Cab765.luau.
-- Sync src/stock/BerkshireCab.luau to ServerStorage.EngineerV2Cab.CabControls.
-- NKP 765, after the Rail Drive exterior pass. Geometry is in the authored model's axes.
local ss=game.ServerStorage
local e=ss.RailroadStock["765"]
local A=game:GetService("AssetService")
assert(game.PlaceId==5690559708 and game.CreatorId==445190 and not game:GetService("RunService"):IsRunning())
assert(e:GetAttribute("RailDrive") and e:GetAttribute("NKP765Exterior")==1)
local V=Vector3.new
local offset=V(0,0,-23.34495)
local function P(x,y,z) return V(-x,y,z) end
local throttlePivot=P(85.58,20.14,3.96)
local whistlePivot=P(85.52,20.41,5.43)
local grip=P(87.7,19.25,5.43)
local startAngle=.137
local leverLength=3.31
local function radiusPoint(angle,r,z)
 return throttlePivot+V(math.sin(angle)*r,-math.cos(angle)*r,z or 0)
end

local source={Firebox={"rbxassetid://125462314987238",235},CabPipes={"rbxassetid://74904406344931",210},CabDetail={"rbxassetid://116810812406243",181},Throttle={"rbxassetid://87257817246361"}}
local function original(name)
 local p=e:FindFirstChild("NKP_"..name,true)
 assert(p.MeshId==source[name][1],name)
 return p
end
local function install(model,items)
 assert(not model:GetAttribute("NKP765Cab"))
 local h=model.AHandle
 local seat=model["GUI Drive"].Drive
 local origin=offset-V(600,0,0)
 for _,name in {"Whistle hanger","Hanger foot","Shaft bearing","Inner whistle hanger","Inner hanger foot","Inner shaft bearing"} do
  model[name]:Destroy()
 end
 local lever=model.WhistleLever
 lever:ClearAllChildren()
 for name,rec in items do
  local p=model:FindFirstChild("NKP_"..name,true)
  if p then
   assert(p.MeshId==source[name][1])
   p:ApplyMesh(rec.part)
   if name=="Throttle" then
    local surface=p:FindFirstChildOfClass("SurfaceAppearance")
    if surface then surface:Destroy() end
    p.Color=Color3.new(1,1,1)
    p.Material=Enum.Material.SmoothPlastic
   end
  else
   p=rec.part:Clone()
   p.Name="NKP_"..name
   p.Anchored,p.Massless=true,true
   p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
   p.Color=Color3.new(1,1,1)
   p.Material=Enum.Material.SmoothPlastic
   p.Parent=if name=="WhistleLever" then lever else model
  end
  p.Size=rec.size
  p.CFrame=rec.cf
  if name=="Throttle" or name=="WhistleLever" then
   local whistle=name=="WhistleLever"
   local joint=h[name]
   local pivot=if whistle then CFrame.new(origin+whistlePivot)*CFrame.Angles(0,math.pi,0) else CFrame.new(origin+throttlePivot)
   joint.Part1=p
   joint.C0=joint.Part0.CFrame:ToObjectSpace(pivot)
   joint.C1=p.CFrame:ToObjectSpace(pivot)
   local handle=p:FindFirstChild("CabGrip") or Instance.new("Attachment")
   handle.Name="CabGrip"
   handle.Parent=p
   handle.WorldPosition=origin+(if whistle then grip else radiusPoint(startAngle,leverLength,.59))
   if whistle then
    lever.PrimaryPart=p
    seat:SetAttribute("WhistleThrow",math.rad(42))
    seat:SetAttribute("WhistleGripOffset",pivot:PointToObjectSpace(handle.WorldPosition))
   end
  end
 end
 seat:SetAttribute("CabEye",V(-.28,3.86,.91))
 local truck=model["Trailing truck"]
 local a,b=model["Trail0 axle"],model["Trail1 axle"]
 local mid=(a.AHandle.Position+b.AHandle.Position)*.5
 local span=a.AHandle.Position.X-b.AHandle.Position.X
 local rise=b.AHandle.Position.Y-a.AHandle.Position.Y
 assert(math.abs(rise-.4)<.001)
 local adjustment=.12
 for _,axle in {a,b} do
  local dy=if axle==a then adjustment else -adjustment
  for _,p in axle:GetDescendants() do
   if p:IsA("BasePart") then
    p.CFrame+=V(0,dy,0)
    if p:IsA("MeshPart") then p.Size+=V(dy*2,dy*2,0)
    elseif p.Name=="Collider" then p.Size+=V(0,dy*2,dy*2) end
   end
  end
 end
 local tilt=math.atan2(rise,span)-math.atan2(rise-2*adjustment,span)
 local cf=CFrame.new(mid)*CFrame.Angles(0,0,tilt)*CFrame.new(-mid)
 for _,p in truck:GetDescendants() do
  if p.Name=="Bearing" and p:IsA("BasePart") then
   p.CFrame+=V(0,if p.Position.X>mid.X then adjustment else -adjustment,0)
  elseif p.Name=="NKP_Delta" or p.Name=="NKP_Journals" then
   p.CFrame=cf*p.CFrame
  end
 end
 local bounds,size=model:GetBoundingBox()
 for _,prefix in {"StockSpawn","StockPreview"} do
  model:SetAttribute(prefix.."Frame",model:GetPivot():ToObjectSpace(bounds))
  model:SetAttribute(prefix.."Size",size)
 end
 model:SetAttribute("NKP765Cab",1)
end

local function verifyCab(model)
 assert(model:GetAttribute("NKP765Cab")==1 and model:GetAttribute("RailDrive"))
 local h=model.AHandle
 local seat=model["GUI Drive"].Drive
 local V=Vector3.new
 local eye=seat.CFrame*CFrame.new(seat:GetAttribute("CabEye"))
 local j=h.WhistleLever
 local w=j.Part1
 assert(w==model.WhistleLever.PrimaryPart and w.Name=="NKP_WhistleLever")
 local function gripPoint(joint,angle)
  local p=joint.Part1
  local pivot=joint.Part0.CFrame*joint.C0
  assert(((p.CFrame*joint.C1).Position-pivot.Position).Magnitude<.001)
  return pivot*CFrame.Angles(0,0,-angle)*joint.C1:Inverse()*p.CabGrip.Position
 end
 local last=math.huge
 for i=0,20 do
  local angle=seat:GetAttribute("WhistleThrow")*i/20
  local actual=gripPoint(j,angle)
  local drag=j.Part0.CFrame*j.C0*CFrame.Angles(0,0,-angle)*seat:GetAttribute("WhistleGripOffset")
  assert((actual-drag).Magnitude<.001 and actual.Y<last, "whistle drag "..i)
  last=actual.Y
 end
 assert(w.CabGrip.WorldPosition.Y-last>1.1)
 local previous=math.huge
 for i=0,8 do
  local p=gripPoint(h.Throttle,i*.086)
  local q=eye:PointToObjectSpace(p)
  assert(p.X<previous and q.Z < -1 and math.atan2(q.Y,-q.Z)<.44,"throttle notch "..i)
  previous=p.X
 end
 local truck=model["Trailing truck"]
 local bottoms={}
 for i=0,1 do
  local name="Trail"..i
  local axle=model[name.." axle"]
  local center=axle.AHandle.Position
  local tire=axle["NKP_"..name.."_Rim"]
  local wheel=axle["NKP_"..name]
  assert((center-tire.Position).Magnitude<.002 and (center-wheel.Position).Magnitude<.002)
  assert(math.abs(tire.Size.Y-(4.181+i*.32))<.002)
  local matched=false
  for _,p in truck:GetDescendants() do
   if p.Name=="Bearing" and (center-p.Position).Magnitude<.002 then matched=true end
  end
  assert(matched)
  local colliders=0
  for _,p in axle:GetChildren() do
   if p.Name=="Collider" then
    colliders+=1
    assert(math.abs(p.Size.Y-(4.354+i*.32))<.002)
    assert(math.abs(p.Position.Y-p.Size.Y*.5-1.264)<.002)
   end
  end
  assert(colliders==2)
  bottoms[i]=center.Y-tire.Size.Y*.5
 end
 assert(math.abs(bottoms[0]-bottoms[1])<.002)
 local copy=model:Clone()
 local ok,msg=pcall(function()
  local s=copy["GUI Drive"].Drive
  local rail=require(game.ServerScriptService.RailDrive90)
  local d=rail.new(copy,s,s.Parent.GOING)
  local axles=0
  for _,j in copy.RailTrailing:GetChildren() do
   if j.Name=="RailAxle" then
    axles+=1
    assert(math.abs(j:GetAttribute("Radius")-j.Part1.Parent.Collider.Size.Y*.5)<.0001)
   end
  end
  assert(axles==2)
  for _,n in {"Manifold","Lining","DialTrim","BackheadFittings","Quadrant"} do
   local p=copy["NKP_"..n]
   assert(p:FindFirstChildOfClass("WeldConstraint").Part0==copy.RailEngine and not p.CanCollide)
  end
  for _,v in {-10,10} do
   for i=1,40 do assert(d:move(v,v,.1)) end
   assert(d:move(0,0,.1))
   assert(math.abs(d.distance-(if v<0 then -40 else 0))<.01)
  end
 end)
 copy:Destroy()
 assert(ok,tostring(msg))
end
local function preflight(items)
 assert(not e:GetAttribute("NKP765Cab") and ss.Rail765Button.Model.Value==e)
 assert((e.AHandle.Position-V(-648.6322,8.1206,-23.34495)).Magnitude<.002)
 for name in source do original(name) end
 local m=e:Clone()
 install(m,items)
 verifyCab(m)
 m:Destroy()
end
local catalog=game.HttpService:JSONDecode([==[{
 "CabDetail": {
  "cf": [
   -686.8841552734375,
   15.55660343170166,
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
  "faces": 6141,
  "uri": "rbxassetid://91305415228116&version=1",
  "size": [
   7.422023296356201,
   9.22715950012207,
   13.446857452392578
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
  "faces": 7210,
  "uri": "rbxassetid://129559666089926&version=1",
  "size": [
   5.145598411560059,
   10.730057716369629,
   10.167771339416504
  ]
 },
 "DialTrim": {
  "cf": [
   -684.4440307617188,
   17.615873336791992,
   -22.656949996948242,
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
  "faces": 11296,
  "uri": "rbxassetid://93042063338983&version=1",
  "size": [
   0.8939947485923767,
   3.039750099182129,
   10.847999572753906
  ]
 },
 "Lining": {
  "cf": [
   -685.0899658203125,
   16.888713836669922,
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
  "faces": 8400,
  "uri": "rbxassetid://85929053609715&version=1",
  "size": [
   9.489999771118164,
   10.437427520751953,
   14.53454303741455
  ]
 },
 "Quadrant": {
  "cf": [
   -685.3822631835938,
   20.109642028808594,
   -19.181447982788086,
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
  "faces": 2500,
  "uri": "rbxassetid://132682278745839&version=1",
  "size": [
   3.445427656173706,
   3.042360782623291,
   2.7729971408843994
  ]
 },
 "Manifold": {
  "cf": [
   -684.386474609375,
   15.81723690032959,
   -23.722436904907227,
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
  "faces": 12512,
  "uri": "rbxassetid://108160398001092&version=1",
  "size": [
   1.565061330795288,
   8.514473915100098,
   12.541023254394531
  ]
 },
 "CabPipes": {
  "cf": [
   -685.440673828125,
   16.550325393676758,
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
  "faces": 6109,
  "uri": "rbxassetid://128514318076410&version=1",
  "size": [
   9.860569953918457,
   11.088221549987793,
   14.003656387329102
  ]
 },
 "WhistleLever": {
  "cf": [
   -686.782470703125,
   19.767927169799805,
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
  "faces": 432,
  "uri": "rbxassetid://108163686297380&version=1",
  "size": [
   2.7930054664611816,
   1.5521458387374878,
   0.33100035786628723
  ]
 },
 "Throttle": {
  "cf": [
   -685.3797607421875,
   18.51909828186035,
   -19.013450622558594,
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
  "faces": 500,
  "uri": "rbxassetid://137959733378504&version=1",
  "size": [
   0.7515702843666077,
   3.5641720294952393,
   1.01300048828125
  ]
 },
 "BackheadFittings": {
  "cf": [
   -685.053466796875,
   15.531706809997559,
   -21.46611785888672,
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
  "faces": 6468,
  "uri": "rbxassetid://100593592806961&version=1",
  "size": [
   2.806997299194336,
   8.706587791442871,
   6.480339050292969
  ]
 }
}]==])
local function prepare()
 local result={}
 for name,rec in catalog do
  local part=A:CreateMeshPartAsync(Content.fromUri(rec.uri),{RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=if name=="WhistleLever" or name=="Throttle" then Enum.CollisionFidelity.PreciseConvexDecomposition elseif source[name] then original(name).CollisionFidelity else Enum.CollisionFidelity.Box})
  local size=V(unpack(rec.size))
  assert((part.MeshSize/.28-size).Magnitude<.012,name.." size mismatch "..tostring(part.MeshSize/.28))
  local mesh=A:CreateEditableMeshAsync(part.MeshContent)
  assert(#mesh:GetFaces()==rec.faces,name.." lost triangles")
  if source[name] and name~="Throttle" then assert(#mesh:GetUVs()>0,name) else assert(#mesh:GetColors()>0,name) end
  mesh:Destroy()
  result[name]={part=part,cf=CFrame.new(unpack(rec.cf)),size=size}
  task.wait()
 end
 return result
end

local items=prepare()
preflight(items)
assert(not game:GetService("RunService"):IsRunning())
install(e,items)
verifyCab(e)
for _,rec in items do rec.part:Destroy() end
return "765 Rail Drive cab and trailing truck installed and verified"
