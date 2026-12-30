-- Run once in Studio Edit on the 765 cab revision with the pilot posts removed.
local ss=game:GetService("ServerStorage")
local e=ss.RailroadStock["765"]
local A=game:GetService("AssetService")
local V=Vector3.new
local offset=V(0,0,-23.34495)
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning() and e:GetAttribute("RailDrive"))
local function scan(p,m)
 local sc=p.Size/p.MeshSize
 local cf=p.CFrame-offset
 local vs,known,links,groups={},{},{},{}
 for _,id in m:GetVertices() do
  local u=m:GetPosition(id)
  local k=known[u] or id
  known[u]=k
  vs[id]=cf*(u*sc)
  links[id]=k
 end
 local function root(i) while links[i]~=i do i=links[i] end return i end
 local faces=m:GetFaces()
 for _,f in faces do local v=m:GetFaceVertices(f) local a=root(v[1]) links[root(v[2])]=a links[root(v[3])]=a end
 local list={}
 for _,f in faces do
  local vv=m:GetFaceVertices(f)
  local a=root(vv[1]) local g=groups[a]
  if not g then g={lo=vs[a],hi=vs[a],faces={},verts={}} groups[a]=g table.insert(list,g) end
  table.insert(g.faces,f)
  for _,id in vv do local u=vs[id] g.lo=g.lo:Min(u) g.hi=g.hi:Max(u) g.verts[id]=true end
 end
 return list,vs
end

