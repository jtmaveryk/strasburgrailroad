assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local e=game.ServerStorage.RailroadStock["765"] assert(e:GetAttribute("NKP765Graphite"))
local A=game:GetService("AssetService") local V,C=Vector3.new,CFrame.new local O=V(-600,0,-23.34495)
local function fmt(v) return string.format("%.3f %.3f %.3f",v.X,v.Y,v.Z) end
local function fit(model,items)
 assert(model:GetAttribute("NKP765Service")==1 and model:GetAttribute("RailDrive") and not model:GetAttribute("NKP765BellMount"))
 for name,v in items do
  local p=assert(model["NKP_"..name])
  assert(p.MeshId==v.old)
 end
 for name,v in items do
  local p=model["NKP_"..name]
  local texture=p.TextureContent
  p:ApplyMesh(v.part)
  p.TextureContent=texture
  p.Size,p.CFrame=v.size,v.cf
 end
 local ref=model.NKP_Graphite.SurfaceAppearance
 for _,p in {model.NKP_StaySheets,model.NKP_StayHeads} do
  p.Material=model.NKP_Graphite.Material
  p.Color=model.NKP_Graphite.Color
  p.SurfaceAppearance:Destroy()
  ref:Clone().Parent=p
 end
 -- A lighter crown picks up reflected light under the running board.
 model.NKP_StayHeads.SurfaceAppearance.Color=Color3.fromRGB(163,165,168)
 model:SetAttribute("NKP765BellMount",1)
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

local records=game.HttpService:JSONDecode([==[{"StaySheets":{"cf":[-650.5806884765625,10.351712226867676,-23.344945907592775,1,0,0,0,1,0,0,0,1],"size":[59.50141525268555,7.3074235916137699,10.049829483032227],"faces":1832,"uri":"rbxassetid://131100527771896&version=1","old":"rbxassetid://95122820579517&version=1"},"Instruments":{"cf":[-681.43505859375,17.810523986816408,-23.027463912963868,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[1.673466682434082,4.683282375335693,12.585600852966309],"faces":3534,"uri":"rbxassetid://95945564109591&version=1","old":"rbxassetid://129019088696177&version=1"},"Pilot":{"cf":[-618.622314453125,11.834452629089356,-23.34494972229004,-1,0,-8.742277657347586e-8,0,1,0,8.742277657347586e-8,0,-1],"size":[8.167410850524903,20.51931381225586,14.28205680847168],"faces":10680,"uri":"rbxassetid://110304108358587&version=1","old":"rbxassetid://74900713583094&version=1"}}]==])
local assets=prepare(records)
local trial=e:Clone()
fit(trial,assets)
trial:Destroy()
fit(e,assets)
for _,v in assets do v.part:Destroy() end
return "Installed bell and damper assemblies on No. 765"
