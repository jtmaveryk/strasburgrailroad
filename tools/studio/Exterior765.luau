-- Edit-mode, Rail Drive only. Baked components are indexed on the original mesh assets.
local ss=game:GetService("ServerStorage")
local e=ss.RailroadStock["765"]
local A=game:GetService("AssetService")
assert(game.PlaceId==5690559708 and game.CreatorId==445190 and not game:GetService("RunService"):IsRunning())
assert(e:GetAttribute("RailDrive") and e:GetAttribute("StockId")=="stock-765")
local source={
	Cab={"rbxassetid://139760398915777",53},
	Casting={"rbxassetid://117681572614223",257},
	Delivery={"rbxassetid://107908413194314",173},
	LeftLines={"rbxassetid://110764257230234",97},
	RightLines={"rbxassetid://110179259505750",197},
	FeedLines={"rbxassetid://93843170624984",92},
	SheetMetal={"rbxassetid://71253489184857&version=1",74},
	Tender={"rbxassetid://71954875399630",215},
	TankDetails={"rbxassetid://136608572502306",31},
	TankServices={"rbxassetid://110474791522986",191},
	TankHardware={"rbxassetid://131958623113898",296},
	Lamps={"rbxassetid://134137732915686&version=1",38},
	Injector={"rbxassetid://137900217110450",74},
}
local V=Vector3.new
local function original(name)
 local p=assert(e:FindFirstChild("NKP_"..name,true))
 assert(p.MeshId==source[name][1],name.." changed")
 return p
end
local function install(model,items)
 for name,rec in items do
  local p=model:FindFirstChild("NKP_"..name,true)
  if p then
   assert(p.MeshId==source[name][1])
   p:ApplyMesh(rec.part)
   if name=="Injector" then
    p.SurfaceAppearance:Destroy()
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
   p.Parent=if name=="Journals" then model["Trailing truck"] elseif name=="HoseLoop" then model.Tender else model
  end
  p.Size=rec.size
  p.CFrame=rec.cf
 end
 local h=model.AHandle
 local j=h.Mars
 local delta=V(1.24,0,0)
 model["765 Number Board"].CFrame+=delta
 h.Headlamp.WorldPosition+=delta
 j.C0+=j.Part0.CFrame:VectorToObjectSpace(V(.86,0,0))
 j.Part1.CFrame=j.Part0.CFrame*j.C0*j.C1:Inverse()
 j.Part1.MarsBeam.Position+=j.Part1.CFrame:VectorToObjectSpace(V(.38,0,0))
 local bounds,size=model:GetBoundingBox()
 for _,prefix in {"StockSpawn","StockPreview"} do
  model:SetAttribute(prefix.."Frame",model:GetPivot():ToObjectSpace(bounds))
  model:SetAttribute(prefix.."Size",size)
 end
 model:SetAttribute("NKP765Exterior",1)
end

local function verify(model)
 assert(model:GetAttribute("RailDrive") and model:GetAttribute("NKP765Exterior")==1)
 local cf,size=model:GetBoundingBox()
 for _,prefix in {"StockSpawn","StockPreview"} do
  assert((model:GetAttribute(prefix.."Size")-size).Magnitude<.002)
  assert(((model:GetPivot()*model:GetAttribute(prefix.."Frame")).Position-cf.Position).Magnitude<.002)
 end
 local motors=0
 for _,p in model:GetDescendants() do
  if p:IsA("Motor6D") then
   motors+=1
   assert(p.Part0 and p.Part1)
  end
 end
 assert(motors==51)
 assert(model.Tender.Delete:FindFirstChildOfClass("ClickDetector"))
 assert(model["765 Number Board"]["Gold Leaf"].Texture:find("73980356813064",1,true))
 local h=model.AHandle
 local j=h.Mars
 assert(j.Part1==model.Mars.NKP_Mars and j.Part1.MarsBeam:FindFirstChildOfClass("SpotLight"))
 assert(h.Headlamp:FindFirstChildOfClass("SpotLight"))
 -- Sweep the existing figure-eight. Check the actual curved reflector and bulb against the bezel and rear plate.
 local raw=game:GetService("AssetService"):CreateEditableMeshAsync(j.Part1.MeshContent)
 local points={}
 for _,id in raw:GetVertices() do table.insert(points,raw:GetPosition(id)*j.Part1.Size/j.Part1.MeshSize) end
 raw:Destroy()
 local lo,hi=math.huge,-math.huge
 for k=0,100 do
  local a=k*math.pi/50
  local frame=j.Part0.CFrame*j.C0*CFrame.Angles(0,.145*math.sin(a),.069*math.sin(2*a))*j.C1:Inverse()
  for _,p in points do
   local tip=frame*p
   lo,hi=math.min(lo,tip.X),math.max(hi,tip.X)
  end
 end
 assert(hi < -617.942 and lo > -618.464,"Mars lens travel "..lo.." to "..hi)
 for _,side in {"L","R"} do
  local hose,inlet=h["WaterOut"..side],h["WaterIn"..side]
  assert((hose.C0.Position+hose:GetAttribute("ToBend")-inlet.C0.Position-inlet:GetAttribute("ToBend")).Magnitude<.002)
 end
