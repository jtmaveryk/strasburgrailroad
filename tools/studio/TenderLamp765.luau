-- Rail Drive NKP 765. Apply with VehicleLighting and the mesh pair from TenderLamp765.
local e=game.ServerStorage.RailroadStock["765"]
local A=game:GetService("AssetService")
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning() and e:GetAttribute("RailDrive"))
if e:GetAttribute("NKP765BackupLamp") then return "765 backup lamp already installed" end
local function fit(model,items,front)
 local t=model.Tender
 local shell=t.NKP_Tender
 assert(shell.MeshId=="rbxassetid://99138448860832&version=1" and not t:FindFirstChild("BackupReflector"))
 local mount=t.AHandle.TenderLamp
 local lamp=mount.TenderLamp
 assert(mount.Driver.Value==model["GUI Drive"].Drive and lamp:GetAttribute("Optic")=="Rear")
 local texture=shell.TextureContent
 local size=shell.Size
 shell:ApplyMesh(items.Tender.part)
 shell.TextureContent=texture
 shell.Size=size
 local function trim(p,name,cf,sz)
  p.Name=name
  p.Anchored,p.Massless=true,true
  p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,false
  p.Size,p.CFrame=sz,cf
  p.Parent=t
  return p
 end
 local v=items.Reflector
 local bowl=trim(v.part:Clone(),"BackupReflector",v.cf,v.size)
 bowl.Material=Enum.Material.Metal
 bowl.DoubleSided=true
 bowl.Color=Color3.fromRGB(229,235,240)
 bowl.Reflectance=.095
 local function lens(name,x,width,height,hex,material,alpha)
  local p=trim(Instance.new("Part"),name,CFrame.new(front+Vector3.xAxis*x),Vector3.new(width,height,height))
  p.Shape=if name=="BackupBulb" then Enum.PartType.Ball else Enum.PartType.Cylinder
  p.Color=Color3.fromHex(hex)
  p.Material=material
  p.Transparency=alpha
  return p
 end
 local glass=lens("BackupLens",.053,.024,1.005,"91a8b6",Enum.Material.SmoothPlastic,.82)
 glass.Reflectance=.17
 local bulb=lens("BackupBulb",.198,.182,.176,"b9af95",Enum.Material.SmoothPlastic,0)
 local glow=lens("BackupGlow",.095,.012,.912,"ffd499",Enum.Material.Neon,1)
 for _,part in {bulb,glow} do
  local link=Instance.new("ObjectValue")
  link.Name=part.Name
  link.Value=part
  link.Parent=mount
 end
 -- Start just beyond the lip, aimed down the track behind the tender.
 mount.WorldCFrame=CFrame.lookAlong(front-Vector3.xAxis*.036,Vector3.new(-1,-.205,0))
 lamp:RemoveTag("RailDownlight")
 lamp:SetAttribute("BackupOptics765",true)
 lamp.Enabled=false
 lamp.Shadows=true
 lamp.Color=Color3.fromRGB(255,222,166)
 lamp.Brightness,lamp.Range,lamp.Angle=4.2,82,32
 model:SetAttribute("NKP765BackupLamp",1)
end

local function mesh(id,fidelity)
 return A:CreateMeshPartAsync(Content.fromUri(id),{RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=fidelity})
end
local front=Vector3.new(-752.062012,15.696396,-23.344942)
local items={
 Tender={part=mesh("rbxassetid://93891020079325&version=1",e.Tender.NKP_Tender.CollisionFidelity)},
 Reflector={part=mesh("rbxassetid://87451879381912&version=1",Enum.CollisionFidelity.Box),
  cf=CFrame.new(-751.850037,15.696396,-23.344942),size=Vector3.new(.344,1.078,1.078)},
}
assert((items.Tender.part.MeshSize-e.Tender.NKP_Tender.MeshSize).Magnitude<.001)
local copy=e:Clone()
fit(copy,items,front)
local _,bounds=copy:GetBoundingBox()
assert((bounds-copy:GetAttribute("StockSpawnSize")).Magnitude<.002)
assert(copy.Tender.NKP_Tender:FindFirstChildOfClass("SurfaceAppearance"))
assert(copy.Tender.NKP_Coal.MeshId==e.Tender.NKP_Coal.MeshId)
copy:Destroy()
assert(not game:GetService("RunService"):IsRunning())
fit(e,items,front)
for _,item in items do item.part:Destroy() end
return "765 backup lamp fitted"
