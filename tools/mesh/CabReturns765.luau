-- Run once in Studio Edit after Firedoor765.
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
local original={
 Casting={"rbxassetid://107218978893347&version=1",251},
 Lamps={"rbxassetid://123255143515599&version=1",38},
 LampBrackets={"rbxassetid://104398589697664&version=1",43},
 Roof={"rbxassetid://116273502797577",136},
 Platform={"rbxassetid://85834598051937&version=1",18},
}
-- Rear mounting pads at 19.359, forward face of the smokebox door at 20.545.
local setback=(20.545-19.359)*.35
local function revise(n)
 local p=e["NKP_"..n]
 assert(p.MeshId==original[n][1])
 local m=A:CreateEditableMeshAsync(p.MeshContent,{FixedSize=false})
 local gs,vs=scan(p,m)
 assert(#gs==original[n][2])
 local scale=p.Size/p.MeshSize
 local function shift(g,fn)
  for id in g.verts do
   local dx=fn(vs[id])
   m:SetPosition(id,m:GetPosition(id)+p.CFrame:VectorToObjectSpace(V(dx,0,0))/scale)
  end
 end
 if n=="Roof" then
  -- The original skin's underside was entirely wood. The independent interior
  -- lining ends at the rear rib. Use the steel swatch on the underlying skin.
  local changed=0
  for _,f in gs[33].faces do
   local ids=m:GetFaceUVs(f)
   if m:GetUV(ids[1]).X>.73 and m:GetUV(ids[1]).Y<.4 then
    local uv={}
    for i,id in ids do uv[i]=m:AddUV((m:GetUV(id)-Vector2.new(.813,.309))*.033+Vector2.new(.108,.332)) end
    m:SetFaceUVs(f,uv)
    changed+=1
   end
  end
  assert(changed==208,"underside "..changed)
 elseif n=="Casting" then
  -- Tuck the square corner stiffeners inside the rounded sill.
  for i=11,12 do
   for id in gs[i].verts do
    local v=vs[id]
    if math.abs(v.Z)>7.39 then
     m:SetPosition(id,m:GetPosition(id)+p.CFrame:VectorToObjectSpace(V(0,0,-math.sign(v.Z)*.128))/scale)
    end
   end
  end
 elseif n=="Platform" then
  assert(#gs[12].faces==12)
  for _,f in gs[12].faces do m:RemoveFace(f) end
 elseif n=="Lamps" then
  for i,g in gs do
   shift(g,function(v)
    if (i==13 or i==14) and v.X< -621 then return 0 end
    -- Raise the chamfered white border clear of both the casting and decal.
    return -setback+(if i==19 then .017 else 0)
   end)
  end
 else
  for i,g in gs do
   local c=(g.lo+g.hi)*.5
   shift(g,function(v)
    if i<=20 then return -setback end
    -- Shorten the stays and leads while keeping both anchor points seated.
    local x=if (g.hi-g.lo).X<.4 then c.X else v.X
    if i==31 or i>=42 then return -setback*math.clamp((x+620.77)/1.31,0,1) end
    return -setback*math.clamp((x+620.5)/2.41,0,1)
   end)
  end
 end
 m:RemoveUnused()
 local mid=m:GetCenter()
 for _,id in m:GetVertices() do m:SetPosition(id,m:GetPosition(id)-mid) end
 return m,p.CFrame*CFrame.new(mid*scale),m:GetSize()*scale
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
 local enamel="161a20"
 if name=="CabReturns" then
  -- Riveted spandrel, with its upper edge fitted to the existing roof rib.
  local profile={{0,22.15},{.66,22.14},{1.29,22.11},{1.9,22.05},{2.48,21.97},{3.03,21.86},{3.56,21.74},{4.04,21.60},{4.50,21.43},{4.92,21.25},{5.30,21.05},{5.64,20.83},{5.94,20.60},{6.27,20.30},{6.56,19.99},{6.81,19.67},{7.02,19.34},{7.18,19},{7.28,18.6},{7.31,18.29}}
  local function panel(a,b,c,d,s,col)
   if s==1 then quad(vertex(a),vertex(b),vertex(c),vertex(d),col)
   else quad(vertex(d),vertex(c),vertex(b),vertex(a),col) end
  end
  local y0=18.326
  for _,s in {-1,1} do
   local rail={}
   for i,a in profile do
    local z=s*a[1]
    local y=a[2]-.061
    table.insert(rail,P(90.15,y,z))
    if i>1 then
     local b=profile[i-1]
     local w=b[1]*s
     local h=math.max(a[2]+.046,y0+.005)
     local k=b[2]+.046
     for _,x in {89.925,90.136} do
      panel(P(x,y0,w),P(x,y0,z),P(x,h,z),P(x,k,w),if x>90 then s else -s,enamel)
     end
     rod(P(90.151,y-.098,z),X,.055,.045,"36393c",10)
    end
   end
   sweep(rail,.065,pipe,10)
   -- Sheet steel returns, rolled corners and a narrow white band along the sill.
   local function wrap(lo,hi,inset,col)
    local path={{89.959,7.290},{90.228,7.300}}
    for i=1,9 do
     local t=math.pi*.5*i/9
     table.insert(path,{90.228+.37*math.sin(t),6.930+.37*math.cos(t)})
    end
    table.insert(path,{90.598,5.347})
    for i=2,#path do
     local a,b=path[i-1],path[i]
     local function q(k,y)
      return P(k[1]+(if k[1]>90.23 then inset else 0),y,s*(k[2]+(if k[2]>6.931 then inset*.52 else 0)))
     end
     panel(q(a,lo),q(a,hi),q(b,hi),q(b,lo),s,col)
     if inset>0 then
      for _,height in {lo,hi} do
       panel(q(a,height),q(b,height),P(b[1]-.027,height,b[2]*s),P(a[1]-.027,height,a[2]*s),if height==hi then s else -s,col)
      end
     end
    end
   end
   wrap(10.697,18.411,0,enamel)
   wrap(10.797,10.951,.019,"f1f4ef")
   block(P(90.143,14.631,s*5.48),V(.893,7.638,.242),enamel)
   block(P(90.47,14.679,s*5.363),V(.42,7.453,.109),"282d33")
   block(P(90.15,18.316,s*6.326),V(.877,.182,1.983),enamel)
   block(P(90.32,10.742,s*6.24),V(.542,.103,1.758),iron)
   rod(P(90.623,14.666,s*5.428),Y,7.388,.054,iron,10)
   for i=0,15 do
    rod(P(90.605,11.184+i*.458,s*5.585),X,.043,.046,"32373b",10)
   end
   for _,y in {11.37,13.934,17.92} do
    block(P(90.642,y,s*6.56),V(.095,.305,.242),iron)
    rod(P(90.729,y,s*6.56),X,.098,.082,edge,6)
   end
   run(.044,"242a31",.106,{P(90.586,16.26,s*6.49),P(90.803,16.26,s*6.49),P(90.803,15.41,s*6.49),P(90.586,15.41,s*6.49)},10)
   -- Tapered top gusset at the inside of the jamb.
   local a=vertex(P(90.565,17.87,5.351*s))
   local b=vertex(P(90.565,18.392,5.351*s))
   local c=vertex(P(90.565,18.392,4.74*s))
   if s>0 then face(a,b,c,iron) else face(c,b,a,iron) end
  end
  block(P(90.188,18.471,0),V(.743,.292,11.27),enamel)
  block(P(90.576,18.362,0),V(.131,.113,10.89),"252b32")
  for i=-10,10 do rod(P(90.583,18.518,i*.492),X,.063,.041,"35383a",10) end
 elseif name=="Apron" then
  -- Hinged chequer plate with a shallow fall to the tender and clipped corners.
  local outline={{90.316,-5.22},{90.438,-5.322},{92.932,-5.322},{93.59,-4.957},{93.791,-4.583},{93.791,4.583},{93.59,4.957},{92.932,5.322},{90.438,5.322},{90.316,5.22}}
  local function surface(x,z,h) return P(x,10.922-.021*(x-90.316)+h,z) end
  local top,bottom={},{}
  for _,a in outline do
   table.insert(top,vertex(surface(a[1],a[2],0)))
   table.insert(bottom,vertex(surface(a[1],a[2],-.09)))
  end
  for i=2,#outline-1 do
   face(top[1],top[i],top[i+1],"72767a")
   face(bottom[1],bottom[i+1],bottom[i],"36383a")
  end
  for i=1,#outline do
   local k=i%#outline+1
   quad(top[i],bottom[i],bottom[k],top[k],"51565b")
  end
  for i=0,14 do
   for j=-24,24 do
    local x,z=90.496+i*.219,j*.213
    if math.abs(z)>5.18-math.max(0,x-92.83)*.7 then continue end
    if i<2 and (math.abs(z)<.39 or math.abs(math.abs(z)-4.68)<.365) then continue end
    local dir=if (i+j)%2==0 then 1 else -1
    local center=vertex(surface(x,z,.023))
    local pts={}
    for _,v in {{.087,.087*dir},{-.024*dir,.024},{-.087,-.087*dir},{.024*dir,-.024}} do
     table.insert(pts,vertex(surface(x+v[1],z+v[2],.001)))
    end
    for k=1,4 do face(center,pts[k],pts[k%4+1],if k==1 or k==4 then "9a9da0" else "676969") end
   end
  end
  for _,z in {-4.68,0,4.68} do
   rod(P(90.301,10.951,z),Z,.813,.055,edge,12)
   for i=-1,1 do rod(P(90.301,10.951,z+.251*i),Z,.234,.097,if i==0 then steel else iron,14) end
   block(P(90.548,10.939,z),V(.401,.056,.387),edge)
   for _,d in {-.12,.12} do rod(P(90.638,10.994,z+d),Y,.061,.048,"a5a6a3",6) end
  end
 end
 m:RemoveUnused()
 local mid=m:GetCenter()
 for _,id in m:GetVertices() do m:SetPosition(id,m:GetPosition(id)-mid) end
 return m,CFrame.new(mid/.28+offset-V(600,0,0)),m:GetSize()/.28
end
local state={}
state.items=state.items or {}
local function stage(name,build)
 local mesh,cf,size=build(name)
 local prepared=A:CreateMeshPartAsync(Content.fromObject(mesh),{RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=if original[name] then e['NKP_'..name].CollisionFidelity else Enum.CollisionFidelity.Box})
 local prior=state.items[name]
 if prior then prior.part:Destroy() prior.mesh:Destroy() end
 state.items[name]={part=prepared,mesh=mesh,cf=cf,size=size}
 return name.." "..#mesh:GetFaces().." "..tostring(size).." "..tostring(mesh:GetCenter())
end
for n in original do stage(n,revise) end
for _,n in {"CabReturns","Apron"} do stage(n,details) end
return state.items
