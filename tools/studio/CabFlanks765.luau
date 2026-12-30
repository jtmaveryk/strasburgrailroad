assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local e=game.ServerStorage.RailroadStock["765"] assert(e:GetAttribute("NKP765Graphite"))
local A=game:GetService("AssetService") local V,C=Vector3.new,CFrame.new local O=V(-600,0,-23.34495)
local function fmt(v) return string.format("%.3f %.3f %.3f",v.X,v.Y,v.Z) end
local function fit(model,items,paint,relief)
 assert(model:GetAttribute("NKP765BellMount")==1 and model:GetAttribute("RailDrive") and not model:GetAttribute("NKP765CabFlanks"))
 for name,v in items do
  if name~="TankSkin" then assert(model:FindFirstChild("NKP_"..name,true).MeshId==v.old) end
 end
 for name,v in items do
  local p=model:FindFirstChild("NKP_"..name,true)
  if name=="TankSkin" then
   p=v.part:Clone()
   p.Anchored,p.Massless=true,true
   p.CanCollide,p.CanQuery,p.CanTouch=false,false,false
   p.Material=Enum.Material.Metal
   p.Name="NKP_TankSkin"
   p.Color=Color3.new(1,1,1)
   local finish=Instance.new("SurfaceAppearance")
   finish.ColorMapContent=paint
   finish.NormalMapContent=relief
   finish.Parent=p
   p.Parent=model.Tender
  else
   local texture=p.TextureContent
   p:ApplyMesh(v.part)
   p.TextureContent=texture
  end
  p.Size,p.CFrame=v.size,v.cf
 end
 for _,side in {"Left","Right"} do
  local s=if side=="Left" then -1 else 1
  local seat=model[side.." relief seat"]
  local eye=O+V(-88.35,12.96,s*3.55)
  local angle=math.rad(52)
  seat.CFrame=CFrame.lookAt(eye,eye+V(math.sin(angle),0,-s*math.cos(angle)))
 end
 model:SetAttribute("NKP765CabFlanks",1)
 local _,size=model:GetBoundingBox()
 assert((size-model:GetAttribute("StockSpawnSize")).Magnitude<.005,tostring(size))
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

local records=game.HttpService:JSONDecode([==[{"TankDetails":{"cf":[-723.3392333984375,10.1953125,-23.344945907592775,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[59.41542053222656,16.894338607788087,14.201008796691895],"faces":1390,"uri":"rbxassetid://105360338150632&version=1","old":"rbxassetid://131060023151956&version=1"},"Roof":{"cf":[-686.788330078125,19.996028900146486,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[14.207964897155762,5.0967278480529789,17.670194625854493],"faces":9852,"uri":"rbxassetid://108435140904694&version=1","old":"rbxassetid://71700599349660&version=1"},"Backhead":{"cf":[-685.218994140625,15.559938430786133,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[9.473999977111817,9.464228630065918,14.098286628723145],"faces":6901,"uri":"rbxassetid://94023864602876&version=1","old":"rbxassetid://137074344387576&version=1"},"TankSkin":{"cf":[-722.8179931640625,11.945499420166016,-23.34494972229004,1,0,0,0,1,0,0,0,1],"size":[55.93401336669922,10.370999336242676,14.621999740600586],"faces":8,"uri":"rbxassetid://124853713767054&version=1"},"Casting":{"cf":[-653.8563232421875,10.970320701599121,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[78.18446350097656,17.097339630126954,14.554057121276856],"faces":6109,"uri":"rbxassetid://126178642010656&version=1","old":"rbxassetid://85763805690213&version=1"},"AirPumps":{"cf":[-649.3804321289063,12.018077850341797,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[69.35745239257813,17.582082748413087,12.171428680419922],"faces":6734,"uri":"rbxassetid://91078227850024&version=1","old":"rbxassetid://121216713757732&version=1"},"CabReturns":{"cf":[-690.2789306640625,16.43524932861328,-23.34494972229004,1,0,0,0,1,0,0,0,1],"size":[1.1358712911605836,11.521501541137696,14.749395370483399],"faces":5222,"uri":"rbxassetid://102344872351736&version=1","old":"rbxassetid://89469329319524&version=1"}}]==])
local paint=Content.fromUri("rbxassetid://129092773757956&version=1")
local relief=Content.fromUri("rbxassetid://109779579132160&version=1")
for _,u in {paint,relief} do local i=assert(A:CreateEditableImageAsync(u)) assert(i.Size==Vector2.new(1024,1024)) i:Destroy() end
local assets=prepare(records)
local trial=e:Clone()
fit(trial,assets,paint,relief)
trial:Destroy()
fit(e,assets,paint,relief)
for _,v in assets do v.part:Destroy() end
return "Installed cab and tank panels"
