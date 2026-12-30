-- Install with the shared path, server module and client scripts in this revision.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local e=game.ServerStorage.RailroadStock["765"] assert(e:GetAttribute("NKP765Graphite"))
local A=game:GetService("AssetService") local V,C=Vector3.new,CFrame.new local O=V(-600,0,-23.34495)
local function fmt(v) return string.format("%.3f %.3f %.3f",v.X,v.Y,v.Z) end
local function fit(model,items,path)
 assert(model:GetAttribute("RailDrive") and model:GetAttribute("StockId")=="stock-765")
 local floor=model["Cab floor"]
 floor:SetAttribute("Survey",floor.CFrame:ToObjectSpace(C(O)))
 local start=C(O)*path.rest
 for n,v in items do
  local p=model:FindFirstChild("NKP_"..n,true)
  if p then
   local texture=p.TextureContent
   p:ApplyMesh(v.part)
   p.TextureContent=texture
  else
   p=v.part:Clone()
   p.Name="NKP_"..n
   p.Anchored,p.Massless=true,true
   p.CanCollide,p.CanTouch,p.CanQuery=false,false,n=="Shovel"
   p.Color=Color3.new(1,1,1)
   p.Material=Enum.Material.SmoothPlastic
   p.DoubleSided=true
   p.Parent=model.Tender
  end
  p.Size=v.size
  p.CFrame=v.cf
  if n=="Shovel" or n=="ShovelLoad" then
   p.CFrame=start*v.cf
   p:SetAttribute("Piece",v.cf)
   if n=="Shovel" then
    p:SetAttribute("Grip",path.rest*v.cf)
    local click=p:FindFirstChildOfClass("ClickDetector") or Instance.new("ClickDetector")
    click.MaxActivationDistance=10
    click.Parent=p
   else p.Transparency=1 end
  end
  if n:match("^Flame") then p:SetAttribute("FullSize",p.Size) end
 end
 model.NKP_Firebed.Coals.Range=3.74
 model:SetAttribute("NKP765HandFiring",1)
 local _,bounds=model:GetBoundingBox()
 assert((bounds-model:GetAttribute("StockSpawnSize")).Magnitude<.005,tostring(bounds))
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
  items[name]={part=part,cf=C(unpack(v.cf)),size=V(unpack(v.size))}
  task.wait()
 end
 return items
end
local function verify(train)
 assert(train:GetAttribute("NKP765HandFiring") and train:GetAttribute("RailDrive"))
 local rack=train.Tender.NKP_Shovel
 assert(rack.CanQuery and rack.ClickDetector and train.Tender.NKP_ShovelLoad.Transparency==1)
 assert(train.NKP_Firebed.Size.X>6 and train.NKP_Hearth.Size.X>6.9 and train.NKP_GrateCoal.Size.X>6)
 assert(train.Tender.NKP_BunkerCrown.Size.X>19 and train.Tender.NKP_GateCoal.Size.Z>3)
 for _,p in {train.NKP_Boiler,train.NKP_Hearth,train.Tender.NKP_Shovel,train.Tender.NKP_GateCoal,train.Tender.NKP_CoalStage} do
  assert(not p.CanCollide and p.Massless,p.Name)
 end
end
local records=game.HttpService:JSONDecode([==[{"Flame2":{"cf":[-677.3173828125,12.869999885559082,-23.34500503540039,1,0,0,0,1,0,0,0,1],"faces":5592,"uri":"rbxassetid://121649458061016&version=1","size":[5.699089527130127,4.554626941680908,4.047086238861084]},"GrateCoal":{"cf":[-677.3557739257812,13.05604362487793,-23.329004287719727,1,0,0,0,1,0,0,0,1],"faces":16875,"uri":"rbxassetid://121282365485120&version=1","size":[6.817354679107666,0.9050019979476929,5.049580097198486]},"Flame1":{"cf":[-677.2463989257812,12.869999885559082,-23.360319137573242,1,0,0,0,1,0,0,0,1],"faces":5592,"uri":"rbxassetid://109283493990051&version=1","size":[5.730240821838379,4.742394924163818,3.9422223567962646]},"Boiler":{"cf":[-651.0706176757812,14.710193634033203,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"faces":2045,"uri":"rbxassetid://87448967218117&version=1","size":[57.66033935546875,14.002572059631348,11.849142074584961]},"Firebed":{"cf":[-677.3482055664062,12.894190788269043,-23.34494972229004,1,0,0,0,1,0,0,0,1],"faces":7560,"uri":"rbxassetid://103089826589916&version=1","size":[6.7725114822387695,0.9270932078361511,5.110000133514404]},"CoalStage":{"cf":[-693.9144287109375,13.475024223327637,-23.34494972229004,1,0,0,0,1,0,0,0,1],"faces":2248,"uri":"rbxassetid://127624617955492&version=1","size":[2.7211530208587646,4.819952487945557,4.150000095367432]},"ShovelLoad":{"cf":[1.8587857484817505,0.15071189403533936,0.008052707649767399,1,0,0,0,1,0,0,0,1],"faces":820,"uri":"rbxassetid://121459092168739&version=1","size":[1.0379455089569092,0.3094857931137085,0.7477024793624878]},"GateCoal":{"cf":[-693.4973754882812,12.597671508789062,-23.366193771362305,1,0,0,0,1,0,0,0,1],"faces":8036,"uri":"rbxassetid://89064416552552&version=1","size":[1.6977990865707397,2.3460090160369873,3.555562734603882]},"Shovel":{"cf":[0.7990000247955322,0.14999999105930328,0,1,0,0,0,1,0,0,0,1],"faces":716,"uri":"rbxassetid://88295386890431&version=1","size":[3.5320000648498535,0.47999998927116394,0.921999990940094]},"BunkerCrown":{"cf":[-710.8358154296875,20.41537857055664,-23.315317153930664,1,0,0,0,1,0,0,0,1],"faces":8300,"uri":"rbxassetid://103942313058688&version=1","size":[22.626379013061523,1.8521206378936768,12.181845664978027]},"Flame3":{"cf":[-677.1801147460938,12.869999885559082,-23.356834411621094,1,0,0,0,1,0,0,0,1],"faces":5592,"uri":"rbxassetid://105347862724104&version=1","size":[5.5456366539001465,4.682291507720947,4.037724018096924]},"Hearth":{"cf":[-677.323974609375,13.930000305175781,-23.245698928833008,1,0,0,0,1,0,0,0,1],"faces":6240,"uri":"rbxassetid://85849360975114&version=1","size":[6.998000621795654,4.299999237060547,5.998499870300293]}}]==])
local path=require(game.ReplicatedStorage.FiremanPath765) local items=prepare(records) local copy=e:Clone() fit(copy,items,path) verify(copy) copy:Destroy() fit(e,items,path) verify(e) return "765 firing equipment installed"
