-- Edit-only installer. Pass the validated JSON string from CasingUpload765.
return function(assetJSON)
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local e=game.ServerStorage.RailroadStock["765"] assert(e:GetAttribute("NKP765Graphite"))
local A=game:GetService("AssetService") local V,C=Vector3.new,CFrame.new local O=V(-600,0,-23.34495)
local function fmt(v) return string.format("%.3f %.3f %.3f",v.X,v.Y,v.Z) end
local function fit(model,items,maps)
 assert(model:GetAttribute("NKP765Layout")==1 and model:GetAttribute("RailDrive") and not model:GetAttribute("NKP765Casing"))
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
 local h=model.AHandle
 local function hinge(name,d)
  local j=assert(h:FindFirstChild(name),name)
  assert(j:IsA("Motor6D") and j.Part0==h and j.Part1.Parent.Name==name)
  for _,p in j.Part1.Parent:GetDescendants() do if p:IsA("BasePart") then p.CFrame+=d end end
  j.C0+=h.CFrame:VectorToObjectSpace(d)
  assert(((h.CFrame*j.C0).Position-(j.Part1.CFrame*j.C1).Position).Magnitude<.002,name)
 end
 hinge("WhistleLever",V(-.465,0,0))
 for _,s in {-1,1} do
  local p=model[if s==1 then "Right relief seat" else "Left relief seat"]
  local pos=O+V(-88.82,12.96,4.59*s)
  p.CFrame=CFrame.lookAt(pos,pos+V(1,0,0))
 end
 -- The button keeps its detector and decal. Set the back face into the beam.
 local button=model.Tender.Delete
 button.Size=V(.62,.62,.096)
 button.CFrame=C(O+V(-152.255,6.282,3.619))*button.CFrame.Rotation
 for _,p in {model.Tender.NKP_TenderGold,model.NKP_CabGold} do
  p.SurfaceAppearance:Destroy()
  p.Color=Color3.fromRGB(255,205,85)
  p.CastShadow=false
  p.RenderFidelity=Enum.RenderFidelity.Precise
 end
 for n,p in {Tank=model.Tender.NKP_TankSkin,Jacket=model.NKP_Jacket} do
  local a=p.SurfaceAppearance
  p.Material=model.NKP_Cab.Material
  p.Color=model.NKP_Cab.Color
  a.ColorMapContent=maps[n]
  a.MetalnessMapContent=maps.Metal
  a.RoughnessMapContent=maps.Rough
  if n=="Jacket" then a.NormalMapContent=Content.none end
 end
 model:SetAttribute("NKP765Casing",1)
 local _,size=model:GetBoundingBox()
 assert((size-model:GetAttribute("StockSpawnSize")).Magnitude<.005,tostring(size).." original "..tostring(model:GetAttribute("StockSpawnSize")))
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

local catalog=game.HttpService:JSONDecode(assetJSON)
local maps={}
for n,uri in catalog.maps do
 local c=Content.fromUri(uri)
 local im=assert(A:CreateEditableImageAsync(c))
 local dim=if n=="Metal" or n=="Rough" then 32 else 1024
 assert(im.Size==Vector2.new(dim,dim),n)
 im:Destroy()
 maps[n]=c
end
local assets=prepare(catalog.meshes)
local trial=e:Clone()
fit(trial,assets,maps)
trial:Destroy()
fit(e,assets,maps)
for _,v in assets do v.part:Destroy() end
return "Installed casing and fittings on No. 765"
end
