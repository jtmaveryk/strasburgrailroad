local total,rows,meshes,patterns,unions={},{},{},{},{}
local function bump(t,k,n) t[k]=(t[k] or 0)+(n or 1) end
local lib=game.ServerStorage.RailroadStock
for _,m in lib:GetChildren() do
 local r={name=m.Name,id=m:GetAttribute("StockId")}
 local function count(k,n) bump(r,k,n) bump(total,k,n) end
 for j,p in m:GetDescendants() do
  if j%1200==0 then task.wait() end
  if p:IsA("Model") and p:GetAttribute("StockWeldRecipe") then count('recipes') end
  if not p:IsA("BasePart") then continue end
  local c=p.ClassName
  local typ=c
  local mesh=p:FindFirstChildWhichIsA("DataModelMesh")
  if mesh then typ=mesh.ClassName if mesh:IsA("SpecialMesh") then typ=mesh.MeshType.Name end
  elseif p:IsA("Part") then typ=p.Shape.Name end
  local visual=p.Transparency<.99
  local dec,other=0,0
  for _,q in p:GetChildren() do
   if q:IsA("Decal") then dec+=1 if q:IsA("Texture") then bump(patterns,q.Texture) end elseif not q:IsA("DataModelMesh") then other+=1 end
  end
  count('parts') count(typ)
  if c=="MeshPart" then bump(meshes,p.MeshId) if p.TextureID~="" then count("texMesh") end end
  if c=="UnionOperation" then local tri=p.TriangleCount count("unionTris",tri) bump(unions,tostring(tri)) if p.UsePartColor then count("unionFlat") end if p.CanCollide then count("unionHit") end if dec>0 then count("unionDec") end end
  if visual then count("visible") end
  if not p.Anchored then count("unanchored") end
  if p.CanCollide then count("hit") end
  if p.Massless then count("massless") end
  if p:HasTag('RailFineDetail') then count('trim') end
  if other==0 and visual then
   count("plain")
   if dec==0 then count("bare") end
   if not p.CanCollide then count("decor") if dec==0 then count("clean") end end
  end
 end
 table.insert(rows,r)
end
table.sort(rows,function(a,b)return a.id<b.id end)
local function rank(t)
 local a={} for k,v in t do table.insert(a,{k,v}) end table.sort(a,function(x,y)return x[2]>y[2] end) return a end
return game.HttpService:JSONEncode({rows=rows,total=total,meshes=rank(meshes),patterns=rank(patterns),unions=rank(unions)})
