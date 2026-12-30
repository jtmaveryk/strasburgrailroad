assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local e=(game.ServerStorage.RailroadStock:FindFirstChild("765") or workspace["765"]) assert(e:GetAttribute("NKP765Layout")==1 and e:GetAttribute("RailDrive"))
local A=game:GetService("AssetService") local V,C=Vector3.new,CFrame.new local O=V(-600,0,-23.34495)
local function fmt(v) return string.format("%.3f %.3f %.3f",v.X,v.Y,v.Z) end
local tank=e.Tender.NKP_Tender
local lids={e.Tender.NKP_Hatch1,e.Tender.NKP_Hatch2,e.Tender.NKP_Hatch3}
local function fit(model,items)
 local tank=model.Tender.NKP_Tender
 local finish=tank.SurfaceAppearance
 assert(tank.MeshId:find("94015919875802") and finish.ColorMap:find("83310063464790"))
 local lids={}
 for i=1,3 do
  local p=model.Tender["NKP_Hatch"..i]
  assert(p.MeshId:find("132171270141419") and p:FindFirstChildOfClass("ClickDetector"))
  assert(p:GetAttribute("Hinge") and p:GetAttribute("Open")==false and p.CanQuery)
  local a=p.SurfaceAppearance
  assert(a.ColorMap:find("96084121293939") or a.ColorMap==finish.ColorMap)
  for _,key in {"NormalMap","MetalnessMap","RoughnessMap","AlphaMode","Color"} do assert(a[key]==finish[key],key) end
  assert(p.Material==tank.Material and p.MaterialVariant==tank.MaterialVariant and p.Reflectance==tank.Reflectance)
  local d=items["Hatch"..i]
  assert((d.part.MeshSize-p.MeshSize).Magnitude<.001)
  table.insert(lids,p)
 end
 for i,p in lids do
  local cf,size=p.CFrame,p.Size
  p:ApplyMesh(items["Hatch"..i].part)
  p.Size,p.CFrame=size,cf
  p.Color=tank.Color
  p.SurfaceAppearance.ColorMap=finish.ColorMap
 end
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

local records=game.HttpService:JSONDecode([==[{"Hatch2":{"cf":[-738.3551635742188,17.561140060424806,-23.393630981445314,1,0,0,0,1,0,0,0,1],"size":[5.154187202453613,0.40514639019966128,2.9444580078125],"faces":356,"uri":"rbxassetid://131083252142701&version=1","old":"rbxassetid://132171270141419&version=1"},"Hatch1":{"cf":[-733.0911865234375,17.561140060424806,-23.393630981445314,1,0,0,0,1,0,0,0,1],"size":[5.154187202453613,0.40514639019966128,2.9444580078125],"faces":356,"uri":"rbxassetid://73680216618030&version=1","old":"rbxassetid://132171270141419&version=1"},"Hatch3":{"cf":[-743.6192016601563,17.561140060424806,-23.393630981445314,1,0,0,0,1,0,0,0,1],"size":[5.154187202453613,0.40514639019966128,2.9444580078125],"faces":356,"uri":"rbxassetid://77405372385343&version=1","old":"rbxassetid://132171270141419&version=1"}}]==])
local items=prepare(records)
assert(e.Parent==game.ServerStorage.RailroadStock)
local original={}
for i,p in lids do
 original[i]={cf=p.CFrame,hinge=p:GetAttribute("Hinge"),click=p:FindFirstChildOfClass("ClickDetector"),size=p.Size,mesh=p.MeshId}
end
local sample=e:Clone() fit(sample,items) sample:Destroy()
fit(e,items)
for i,p in lids do
 local old=original[i]
 assert(p.MeshId==items["Hatch"..i].part.MeshId and p.CFrame==old.cf and p.Size==old.size and p:GetAttribute("Hinge")==old.hinge and old.click.Parent==p)
 assert(p.SurfaceAppearance.ColorMap==tank.SurfaceAppearance.ColorMap and p.Color==tank.Color)
end
for _,d in items do d.part:Destroy() end
return "Matched all three hatch lids on "..e:GetFullName()
