assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local e=game.ServerStorage.RailroadStock["765"] assert(e:GetAttribute("NKP765Graphite"))
local A=game:GetService("AssetService") local V,C=Vector3.new,CFrame.new local O=V(-600,0,-23.34495)
local function fmt(v) return string.format("%.3f %.3f %.3f",v.X,v.Y,v.Z) end
local function fit(model,items)
 assert(model:GetAttribute("NKP765CabFlanks")==1 and model:GetAttribute("RailDrive") and not model:GetAttribute("NKP765CabPanels"))
 for name,v in items do
  local p=assert(model:FindFirstChild("NKP_"..name,true))
  assert(p.MeshId==v.old)
 end
 for name,v in items do
  local p=model:FindFirstChild("NKP_"..name,true)
  local texture=p.TextureContent
  p:ApplyMesh(v.part)
  p.TextureContent=texture
  p.Size,p.CFrame=v.size,v.cf
 end
 for _,n in {"Hatch2","Hatch3"} do
  local lid=model.Tender["NKP_"..n]
  assert(lid.MeshId==items.Hatch1.old)
  local cf,size=lid.CFrame,lid.Size
  lid:ApplyMesh(items.Hatch1.part)
  lid.Size,lid.CFrame=size,cf
 end
 model:SetAttribute("NKP765CabPanels",1)
 local _,size=model:GetBoundingBox()
 assert((size-model:GetAttribute("StockSpawnSize")).Magnitude<.005)
end
local function prepare(records)
 local items={}
 for name,v in records do
  assert(v.uri:match("^rbxassetid://%d+"))
  local part=A:CreateMeshPartAsync(Content.fromUri(v.uri),{RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=Enum.CollisionFidelity.Box})
  assert(part and part.MeshId:match("%d+")==v.uri:match("%d+"))
  local mesh=A:CreateEditableMeshAsync(part.MeshContent)
  assert(mesh and #mesh:GetFaces()==v.faces,name.." face count "..tostring(mesh and #mesh:GetFaces()))
  mesh:Destroy()
  items[name]={part=part,old=v.old,cf=C(unpack(v.cf)),size=V(unpack(v.size))}
  task.wait()
 end
 return items
end

local records=game.HttpService:JSONDecode([==[{"CabReturns":{"cf":[-690.2789306640625,16.43524932861328,-23.34494972229004,1,0,0,0,1,0,0,0,1],"size":[1.1358712911605836,11.521501541137696,14.749395370483399],"faces":5102,"uri":"rbxassetid://101525596147200&version=1","old":"rbxassetid://102344872351736&version=1"},"Tender":{"cf":[-722.1575317382813,11.918856620788575,-23.344528198242189,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[60.10874557495117,18.591209411621095,15.210393905639649],"faces":7844,"uri":"rbxassetid://94015919875802&version=1","old":"rbxassetid://76499364806283&version=1"},"Backhead":{"cf":[-685.218994140625,15.559938430786133,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[9.473999977111817,9.464228630065918,14.098286628723145],"faces":6901,"uri":"rbxassetid://80410410745530&version=1","old":"rbxassetid://94023864602876&version=1"},"Lining":{"cf":[-685.0899658203125,16.888713836669923,-23.34494972229004,1,0,0,0,1,0,0,0,1],"size":[9.490005493164063,10.437427520751954,14.320000648498536],"faces":7856,"uri":"rbxassetid://137134017001069&version=1","old":"rbxassetid://115125680551621&version=1"},"AirPumps":{"cf":[-649.3804321289063,12.018077850341797,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[69.35745239257813,17.582082748413087,12.171428680419922],"faces":6574,"uri":"rbxassetid://105439064794938&version=1","old":"rbxassetid://91078227850024&version=1"},"Boiler":{"cf":[-651.0706176757813,14.710193634033204,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[57.66033935546875,14.002572059631348,11.849142074584961],"faces":2029,"uri":"rbxassetid://131208230481904&version=1","old":"rbxassetid://87448967218117&version=1"},"Hatch1":{"cf":[-733.0911865234375,17.561140060424806,-23.393630981445314,1,0,0,0,1,0,0,0,1],"size":[5.154187202453613,0.40514639019966128,2.9444580078125],"faces":356,"uri":"rbxassetid://132171270141419&version=1","old":"rbxassetid://85491066165552&version=1"},"StaySheets":{"cf":[-650.5806884765625,11.074000358581543,-23.34494972229004,1,0,0,0,1,0,0,0,1],"size":[59.50141525268555,8.751999855041504,11.579999923706055],"faces":1864,"uri":"rbxassetid://85586606785599&version=1","old":"rbxassetid://131100527771896&version=1"},"Casting":{"cf":[-653.8563232421875,10.970320701599121,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[78.18446350097656,17.097339630126954,14.408227920532227],"faces":6085,"uri":"rbxassetid://139201212638425&version=1","old":"rbxassetid://126178642010656&version=1"},"Jacket":{"cf":[-656.586669921875,15.786909103393555,-23.344947814941408,1,0,0,0,1,0,0,0,1],"size":[47.314666748046878,11.711997985839844,11.71199893951416],"faces":622,"uri":"rbxassetid://135266755705368&version=1","old":"rbxassetid://91086115678964&version=1"},"SheetMetal":{"cf":[-685.375,16.496326446533204,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[10.446000099182129,11.399344444274903,14.680000305175782],"faces":5160,"uri":"rbxassetid://81330045153305&version=1","old":"rbxassetid://138881811847110&version=1"}}]==])
local assets=prepare(records)
local trial=e:Clone()
fit(trial,assets)
trial:Destroy()
fit(e,assets)
for _,v in assets do v.part:Destroy() end
return "Installed rear cab, seating, firebox and tender deck on No. 765"