end

local function motion(model)
 local clone=model:Clone()
 local success,err=pcall(function()
  local seat=clone["GUI Drive"].Drive
  local rail=require(game.ServerScriptService.RailDrive90)
  local d=rail.new(clone,seat,seat.Parent.GOING)
  for name,frame in {Journals="RailTrailing",CrownBoxes="RailEngine",LampBrackets="RailEngine",Injector="RailEngine",HoseLoop="RailTender"} do
   local p=clone:FindFirstChild("NKP_"..name,true)
   assert(p:FindFirstChildOfClass("WeldConstraint").Part0==clone[frame],name)
  end
  for _,speed in {-10,10} do
   for i=1,40 do assert(d:move(speed,speed,.1),"blocked "..d.distance) end
   assert(d:move(0,0,.1))
   assert(math.abs(d.distance-(if speed<0 then -40 else 0))<.01 and seat:GetAttribute("RailSpeed")==0)
  end
 end)
 clone:Destroy()
 assert(success,tostring(err))
end

local catalog=game.HttpService:JSONDecode([==[{
 "Tender": {
  "cf": [
   -722.1575317382812,
   11.918856620788574,
   -23.344528198242188,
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
  "faces": 9342,
  "uri": "rbxassetid://99138448860832&version=1",
  "size": [
   60.10874557495117,
   18.591209411621094,
   15.210393905639648
  ]
 },
 "SheetMetal": {
  "cf": [
   -685.3370361328125,
   14.624353408813477,
   -23.34657096862793,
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
  "faces": 5456,
  "uri": "rbxassetid://88680310003270&version=1",
  "size": [
   10.272128105163574,
   7.655398368835449,
   15.073832511901855
  ]
 },
 "TankServices": {
  "cf": [
   -722.8985595703125,
   11.930140495300293,
   -22.810319900512695,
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
  "faces": 4366,
  "uri": "rbxassetid://87170389201687&version=1",
  "size": [
   58.7883186340332,
   18.1940975189209,
   13.314281463623047
  ]
 },
 "TankDetails": {
  "cf": [
   -723.3392333984375,
   10.1953125,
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
  "faces": 1846,
  "uri": "rbxassetid://79078415454194&version=1",
  "size": [
   59.41542053222656,
   16.894338607788086,
   14.693486213684082
  ]
 },
 "HoseLoop": {
  "cf": [
   -752.0640258789062,
   4.251343250274658,
   -21.287336349487305,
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
  "faces": 1540,
  "uri": "rbxassetid://122398841902918&version=1",
  "size": [
   1.4280592203140259,
   3.829313278198242,
   1.7490721940994263
  ]
 },
 "TankHardware": {
  "cf": [
   -722.5076293945312,
   11.8404541015625,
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
  "faces": 6516,
  "uri": "rbxassetid://95556674338005&version=1",
  "size": [
   60.68944549560547,
   18.41383171081543,
   14.71542739868164
  ]
 },
 "Cab": {
  "cf": [
   -685.1737670898438,
   14.445058822631836,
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
  "faces": 160,
  "uri": "rbxassetid://101620408147453&version=1",
  "size": [
   10.310815811157227,
   10.564298629760742,
   14.47520923614502
  ]
 },
 "Injector": {
  "cf": [
   -675.9652709960938,
   9.653416633605957,
   -23.339948654174805,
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
  "faces": 10982,
  "uri": "rbxassetid://87255894274489&version=1",
  "size": [
   27.730533599853516,
   10.351119995117188,
   13.130001068115234
  ]
 },
 "CrownBoxes": {
  "cf": [
   -678.2474975585938,
   18.762496948242188,
   -22.03571319580078,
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
  "faces": 1584,
  "uri": "rbxassetid://94375006706878&version=1",
  "size": [
   4.2650017738342285,
   7.922010898590088,
   9.191078186035156
  ]
 },
 "Journals": {
  "cf": [
   -675.4130859375,
   4.20081090927124,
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
  "faces": 3212,
  "uri": "rbxassetid://103953562944829&version=1",
  "size": [
   12.774003982543945,
   3.1496217250823975,
   11.522163391113281
  ]
 },
 "Delivery": {
  "cf": [
   -652.8922119140625,
   11.892738342285156,
   -23.23747444152832,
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
  "faces": 7854,
  "uri": "rbxassetid://93942381623918&version=1",
  "size": [
   68.02080535888672,
   19.121828079223633,
   13.473921775817871
  ]
 },
 "RightLines": {
  "cf": [
   -653.7948608398438,
   13.195941925048828,
   -18.82108497619629,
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
  "faces": 6518,
  "uri": "rbxassetid://126987581703182&version=1",
  "size": [
   58.71100616455078,
   17.595273971557617,
   4.290783405303955
  ]
 },
 "LeftLines": {
  "cf": [
   -648.4412231445312,
   13.298590660095215,
   -28.861328125,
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
  "faces": 3710,
  "uri": "rbxassetid://131833573213188&version=1",
  "size": [
   56.71611022949219,
   8.80566120147705,
   2.8892123699188232
  ]
 },
 "Lamps": {
  "cf": [
   -619.043212890625,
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
  "uri": "rbxassetid://123255143515599&version=1",
  "size": [
   4.275634765625,
   5.851886749267578,
   3.0034286975860596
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
  "uri": "rbxassetid://83856053234993&version=1",
  "size": [
   78.18446350097656,
   17.097339630126953,
   14.810057640075684
  ]
 },
 "FeedLines": {
  "cf": [
   -658.8649291992188,
   9.409366607666016,
   -23.63690185546875,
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
  "faces": 6385,
  "uri": "rbxassetid://101452970680559&version=1",
  "size": [
   54.6881217956543,
   10.651288986206055,
   13.255154609680176
  ]
 },
 "LampBrackets": {
  "cf": [
   -619.2413330078125,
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
  "uri": "rbxassetid://104398589697664&version=1",
  "size": [
   3.3996310234069824,
   5.143001079559326,
   2.8231656551361084
  ]
 }
}]==])
local function prepare()
 local result={}
 for name,rec in catalog do
  local part=A:CreateMeshPartAsync(Content.fromUri(rec.uri),{RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=if source[name] then original(name).CollisionFidelity else Enum.CollisionFidelity.Box})
  local size=V(unpack(rec.size))
  assert((part.MeshSize/.28-size).Magnitude<.012,name.." size mismatch "..tostring(part.MeshSize/.28))
  local mesh=A:CreateEditableMeshAsync(part.MeshContent)
  assert(#mesh:GetFaces()==rec.faces,name.." lost triangles")
  if source[name] and name~="Injector" then assert(#mesh:GetUVs()>0,name) else assert(#mesh:GetColors()>0,name) end
  mesh:Destroy()
  result[name]={part=part,cf=CFrame.new(unpack(rec.cf)),size=size}
  task.wait()
 end
 return result
end

local function preflight(items)
 assert(not e:GetAttribute("NKP765Exterior") and ss.Rail765Button.Model.Value==e)
 assert((e.AHandle.Position-V(-648.6322,8.1206,-23.34495)).Magnitude<.002)
 for name in source do original(name) end
 local m=e:Clone()
 install(m,items)
 verify(m)
 motion(m)
 m:Destroy()
end

local items=prepare()
preflight(items)
assert(not game:GetService("RunService"):IsRunning())
install(e,items)
verify(e)
motion(e)
for _,rec in items do rec.part:Destroy() end
return "765 exterior installed, verified and motion checked"