local function build(name)
 local casting=name=="Casting"
 local p=if casting then e.NKP_Casting else e.NKP_Firebox
 assert(p.MeshId==(if casting then "rbxassetid://83856053234993&version=1" else "rbxassetid://129559666089926&version=1"))
 local m=A:CreateEditableMeshAsync(p.MeshContent,{FixedSize=false})
 local gs,vs=scan(p,m)
 assert(#gs==(if casting then 251 else 199))
 if casting then
  -- Drop the tops of the two end castings just under the painted fascia.
  for i=22,23 do
   local g=gs[i]
   assert(math.abs(g.hi.Y-14.865)<.002)
   for id in g.verts do
    if vs[id].Y>14.86 then m:SetPosition(id,m:GetPosition(id)-V(0,.161,0)*p.MeshSize/p.Size) end
   end
  end
 else
  -- Preserve the texture atlas, bolt heads and door vents with each leaf.
  for i,g in gs do
   local c=(g.lo+g.hi)*.5
   local group="Firebox"
   if i==62 or i==67 or i==126 then group="FireLever"
   elseif c.X< -683.48 and c.Y>12.8 and c.Y<14.46 and math.abs(c.Z)<1.4 then
    group=if c.Z<0 then "FireLeft" else "FireRight"
   end
   if name~=group then for _,f in g.faces do m:RemoveFace(f) end end
  end
  m:RemoveUnused()
 end
 local center=m:GetCenter()
 local cf=p.CFrame*CFrame.new(center*p.Size/p.MeshSize)
 for _,id in m:GetVertices() do m:SetPosition(id,m:GetPosition(id)-center) end
 return m,cf,m:GetSize()*p.Size/p.MeshSize
end
-- Recessed firebed. Vertex colours keep the embers away from the iron rim.
local function bed()
 local mesh=A:CreateEditableMesh()
 local rng=Random.new(765)
 local nodes,colors={},{}
 local function add(p,heat)
  local id=mesh:AddVertex(p)
  local t=math.clamp(heat,0,1)
  local fire=if t<.5 then Color3.fromHex("240906"):Lerp(Color3.fromHex("e5400a"),2*t)
    else Color3.fromHex("e5400a"):Lerp(Color3.fromHex("fff292"),2*t-1)
  colors[id]=mesh:AddColor(fire,1)
  return id
 end
 local function tri(a,b,c)
  local f=mesh:AddTriangle(a,b,c)
  mesh:SetFaceColors(f,{colors[a],colors[b],colors[c]})
 end
 local n=44
 for i=0,24 do
  local v=i/24
  local half=1.153-.18*(1-v)^8-.83*v^5
  local row={}
  for j=0,n do
   local u=j/n*2-1
   local edge=math.min(1-math.abs(u),v*1.8,(1-v)*2.5)
   local y=(v-.5)*1.51
   local z=u*half
   local heat=.67+.24*math.noise(z*3,y*2,.5)+rng:NextNumber(-.09,.16)
   if v<.36+rng:NextNumber(-.09,.06) then heat*=rng:NextNumber(.10,1.27) end
   row[j]=add(V(-.016*u*u,y,z),heat*math.min(1,.06+edge*4))
   if i>0 and j>0 then
    tri(nodes[j-1],nodes[j],row[j])
    tri(nodes[j-1],row[j],row[j-1])
   end
  end
  nodes=row
 end
 local center=mesh:GetCenter()
 for _,v in mesh:GetVertices() do mesh:SetPosition(v,mesh:GetPosition(v)-center) end
 return mesh,CFrame.new(V(-683.58,13.686,0)+offset+center),mesh:GetSize()
end
-- Authored coordinates are in studs relative to the boiler centerline, +X toward the pilot.
local function details(name)
 local m=assert(A:CreateEditableMesh())
 local colors={}
 local iron,pipe,edge,steel,dark,red="24262a","171a1e","393c41","666763","0e1114","922f24"
 local X,Y,Z=Vector3.xAxis,Vector3.yAxis,Vector3.zAxis
 local function P(x,y,z) return V(-x,y,z) end
 local function vertex(p) return m:AddVertex(p*.28) end
 local function face(a,b,c,tint,n1,n2,n3)
  local f=m:AddTriangle(a,b,c)
  local k=colors[tint] or m:AddColor(Color3.fromHex(tint),1)
  colors[tint]=k
  m:SetFaceColors(f,{k,k,k})
  if not n1 then
   local n=(m:GetPosition(b)-m:GetPosition(a)):Cross(m:GetPosition(c)-m:GetPosition(a)).Unit
   n1=m:AddNormal(n) n2=n1 n3=n1
  end
  m:SetFaceNormals(f,{n1,n2,n3})
 end
 local function quad(a,b,c,d,col)
  face(a,b,c,col) face(c,d,a,col)
 end
 local function block(p,s,col,rotation)
  local cf=CFrame.new(p)*(rotation or CFrame.identity)
  local pts={}
  for _,z in {-1,1} do for _,xy in {{-1,-1},{1,-1},{1,1},{-1,1}} do
   table.insert(pts,vertex(cf*(V(xy[1],xy[2],z)*s*.5)))
  end end
  quad(pts[4],pts[3],pts[2],pts[1],col)
  quad(pts[5],pts[6],pts[7],pts[8],col)
  for i=1,4 do local j=i%4+1 quad(pts[i],pts[j],pts[j+4],pts[i+4],col) end
 end
 local function sweep(pts,r,col,n,open)
  local axis,prev,pn
  for i,p in pts do
   local d=(pts[math.min(i+1,#pts)]-pts[math.max(i-1,1)]).Unit
   if i>1 and i<#pts then d=((p-pts[i-1]).Unit+(pts[i+1]-p).Unit).Unit end
   axis=axis or (if math.abs(d.Y)>.9 then X else Y)
   axis=(axis-d*d:Dot(axis)).Unit
   local second=d:Cross(axis)
   local ring,ns={},{}
   for k=1,n do
    local angle=2*math.pi*k/n
    local normal=axis*math.cos(angle)+second*math.sin(angle)
    ring[k]=vertex(p+normal*r)
    ns[k]=m:AddNormal(normal)
   end
   if prev then
    for k=1,n do
     local j=k%n+1
     if n<=6 then quad(prev[k],prev[j],ring[j],ring[k],col) else
      face(prev[k],prev[j],ring[j],col,pn[k],pn[j],ns[j])
      face(ring[j],ring[k],prev[k],col,ns[j],ns[k],pn[k])
     end
    end
   end
   if not open then
    for k=2,n-1 do
     if i==1 then face(ring[1],ring[k+1],ring[k],col)
     elseif i==#pts then face(ring[1],ring[k],ring[k+1],col) end
    end
   end
   prev,pn=ring,ns
  end
 end
 local function rod(p,d,len,r,col,n)
  sweep({p-d.Unit*(len*.5),p+d.Unit*(len*.5)},r,col,n or 12)
 end
 local function run(r,col,bend,points,n)
  local path={points[1]}
  for i=2,#points-1 do
   local a,b,c=points[i-1],points[i],points[i+1]
   local l=math.min(bend,(b-a).Magnitude*.45,(c-b).Magnitude*.45)
   local start=b+(a-b).Unit*l
   local finish=b+(c-b).Unit*l
   for j=0,4 do local t=j/4 table.insert(path,start:Lerp(b,t):Lerp(b:Lerp(finish,t),t)) end
  end
  table.insert(path,points[#points])
  sweep(path,r,col,n or 10)
 end
 local function beam(a,b,w,depth,col)
  local d=(b-a).Unit
  local z=(if math.abs(d.Z)>.99 then X else Z)
  local up=z:Cross(d).Unit
  block((a+b)*.5,V((a-b).Magnitude,w,depth),col,CFrame.fromMatrix(V(),d,up,d:Cross(up)))
 end
 local p=P(85.52,20.41,5.43)
 local black="111317"
 rod(p,Z,.29,.134,black,16)
 rod(p+Z*.156,Z,.06,.085,"191c20",6)
 local knee=P(87.39,19.632,5.43)
 beam(p,knee,.126,.079,black)
 beam(p,P(86,20.21,5.43),.16,.103,"15171b")
 -- Bent flat bar with a black rolled loop. Keep the inside clear for a hand.
 run(.042,black,.169,{knee,P(88.22,19.682,5.43),P(88.24,19.155,5.43),
   P(87.4,19.109,5.43),P(87.39,19.64,5.43)},12)
 rod(knee,Z,.094,.062,black)

 m:RemoveUnused()
 local mid=m:GetCenter()
 for _,id in m:GetVertices() do m:SetPosition(id,m:GetPosition(id)-mid) end
 return m,CFrame.new(mid/.28+offset-V(600,0,0)),m:GetSize()/.28
end
local state={}
state.items=state.items or {}
local function stage(name,build)
 local mesh,cf,size=build(name)
 local prepared=A:CreateMeshPartAsync(Content.fromObject(mesh),{RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=if name=="WhistleLever" then Enum.CollisionFidelity.PreciseConvexDecomposition elseif name=='Firebox' or name=='Casting' then Enum.CollisionFidelity.Default else Enum.CollisionFidelity.Box})
 local prior=state.items[name]
 if prior then if prior.part then prior.part:Destroy() end prior.mesh:Destroy() end
 state.items[name]={part=prepared,mesh=mesh,cf=cf,size=size}
 return name.." "..#mesh:GetFaces().." "..tostring(size).." "..tostring(mesh:GetCenter())
end

for _,name in {"Casting","Firebox","FireLever","FireRight","FireLeft","WhistleLever","Firebed"} do
 stage(name,if name=="Firebed" then bed elseif name=="WhistleLever" then details else build)
end
return state.items
