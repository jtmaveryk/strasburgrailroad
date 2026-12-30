-- Studio Edit generator for the Rail Drive 765 plate revision. Returns staged, unparented meshes.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local e=game.ServerStorage.RailroadStock["765"]
assert(e:GetAttribute("RailDrive") and e:GetAttribute("NKP765Plates") and not e:GetAttribute("NKP765Furnace"))
local A=game:GetService("AssetService")
-- Edit-only. Build using the original cab meshes so their UVs and pivot frames stay intact.
local V=Vector3.new
local offset=V(-600,0,-23.34495)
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

local function clearSweep(p,m,vs,gap,group)
 for id in group.verts do
  local v=vs[id]
  local d=Vector3.zAxis*(math.sign(v.Z)*gap*math.clamp((15.85-v.Y)/.98,0,1))
  m:SetPosition(id,m:GetPosition(id)+p.CFrame:VectorToObjectSpace(d)*p.MeshSize/p.Size)
 end
end
local function service(p)
 local m=A:CreateEditableMeshAsync(p.MeshContent,{FixedSize=false})
 local groups,vs=scan(p,m)
 if p.Name=="NKP_CabDetail" then
  for _,index in {123,128} do
   local g=groups[index]
   assert(math.abs(g.lo.Y-13.229)<.01)
   clearSweep(p,m,vs,.68,g)
  end
  return m,p.CFrame,p.Size
 end
 local count,lines=0,0
 for _,g in groups do
  local u=(g.lo+g.hi)/2
  if math.abs(u.X+83.964)<.005 and math.abs(u.Y-14.51)<.11 and math.abs(math.abs(u.Z)-.97)<.18 and (g.hi-g.lo).X<.21 then
   for _,id in g.faces do m:RemoveFace(id) end
   count+=1
  elseif (math.abs(u.X+83.784)<.005 and math.abs(u.Y-13.82)<.015 and math.abs(math.abs(u.Z)-1.705)<.015)
   or (math.abs(u.X+84.228)<.005 and math.abs(u.Y-15.735)<.01 and math.abs(math.abs(u.Z)-1.705)<.01) then
   clearSweep(p,m,vs,.755,g)
   lines+=1
  end
 end
 assert(count==10 and lines==4)
 m:RemoveUnused()
 assert((m:GetSize()-p.MeshSize).Magnitude<.001)
 return m,p.CFrame,p.Size
