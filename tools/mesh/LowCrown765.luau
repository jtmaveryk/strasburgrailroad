-- Low black boiler fitting and a pair of curved, close-fitting cab covers.
local e=game.ServerStorage.RailroadStock["765"]
local A=game:GetService("AssetService")
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning() and e:GetAttribute("NKP765Returns")==1)
local V=Vector3.new local offset=V(-600,0,-23.34495)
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


local function lower()
 local p=e.NKP_Crown
 assert(p.MeshId=="rbxassetid://101989755451674")
 local m=A:CreateEditableMeshAsync(p.MeshContent,{FixedSize=false})
 local groups,vs=scan(p,m)
 assert(#groups==275)
 local sc=p.Size/p.MeshSize
 local changed={}
 local black=m:AddUV(Vector2.new(.069,.334))
 local enamel=m:AddUV(Vector2.new(.108,.320))
 for _,i in {211,212,213,214,259,262,263,264,265,268,269,270} do
  local g=groups[i]
  assert(g.hi.Z< -2 and g.lo.X> -68 and g.hi.X< -60)
  for id in g.verts do
   local q=vs[id]
   q-=Vector3.yAxis*((q.Y-20.25)*.39)
   m:SetPosition(id,p.CFrame:PointToObjectSpace(q+offset)/sc)
  end
  for _,face in g.faces do
   local uv=if i==212 or i==270 then enamel else black
   m:SetFaceUVs(face,{uv,uv,uv})
   for _,id in m:GetFaceNormals(face) do
    if not changed[id] then
     local v=p.CFrame:VectorToWorldSpace(m:GetNormal(id))
     m:SetNormal(id,p.CFrame:VectorToObjectSpace(V(v.X,v.Y/.61,v.Z).Unit))
     changed[id]=true
    end
   end
  end
 end
 m:RemoveUnused()
 local mid=m:GetCenter()
 for _,id in m:GetVertices() do m:SetPosition(id,m:GetPosition(id)-mid) end
 return m,CFrame.new(p.CFrame*(mid*sc))*p.CFrame.Rotation,m:GetSize()*sc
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

 -- Measured roof edge runs from y=22.30 on center to y=21.95 at z=3.33.
 local function top(z) return 22.284-.0306*z*z end
 local function base(z) return 15.79+math.sqrt(5.84*5.84-z*z)-.17 end
 local function shell(lo,hi,front,back,up,depth,r,col)
  local prior
  for i=0,20 do
   local z=lo+(hi-lo)*i/20
   local height=top(z)+up
   local bottom=if depth then height-depth else base(z)
   local q={}
   local function pt(x,y) table.insert(q,vertex(P(x,y,z))) end
   pt(front,bottom)
   for j=0,8 do
    local a=j*math.pi/16
    pt(front+r-r*math.cos(a),height-r+r*math.sin(a))
   end
   pt(back,height)
   pt(back,bottom)
   if prior then
    for k=1,#q do local l=k%#q+1 quad(prior[k],prior[l],q[l],q[k],col) end
   end
   if i==0 or i==20 then
    for k=2,#q-1 do
     if i==0 then face(q[1],q[k+1],q[k],col) else face(q[1],q[k],q[k+1],col) end
    end
   end
   prior=q
  end
 end
 for _,s in {-1,1} do
  local l,h=if s<0 then -3.10 else .29,if s<0 then -.29 else 3.10
  shell(l,h,76.92,79.757,-.078,nil,.246,"15181d")
  shell(l-.035,h+.035,76.878,79.748,0,.118,.107,"1c1f24")
  shell(l-.053,h+.053,76.867,79.715,-.092,.05,.035,"282b30")
  for _,z in {.51,2.879} do
   for _,x in {77.2,79.39} do
    rod(P(x,top(z)+.018,s*z),V(0,1,.061*s*z),.056,.054,"272b30",6)
   end
  end
  for _,x in {77.31,79.34} do
   rod(P(x,21.64,3.116*s),Z,.082,.066,"2a2c30",6)
  end
  block(P(78.334,21.60,s*3.11),V(1.45,.304,.035),"101317")
 end
 rod(P(78.15,21.871,0),Z,.8,.12,pipe)
 rod(P(78.15,21.871,0),Z,.147,.165,iron,8)
 run(.152,pipe,.39,{P(77.46,14.83,5.33),P(77.46,17.56,5.79),P(77.46,19.32,5.03),P(77.46,20.85,3.91),P(77.46,21.553,3.65),P(77.46,21.553,3.01)},14)
 for _,a in {{16.23,5.56},{18.52,5.378},{20.14,4.43}} do
  local y,z=unpack(a)
  rod(P(77.46,y,z),V(0,1,if y<17 then .17 else -.59),.135,.213,"23272b")
  rod(P(77.46,y,z-.33),Z,.66,.097,iron,8)
 end
 rod(P(77.46,21.553,3.196),Z,.153,.211,"22262a")
 run(.073,iron,.2,{P(78.79,21.533,3.04),P(78.79,21.533,3.47),P(79.24,21.14,3.47),P(80.38,21.14,3.47)},10)
 m:RemoveUnused()
 local mid=m:GetCenter()
 for _,id in m:GetVertices() do m:SetPosition(id,m:GetPosition(id)-mid) end
 return m,CFrame.new(mid/.28+offset),m:GetSize()/.28
end
local items={}
for n,build in {Crown=lower,CrownBoxes=details} do
 local m,cf,size=build(n)
 local p=e["NKP_"..n]
 local part=A:CreateMeshPartAsync(Content.fromObject(m),{RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=p.CollisionFidelity})
 assert(#m:GetFaces()<16000 and m:GetCenter().Magnitude<.001)
 items[n]={part=part,mesh=m,cf=cf,size=size,old=p.MeshId}
end
return items
