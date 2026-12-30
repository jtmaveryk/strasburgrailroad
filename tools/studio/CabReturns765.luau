-- Run once in Studio Edit after Firedoor765.
local ss=game:GetService("ServerStorage")
local e=ss.RailroadStock["765"]
local A=game:GetService("AssetService")
local V=Vector3.new
local offset=V(0,0,-23.34495)
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning() and e:GetAttribute("RailDrive"))

local original={
 Casting={"rbxassetid://107218978893347&version=1",251},
 Lamps={"rbxassetid://123255143515599&version=1",38},
 LampBrackets={"rbxassetid://104398589697664&version=1",43},
 Roof={"rbxassetid://116273502797577",136},
 Platform={"rbxassetid://85834598051937&version=1",18},
}
-- Rear mounting pads at 19.359, forward face of the smokebox door at 20.545.
local setback=(20.545-19.359)*.35

local function fit(model,items)
 assert(model:GetAttribute("NKP765Controls")==1 and not model:GetAttribute("NKP765Returns"))
 for n,r in items do
  local p=model:FindFirstChild("NKP_"..n)
  if p then
   assert(p.MeshId==original[n][1])
   p:ApplyMesh(r.part)
  else
   p=r.part:Clone()
   p.Anchored,p.Massless=true,true
   p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
   p.Color=Color3.new(1,1,1)
   p.Material=Enum.Material.SmoothPlastic
   p.Name="NKP_"..n
   p.Parent=model
  end
  p.CFrame,p.Size=r.cf,r.size
 end
 local d=V(-setback,0,0)
 local h=model.AHandle
 local j=h.Mars
 j.C0+=h.CFrame:VectorToObjectSpace(d)
 for _,p in model.Mars:GetChildren() do if p:IsA("BasePart") then p.CFrame+=d end end
 for _,n in {"HeadGlass1","HeadGlass2","HeadCore1","HeadCore2"} do model[n].CFrame+=d end
 h.Headlamp.WorldPosition+=d
 local plate=model["765 Number Board"]
 plate.CFrame+=d
 plate.Transparency=1
 model:SetAttribute("NKP765Returns",1)
 model:SetAttribute("LampSetback",setback)
end

local catalog=game.HttpService:JSONDecode([==[{
 "Apron": {
  "cf": [
   -691.9987182617188,
   10.903512954711914,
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
  "faces": 3612,
  "uri": "rbxassetid://115016728049018&version=1",
  "size": [
   3.584562063217163,
   0.28897523880004883,
   10.644000053405762
  ]
 },
 "Platform": {
  "cf": [
   -691.1688232421875,
   8.1970796585083,
   -23.348283767700195,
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
  "faces": 1008,
  "uri": "rbxassetid://130338341045369&version=1",
  "size": [
   14.323281288146973,
   5.205257415771484,
   14.028367042541504
  ]
 },
 "LampBrackets": {
  "cf": [
   -619.4488525390625,
   16.614500045776367,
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
  "faces": 1708,
  "uri": "rbxassetid://134067367231388&version=1",
  "size": [
   2.9845309257507324,
   5.143001079559326,
   2.8231656551361084
  ]
 },
 "Roof": {
  "cf": [
   -686.788330078125,
   19.996028900146484,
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
  "faces": 9852,
  "uri": "rbxassetid://71700599349660&version=1",
  "size": [
   14.207964897155762,
   5.0967278480529785,
   17.670194625854492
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
  "uri": "rbxassetid://74022945856360&version=1",
  "size": [
   78.18446350097656,
   17.097339630126953,
   14.554057121276855
  ]
 },
 "CabReturns": {
  "cf": [
   -690.2716674804688,
   16.443248748779297,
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
  "faces": 5254,
  "uri": "rbxassetid://120800447236154&version=1",
  "size": [
   1.1503969430923462,
   11.505500793457031,
   14.749395370483398
  ]
 },
 "Lamps": {
  "cf": [
   -619.250732421875,
   16.47193717956543,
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
  "faces": 2402,
  "uri": "rbxassetid://100972392479849&version=1",
  "size": [
   3.860534906387329,
   5.851886749267578,
   3.0034286975860596
  ]
 }
}]==])
local function prepare()
 local items={}
 for name,rec in catalog do
  local fidelity=if original[name] then e["NKP_"..name].CollisionFidelity else Enum.CollisionFidelity.Box
  local p=A:CreateMeshPartAsync(Content.fromUri(rec.uri),{RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=fidelity})
  local mesh=A:CreateEditableMeshAsync(p.MeshContent)
  assert(#mesh:GetFaces()==rec.faces,name.." triangle count")
  if name=="LampBrackets" or not original[name] then assert(#mesh:GetColors()>0,name) else assert(#mesh:GetUVs()>0,name) end
  local size=V(unpack(rec.size))
  assert((p.MeshSize/.28-size).Magnitude<.015,name.." "..tostring(p.MeshSize))
  mesh:Destroy()
  items[name]={part=p,cf=CFrame.new(unpack(rec.cf)),size=size}
 end
 return items
end

local function check(m)
 local h=m.AHandle
 local j=h.Mars
 local seat=m["GUI Drive"].Drive
 assert((j.Part0.CFrame*j.C0).Position:FuzzyEq((j.Part1.CFrame*j.C1).Position,.0001))
 assert(math.abs(m["765 Number Board"].Position.X+617.697+setback)<.002)
 assert(m["765 Number Board"].Transparency==1 and m["765 Number Board"]["Gold Leaf"].Transparency==0)
 assert(math.abs(h.Headlamp.WorldPosition.X+616.8505+setback)<.002 and math.abs(j.Part1.MarsBeam.WorldPosition.X+617.646+setback)<.002)
 assert(math.abs(m:GetAttribute("LampSetback")-.4151)<.0001)
 local cf,sz=m:GetBoundingBox()
 assert((sz-m:GetAttribute("StockSpawnSize")).Magnitude<.002)
 assert(m.Gangway.CanCollide and not m.NKP_Apron.CanCollide)
 local rail=require(game.ServerScriptService.RailDrive90).new(m,seat,seat.Parent.GOING)
 for _,p in {m.NKP_Apron,m.NKP_CabReturns,m.NKP_LampBrackets} do
  assert(p.WeldConstraint.Part0==m.RailEngine)
 end
 assert(rail:move(4,4,.1) and rail:move(0,0,.1))
end
local items=prepare()
local test=e:Clone()
fit(test,items)
check(test)
test:Destroy()
assert(not game:GetService("RunService"):IsRunning())
fit(e,items)
for _,r in items do r.part:Destroy() end
return "765 cab returns, apron and lamps fitted"