end
local function cut(p,door)
 local m=A:CreateEditableMeshAsync(p.MeshContent,{FixedSize=false})
 local sc=p.Size/p.MeshSize
 local cf=p.CFrame-offset
 local function point(v) return m:AddVertex(cf:PointToObjectSpace(v)/sc) end
 local function trim(center,w,h,n)
  local planes={}
  for i=1,n do
   local a=math.pi*2*i/n
   planes[i]=V(0,math.cos(a)/h,math.sin(a)/w)
  end
  if not door then
   for _,sy in {-1,1} do for _,sz in {-1,1} do
    table.insert(planes,V(0,sy/1.38,sz/1.38))
   end end
  end
  for _,f in m:GetFaces() do
   local ids=m:GetFaceVertices(f)
   local a,b,c=cf*(m:GetPosition(ids[1])*sc),cf*(m:GetPosition(ids[2])*sc),cf*(m:GetPosition(ids[3])*sc)
   local l,hi=a:Min(b,c),a:Max(b,c)
   if hi.Y<=center.Y-h or l.Y>=center.Y+h or hi.Z<=center.Z-w or l.Z>=center.Z+w or hi.X< -83.675 or l.X> -83.24 then continue end
   local uv,co,no=m:GetFaceUVs(f),m:GetFaceColors(f),m:GetFaceNormals(f)
   local poly={}
   for i,x in {a,b,c} do
    poly[i]={x=x,id=ids[i],uv=m:GetUV(uv[i]),color=m:GetColor(co[i]),normal=m:GetNormal(no[i])}
   end
   local scraps={}
   for _,axis in planes do
    local inside,outside={},{}
    local u=poly[#poly]
    for _,v in poly do
     local d=(u.x-center):Dot(axis)-1
     local j=(v.x-center):Dot(axis)-1
     if (d<0)~=(j<0) then
      local k=d/(d-j)
      local split={x=u.x:Lerp(v.x,k),uv=u.uv:Lerp(v.uv,k),color=u.color:Lerp(v.color,k),normal=u.normal:Lerp(v.normal,k).Unit}
      table.insert(inside,split) table.insert(outside,split)
     end
     table.insert(if j<0 then inside else outside,v)
     u=v
    end
    if #outside>=3 then table.insert(scraps,outside) end
    poly=inside
    if #poly<3 then break end
   end
   if #poly<3 then continue end
   m:RemoveFace(f)
   for _,piece in scraps do
    for _,v in piece do
     if not v.ui then
      v.id=v.id or point(v.x)
      v.ui=m:AddUV(v.uv) v.ci=m:AddColor(v.color,1) v.ni=m:AddNormal(v.normal)
     end
    end
    for i=3,#piece do
     local r,s,t=piece[1],piece[i-1],piece[i]
     if (s.x-r.x):Cross(t.x-r.x).Magnitude<1e-8 then continue end
     local id=m:AddTriangle(r.id,s.id,t.id)
     m:SetFaceUVs(id,{r.ui,s.ui,t.ui})
     m:SetFaceColors(id,{r.ci,s.ci,t.ci})
     m:SetFaceNormals(id,{r.ni,s.ni,t.ni})
    end
   end
  end
 end
 if door then
  -- Bore through the solid caps and both skins of each door, leaving the raised cast rims.
  local sign=if p.Name=="NKP_FireLeft" then -1 else 1
  for _,y in {13.185,13.546,13.953,14.343} do
   for i,z in {.129,.336,.543,.750,.957} do
    if i>3 and y~=13.953 and not (i==4 and y==13.185) then continue end
    local center=V(-83.674,y,z*sign)
    trim(center,.039,.039,8)
    local prev,tail
    local tint=m:AddColor(Color3.fromHex("26170f"),1)
    local uv=m:AddUV(Vector2.new(.45,.45))
    for k=0,8 do
     local t=(k+.5)*math.pi/4
     local d=V(0,math.cos(t),math.sin(t))
     local a=point(center+d*.0422)
     local b=point(center+d*.0422+V(.153,0,0))
     if prev then
      local normal=m:AddNormal(cf:VectorToObjectSpace(-d))
      for _,tri in {{prev,tail,b},{b,a,prev}} do
       local f=m:AddTriangle(unpack(tri))
       m:SetFaceColors(f,{tint,tint,tint})
       m:SetFaceNormals(f,{normal,normal,normal})
       m:SetFaceUVs(f,{uv,uv,uv})
      end
     end
     prev,tail=a,b
    end
   end
  end
 else
  local groups,vs=scan(p,m)
  local tube=groups[84]
  assert(math.abs(tube.hi.Z-1.517)<.01)
  clearSweep(p,m,vs,.62,tube)
  trim(V(-83.4,13.695,0),1.04,.759,4)
 end
 m:RemoveUnused()
 assert((m:GetSize()-p.MeshSize).Magnitude<.001)
 return m,p.CFrame,p.Size
end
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
 local rng=Random.new(765)
 local function r(a,b) return rng:NextNumber(a,b) end
 local function pick(t) return t[rng:NextInteger(1,#t)] end
 local function shade(hex)
  if not colors[hex] then colors[hex]=m:AddColor(Color3.fromHex(hex),1) end
  return colors[hex]
 end
 local function graded(a,b,c,base,top)
  local f=m:AddTriangle(a,b,c)
  m:SetFaceColors(f,{shade(base),shade(base),shade(top)})
 end
 local function floor(x,z)
  return 12.915+(83.33-x)*.207+.043*math.sin(z*6+x*8)+.042*math.sin(z*11-x*4)
 end
 if name=="Hearth" then
  -- Deep cast mouth, splayed into the brickwork.
  local prev
  for _,ring in {{83.518,1.075,.785,"181414"},{83.498,1.006,.735,"443831"},{83.446,.989,.715,"302a25"},{83.205,1.10,.798,"32201b"},{83.08,1.25,.934,"4c2c20"}} do
   local q={}
   for i=1,32 do
    local a=math.pi*i/16
    local function edge(t) return math.sign(t)*math.abs(t)^.47 end
    q[i]=vertex(P(ring[1],13.695+ring[3]*edge(math.cos(a)),ring[2]*edge(math.sin(a))))
   end
   if prev then
    for i=1,#q do local j=i%#q+1 quad(prev[i],q[i],q[j],prev[j],ring[4]) end
   end
   prev=q
  end
  block(P(81.665,13.745,0),V(.09,2.2,2.9),"1a100b")
  block(P(82.42,14.74,0),V(1.65,.15,2.78),"1a100b")
  for _,s in {-1,1} do
   block(P(82.417,13.73,s*1.36),V(1.50,2,.13),"1a100b")
  end
  for i=0,7 do
   local y=12.93+i*.24
   local function brick() return pick({"412318","522819","311a14","45231a","592c1b","42251c"}) end
   for j=-3,3 do block(P(81.741,y,j*.453+(i%2)*.217),V(r(.11,.16),.226,.44),brick()) end
   for _,s in {-1,1} do
    for j=0,3 do block(P(81.86+j*.354+(i%2)*.065,y,s*1.262),V(.343,.225,r(.104,.16)),brick()) end
   end
  end
  -- Stepped arch and ash deposits above the fuel.
  for j=-3,3 do
   local z=j*.354
   for k=0,3 do
    local p=P(81.92+.323*k,14.23+.119*k-.083*z*z,z)
    block(p,V(.34,.12,.348),pick({"291a14","3c2418","35211a","47271d"}),CFrame.Angles(-z*.155,0,-.35))
   end
  end
  for j=-8,8 do block(P(82.591,12.805,j*.132),V(1.84,.185,.092),"3e3532",CFrame.Angles(0,0,.174)) end
  for j=-1,1 do block(P(83.432+j*.053,12.957,0),V(.034,.036,1.59),"4d4032") end
 elseif name=="Firebed" or name=="GrateCoal" then
  local hot=name=="Firebed"
  if hot then
   local prev
   for i=0,19 do
    local row={}
    for j=0,31 do
     local x,z=83.378-.086*i,(j-15.5)*.08
     row[j]=vertex(P(x,floor(x,z)+r(-.025,.022),z))
     if prev and j>0 then quad(prev[j-1],prev[j],row[j],row[j-1],pick({"ff7414","ffa428","ff510a","ffbd36","dd2803"})) end
    end
    prev=row
   end
  end
  -- Fractured clinker with a hot, uneven lower crust.
  for i=0,12 do for j=-9,9 do
   local x,z=83.309-i*.122+r(-.042,.036),j*.128+r(-.052,.052)
   local size=r(.056,.136)
   local p=P(x,floor(x,z)+r(-.031,.035),z)
   local skew=r(.54,1.21)
   local h=r(.42,1.5)
   local top=vertex(p+V(.01,size*h,.013))
   local bottom=vertex(p-Y*size)
   local row={}
   local phase=r(0,6)
   for k=1,6 do
    local a=k*math.pi/3+phase
    row[k]=vertex(p+V(math.cos(a)*skew,r(.02,.49),math.sin(a))*size*r(.78,1.22))
   end
   if hot then
    for k=1,6 do graded(row[k],row[k%6+1],bottom,pick({"ab1902","791003","d83806","ec4207"}),"ffb335") end
   else
    local crust=pick({"24191a","2f2421","44231b","231f1f","130f0f","191615","584139"})
    local inset={}
    for k=1,6 do
     local mid=m:GetPosition(row[k]):Lerp(m:GetPosition(top),r(.32,.67))
     inset[k]=m:AddVertex(mid+Y*size*.066)
    end
    for k=1,6 do
     local next=k%6+1
     quad(row[next],row[k],inset[k],inset[next],if k%3==0 then "211914" else crust)
     face(inset[next],inset[k],top,pick({"342622","4b3932","271c19","3d302d","161314","31211b"}))
    end
   end
  end end
  if not hot then
   for i=1,375 do
    local x,z=r(81.92,83.38),r(-1.13,1.13)
    local p=P(x,floor(x,z)+.023,z)
    local w=r(.012,.045)
    local a=vertex(p+Z*w)
    local b=vertex(p+X*w-Z*w)
    local c=vertex(p-X*w-Z*w)
    local d=vertex(p+Y*w*1.44)
    face(b,a,d,"332522") face(c,b,d,"665045") face(a,c,d,"1a1310")
   end
  end
 else
  -- Three staggered sets of tapered, curling gas jets. Mesh center sits at the grate.
  local batch=tonumber(name:sub(-1))
  rng=Random.new(4301+batch)
  for i=1,32 do
   local x,z=r(82.12,83.21),r(-1.03,1.03)
   local base=P(x,floor(x,z)-.16,z)
   local height=r(.34,1.36)*math.min(1,(83.53-x)*1.4)
   local width=r(.043,.138)
   local phase=r(0,6.28)
   local drift=r(-.15,.15)
   local prev,prior
   local palette=if i%3~=1 then {"ff960e","ffd455","ff7f08","fa4306","ba2002","651607"} else {"ffb521","fff39c","ffcd33","ff7a07","f54102","992302"}
   for k,w in {1,1.12,.88,.62,.35,.018} do
    local t=(k-1)/5
    local p=base+V(.185*t*t+.036*math.cos(phase+t*9),height*t,drift*t+.077*math.sin(phase+t*8))*height^.21
    local row={}
    for j=1,6 do
     local a=j*math.pi/3
     row[j]=vertex(p+V(math.cos(a)*.82,0,math.sin(a))*width*w)
    end
    if prev then
     for j=1,6 do
      local next=j%6+1
      graded(prev[next],prev[j],row[j],prior,palette[k])
      graded(row[j],row[next],prev[next],palette[k],prior)
     end
    end
    prev,prior=row,palette[k]
   end
  end
  -- A buried foot fixes the scaling origin below the fuel surface.
  local h=(m:GetCenter().Y+m:GetSize().Y*.5)/.28
  block(P(82.55,2*12.99-h+.01,0),V(.02,.02,.02),"14100e")
 end
 m:RemoveUnused()
 local mid=m:GetCenter()
 for _,id in m:GetVertices() do m:SetPosition(id,m:GetPosition(id)-mid) end
 return m,CFrame.new(mid/.28+offset),m:GetSize()/.28
end
local items={}
for _,name in {"Firebox","FireLeft","FireRight","Hearth","GrateCoal","Firebed","Flame1","Flame2","Flame3","Service","CabDetail"} do
 local p=e:FindFirstChild("NKP_"..name,true)
 local m,cf,size
 if name=="Service" or name=="CabDetail" then m,cf,size=service(p)
 elseif name=="FireLeft" or name=="FireRight" or name=="Firebox" then
  m,cf,size=cut(p,name~="Firebox")
 else
  m,cf,size=details(name)
 end
 local part=A:CreateMeshPartAsync(Content.fromObject(m),{RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=if p then p.CollisionFidelity else Enum.CollisionFidelity.Box})
 items[name]={part=part,mesh=m,cf=cf,size=size,old=p and p.MeshId}
end
return items
