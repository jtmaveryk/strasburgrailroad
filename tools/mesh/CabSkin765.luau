-- Reproject only 765's cab meshes onto the cab maps. Keep existing geometry and pivots.
local e=game.ServerStorage.RailroadStock["765"]
local A=game:GetService("AssetService")
assert(game.PlaceId==5690559708 and e:GetAttribute("NKP765Returns") and not game:GetService("RunService"):IsRunning())
local img=A:CreateEditableImageAsync(e.NKP_Firebox:FindFirstChildOfClass("SurfaceAppearance").ColorMapContent)
local size=img.Size
local palette=img:ReadPixelsBuffer(Vector2.zero,size)
img:Destroy()
local function sample(v)
 local i=4*((math.floor(v.X*size.X)%size.X)+size.X*(math.floor(v.Y*size.Y)%size.Y))
 return Color3.fromRGB(buffer.readu8(palette,i),buffer.readu8(palette,i+1),buffer.readu8(palette,i+2))
end
local function refinish(name)
 local p=e:FindFirstChild("NKP_"..name,true)
 local fromPalette=p:FindFirstChildOfClass("SurfaceAppearance")
 if fromPalette then assert(fromPalette.ColorMap=="rbxassetid://96084121293939") end
 local mesh=A:CreateEditableMeshAsync(p.MeshContent,{FixedSize=false})
 local positions,colors,uvs={},{},{}
 local free=mesh:GetUVs()
 local original={}
 if fromPalette then for _,i in free do original[i]=mesh:GetUV(i) end end
 for _,id in mesh:GetVertices() do
  positions[id]=p.CFrame*(mesh:GetPosition(id)*p.Size/p.MeshSize)+Vector3.new(600,0,23.34495)
 end
 for _,f in mesh:GetFaces() do
  local ids=mesh:GetFaceVertices(f)
  local a,b,c=positions[ids[1]],positions[ids[2]],positions[ids[3]]
  local at=(a+b+c)/3
  local normal=(b-a):Cross(c-a):Abs()
  local col
  if fromPalette then
   local t=mesh:GetFaceUVs(f)
   col=sample((original[t[1]]+original[t[2]]+original[t[3]])/3)
  else
   col=mesh:GetColor(mesh:GetFaceColors(f)[1])
  end
  local wood=name=="Lining" and col.R>col.G*1.4
  local deck=name=="CabDetail" and math.abs(at.Y-11.014)<.01 and normal.Y>.001 and math.abs(at.Z)<3.21
  local furnace=name=="Firebox" or name=="FireLeft" or name=="FireRight"
  if wood then
   col=Color3.new(col.R*.76,col.G*.84,col.B*.92)
  elseif deck then
   col=Color3.fromHex("404044")
  elseif name=="FireLeft" or name=="FireRight" then
   col=col:Lerp(Color3.fromHex("494646"),if col.R>.11 then .44 else .12)
  elseif name=="Firebox" then
   col=col:Lerp(Color3.fromHex("393935"),if col.R>.09 then .38 else .12)
  elseif name=="Manifold" and col.R>col.G*2 then
   col=col:Lerp(Color3.fromHex("872f24"),.45)
  elseif name=="Lining" or col.R<.2 then
   col=col:Lerp(Color3.fromHex("333536"),.18)
  end
  local key=col:ToHex()
  colors[key]=colors[key] or mesh:AddColor(col,1)
  local k=colors[key]
  mesh:SetFaceColors(f,{k,k,k})
  local uv={}
  for j,id in ids do
   local v=positions[id]
   local x,y,z=-v.X,v.Y,v.Z
   local u,t
   if wood then
    u=512+(x-85.09)*102
    if y>17 then
     t=159+math.atan2(z,y-14.65)*92
    else
     t=159+(y-12)*42*math.sign(z)
    end
   elseif deck then
    u,t=512+z*120,735+(x-84.3)*42
   elseif furnace then
    u=512+66*(if normal.X>=normal.Z then z else x-83)
    t=590-32*(if normal.Y>math.max(normal.X,normal.Z) then x-83 else y-13.774)
   else
    local scale=if name=="Lining" or name=="CabDetail" or name=="Manifold" then 30 elseif name=="BackheadFittings" then 40 elseif name=="Throttle" then 98 else 65
    u=512+(if normal.X>=normal.Z then z else x-85)*scale
    t=516-(if normal.Y>math.max(normal.X,normal.Z) then x-85 else y-(if name=="Quadrant" then 20 else (if name=="Throttle" then 18.5 else 16.5)))*scale
   end
   if name=="Throttle" or name=="Quadrant" or name=="BackheadFittings" then
    u=220+(u-512)*.79
   end
   local tile=Vector2.new(math.clamp(u,5,1019),math.clamp(t,if wood then 6 elseif deck then 726 else 326,if wood then 313 elseif deck then 1018 else 713))/1024
   if not uvs[tile] then
    local index=table.remove(free)
    if index then mesh:SetUV(index,tile) else index=mesh:AddUV(tile) end
    uvs[tile]=index
   end
   uv[j]=uvs[tile]
  end
  mesh:SetFaceUVs(f,uv)
 end
 mesh:RemoveUnused()
 local part=A:CreateMeshPartAsync(Content.fromObject(mesh),{RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=p.CollisionFidelity})
 assert((mesh:GetSize()-p.MeshSize).Magnitude<.001 and mesh:GetCenter().Magnitude<.001,name)
 return {mesh=mesh,part=part,old=p.MeshId}
end
local items={}
for _,name in {"Lining","FireLeft","FireRight","Firebox","CabDetail","Throttle","Quadrant","BackheadFittings","Manifold","DialTrim"} do
 items[name]=refinish(name)
end
return items
