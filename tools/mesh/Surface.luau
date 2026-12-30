-- Source surfaces for the untextured primitive shapes in the fleet.
-- All dimensions in studs, in the part's own unrotated frame.
local X,Y,Z=Vector3.xAxis,Vector3.yAxis,Vector3.zAxis
local function primitive(kind,size)
 local s=size*.5
 local v,t,n={},{},{}
 local function vertex(p) table.insert(v,p*s) return #v end
 local function tri(i,j,k,na,nb,nc)
  local a,b,c=v[i],v[j],v[k]
  local u=(b-a):Cross(c-a).Unit
  if not na then na=u end
  nb=nb or na nc=nc or na
  if u:Dot(na+nb+nc)<0 then j,k,nc,nb=k,j,nb,nc end
  local f=#t
  t[f+1]=i t[f+2]=j t[f+3]=k n[f+1]=na n[f+2]=nb n[f+3]=nc
 end
 local function quad(a,b,c,d,up)
  tri(a,b,c,up) tri(a,c,d,up)
 end
 if kind=="Block" or kind=="Wedge" then
  for _,p in {-X-Y-Z,X-Y-Z,X-Y+Z,-X-Y+Z,-X+Y+Z,X+Y+Z} do vertex(p) end
  quad(1,2,3,4,-Y)
  quad(4,3,6,5,Z)
  if kind=="Block" then
   vertex(-X+Y-Z) vertex(X+Y-Z)
   quad(5,6,8,7,Y) quad(1,2,8,7,-Z)
   quad(1,4,5,7,-X) quad(2,8,6,3,X)
  else
   tri(1,5,4,-X) tri(2,3,6,X)
   quad(1,2,6,5,Vector3.new(0,s.Z,-s.Y).Unit)
  end
 elseif kind=="Cylinder" then
  local diameter=math.max(size.Y,size.Z)
  local count=if diameter<=.12 then 8 elseif diameter<=.3 then 10 elseif diameter<=.72 then 14 elseif diameter<=1.7 then 20 elseif diameter<=3.8 then 28 elseif diameter<=7 then 36 else 48
  local ns={}
  for i=0,count-1 do
   local a=i*math.pi*2/count
   local p=Y*math.cos(a)+Z*math.sin(a)
   vertex(-X+p) vertex(X+p)
   ns[i]=(p/s).Unit
  end
  for i=0,count-1 do
   local j=(i+1)%count
   local a,b=i*2+1,j*2+1
   tri(a,b,b+1,ns[i],ns[j],ns[j])
   tri(a,b+1,a+1,ns[i],ns[j],ns[i])
   if i>0 and j~=0 then
    tri(1,b,a,-X) tri(2,a+1,b+1,X)
   end
  end
 elseif kind=="Rivet" then
  local g=(1+math.sqrt(5))/2
  for _,i in {-1,1} do for _,j in {-g,g} do
   vertex(Vector3.new(0,i,j)/g)
   vertex(Vector3.new(i,j,0)/g)
   vertex(Vector3.new(j,0,i)/g)
  end end
  for i=1,10 do for j=i+1,11 do for k=j+1,12 do
   local a,b,c=v[i]/s,v[j]/s,v[k]/s
   if math.max((a-b).Magnitude,(a-c).Magnitude,(b-c).Magnitude)<1.24 then
    tri(i,j,k,a.Unit,b.Unit,c.Unit)
   end
  end end end
  assert(#t==60)
 elseif kind=="Ball" then
  local count=if size.Magnitude<.4 then 8 elseif size.Magnitude<1.2 then 12 elseif size.Magnitude<4 then 16 else 24
  local a=vertex(-Y)
  local rings=count/2-1
  local ns={-Y}
  for ring=1,rings do
   local angle=math.pi*(ring/(rings+1)-.5)
   for i=0,count-1 do
    local theta=2*math.pi*i/count
    local p=Y*math.sin(angle)+(X*math.cos(theta)+Z*math.sin(theta))*math.cos(angle)
    ns[vertex(p)]=(p/s).Unit
   end
  end
  local b=vertex(Y) ns[b]=Y
  local function sphere(i,j,k) tri(i,j,k,ns[i],ns[j],ns[k]) end
  for i=0,count-1 do
   local u,z=i+2,(i+1)%count+2
   sphere(a,u,z)
   for j=1,rings-1 do
    sphere(u,z,u+count) sphere(u+count,z,z+count)
    u+=count z+=count
   end
   sphere(b,z,u)
  end
 else error("Unknown primitive "..kind) end
 return {pos=v,faces=t,norm=n,norms=false}
end
local assets=game:GetService("AssetService")
local function generate(job)
 local mesh=assert(assets:CreateEditableMesh(),"Studio has insufficient mesh memory")
 local colorIds,normals={},{}
 local function color(v)
  local key=math.round(v.X*255)*65536+math.round(v.Y*255)*256+math.round(v.Z*255)
  if not colorIds[key] then colorIds[key]=mesh:AddColor(Color3.new(v.X,v.Y,v.Z),1) end
  return colorIds[key]
 end
 local function normal(v)
  local id=normals[v]
  if not id then id=mesh:AddNormal(v) normals[v]=id end
  return id
 end
 local lo=Vector3.one*math.huge local hi=-lo
 local count=0
 local function append(part)
  local cf=job.frame:ToObjectSpace(part.cf)
  local surface=part.kind=="Solid" and getSurface(part.record) or primitive(part.kind,part.size)
  local scale=if part.kind=="Solid" then part.size/part.record.size else Vector3.one
  local verts={}
  local function point(i)
   local point=verts[i]
   if not point then
    local v=cf*(surface.pos[i]*scale)
    lo=lo:Min(v) hi=hi:Max(v)
    point=mesh:AddVertex(v)
    verts[i]=point
   end
   return point
  end
  local uniform=job.tint or part.color
  local col=uniform and color(job.tint and Vector3.one or part.color)
  local normCache={}
  local function n(j)
   local k=surface.norms and surface.norms[j] or j
   if normCache[k] then return normCache[k] end
   local v=cf:VectorToWorldSpace(surface.norm[k]/scale)
   if not (v.Magnitude>0) then return nil end
   local idx=normal(v.Unit)
   normCache[k]=idx
   return idx
  end
  local function c(j)
   return col or color(surface.col[surface.colors[j]])
  end
  local indices=surface.faces
  for i=1,#indices,3 do
   local a,b,d=point(indices[i]),point(indices[i+1]),point(indices[i+2])
   local face=mesh:AddTriangle(a,b,d)
   local x,y,z=n(i),n(i+1),n(i+2)
   if x and y and z then mesh:SetFaceNormals(face,{x,y,z}) end
   if not job.tint then mesh:SetFaceColors(face,{c(i),c(i+1),c(i+2)}) end
   count+=1
  end
 end
 local ok,err=pcall(function()
  for _,part in job.list do append(part) end
  assert(count>0 and count<=18000 and count==job.triangles,"invalid mesh budget "..count)
  mesh:RemoveUnused()
 end)
 if not ok then mesh:Destroy() error(err) end
 return mesh,lo,hi
end
