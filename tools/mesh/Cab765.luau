-- NKP 765, after the Rail Drive exterior pass. Geometry is in the authored model's axes.
local ss=game.ServerStorage
local e=ss.RailroadStock["765"]
local A=game:GetService("AssetService")
assert(game.PlaceId==5690559708 and game.CreatorId==445190 and not game:GetService("RunService"):IsRunning())
assert(e:GetAttribute("RailDrive") and e:GetAttribute("NKP765Exterior")==1)
local V=Vector3.new
local offset=V(0,0,-23.34495)
local function P(x,y,z) return V(-x,y,z) end
local throttlePivot=P(85.58,20.14,3.96)
local whistlePivot=P(85.52,20.41,5.43)
local grip=P(87.7,19.25,5.43)
local startAngle=.137
local leverLength=3.31
local function radiusPoint(angle,r,z)
 return throttlePivot+V(math.sin(angle)*r,-math.cos(angle)*r,z or 0)
end

local source={Firebox={"rbxassetid://125462314987238",235},CabPipes={"rbxassetid://74904406344931",210},CabDetail={"rbxassetid://116810812406243",181},Throttle={"rbxassetid://87257817246361"}}
local function original(name)
 local p=e:FindFirstChild("NKP_"..name,true)
 assert(p.MeshId==source[name][1],name)
 return p
end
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

-- Strip the obsolete fixed throttle, static whistle loop and old unsupported cable runs.
local remove={
 CabPipes={2,3,10,11,16,17,18,19,20,21,30,31,32,34,54,62,64,65,66,68,71,72,81,82,87,107,170,171,174,176,183,185,
  79,80,84,92,93,95,96,98,100,101,102,106,113,116,117,119,120,123,124,125,127,128,129,132,134,135,136,138,139,140,141,142,143,175,189,196,
  76,85,104,150,153,157,159,164,166,177,181,182,188,192,194},
 Firebox={37,40,53,63,69,71,72,73,74,75,79,84,90,92,94,95,96,97,109,111,114,115,116,117,118,120,127,130,131,132,146,152,158,167,171,176},
 CabDetail={1,41}
}
local function trim(name)
 local p=original(name)
 local m=A:CreateEditableMeshAsync(p.MeshContent,{FixedSize=false})
 local groups=scan(p,m)
 assert(#groups==source[name][2],name)
 for _,i in remove[name] do
  for _,f in groups[i].faces do m:RemoveFace(f) end
 end
 m:RemoveUnused()
 local center=m:GetCenter()
 local sc=p.Size/p.MeshSize
 local pos=p.CFrame*(center*sc)
 for _,id in m:GetVertices() do m:SetPosition(id,m:GetPosition(id)-center) end
 return m,CFrame.new(pos)*p.CFrame.Rotation,m:GetSize()*sc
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
 local function boss(p,d,r)
  rod(p,d,r*2.3,r*1.28,edge)
  rod(p,d,r*.84,r*1.55,iron,8)
 end
 local function bolts(p,dir,r,n)
  for i=1,n do
   local a=i*2*math.pi/n
   rod(p+V(math.cos(a)*r,math.sin(a)*r,0),dir,.085,.062,steel,6)
  end
 end
 local brass,bronze,silver,green="aa8754","79512e","b3b0a4","1e392e"
 local function beam(a,b,w,depth,col)
  local d=(b-a).Unit
  local z=(if math.abs(d.Z)>.99 then X else Z)
  local up=z:Cross(d).Unit
  block((a+b)*.5,V((a-b).Magnitude,w,depth),col,CFrame.fromMatrix(V(),d,up,d:Cross(up)))
 end
 local function ring(p,axis,r,t,col,n)
  local u=if math.abs(axis.Y)>.9 then X else Y
  local v=axis:Cross(u)
  local points={}
  for i=0,n do local a=2*math.pi*i/n table.insert(points,p+r*(math.cos(a)*u+math.sin(a)*v)) end
  sweep(points,t,col,8,true)
 end
 local function wheel(p,r,col)
  rod(p+X*.14,X,.38,r*.215,bronze,8)
  rod(p-X*.055,X,.085,r*.245,col,10)
  rod(p-X*.114,X,.05,r*.108,brass,6)
  local pts={}
  for i=0,36 do
   local a=i*math.pi/18
   local d=Y*math.cos(a)+Z*math.sin(a)
   table.insert(pts,p+d*r*(if i%2==0 then 1 else .921))
   if i%9==0 and i<36 then rod(p+d*r*.51,d,r*.85,r*.079,col,6) end
  end
  sweep(pts,.115*r,col,6,true)
 end

 if name=="Throttle" then
  -- The rack stays fixed. The latch and two grip bars travel with the regulator.
  local function at(r,z) return radiusPoint(startAngle,r,z) end
  beam(at(-.08,0),at(leverLength,0),.19,.114,"a1977c")
  beam(at(1.48,0),at(1.98,0),.255,.176,"c5b999")
  beam(at(1.41,.025),at(1.68,.025),.292,.154,bronze)
  rod(at(.02,0),Z,.27,.181,bronze,18)
  rod(at(.02,.159),Z,.09,.099,silver,6)
  rod(at(leverLength,.015),Z,.228,.124,brass,16)
  rod(at(leverLength,.429),Z,.852,.081,silver,18)
  rod(at(leverLength,.766),Z,.148,.102,steel,14)
  rod(at(leverLength,.853),Z,.05,.075,silver,12)
  local hinge=at(leverLength-.223,.039)
  rod(hinge,Z,.262,.088,steel,12)
  beam(hinge,hinge+V(.037,.078,.61),.072,.062,silver)
  rod(hinge+V(.037,.078,.61),Z,.11,.063,steel,10)
  beam(at(1.43,-.032)-X*.143,at(leverLength-.224,-.032)-X*.106,.057,.056,steel)
  rod(at(1.45,.141),Z,.101,.075,edge,8)
  rod(at(1.45,.193),Z,.04,.046,silver,6)
 elseif name=="Quadrant" then
  -- Arched ratchet and end cheek. Build the curved web from continuous faces.
  local function arc(lo,hi,r,w,z,depth,col)
   local prev
   for i=0,44 do
    local a=lo+(hi-lo)*i/44
    local q={}
    for _,k in {{-1,-1},{1,-1},{1,1},{-1,1}} do
     q[#q+1]=vertex(radiusPoint(a,r+k[1]*w/2,z+k[2]*depth/2))
    end
    if prev then
     for j=1,4 do local b=j%4+1 quad(prev[j],q[j],q[b],prev[b],col) end
    else quad(q[1],q[2],q[3],q[4],col) end
    prev=q
   end
   quad(prev[4],prev[3],prev[2],prev[1],col)
  end
  arc(-1.73,.53,1.37,.218,.172,.117,"938366")
  arc(-1.72,.53,1.471,.033,.174,.142,brass)
  for i=0,65 do
   local a=-1.35+i*.0277
   block(radiusPoint(a,1.514,.17),V(.022,.075,.115),if i%4==0 then silver else "998968",CFrame.Angles(0,0,a))
  end
  for _,a in {-.82,-.39,.025,.421} do
   rod(radiusPoint(a,1.366,.243),Z,.064,.055,bronze,8)
   rod(radiusPoint(a,1.366,.278),Z,.026,.032,silver,6)
  end
  local t=throttlePivot
  beam(t+V(.17,.12,.176),radiusPoint(-1.7,1.365,.176),.178,.112,iron)
  beam(radiusPoint(.512,1.37,.176),t+V(.72,.18,.176),.113,.109,iron)
  rod(t+Z*.223,Z,.204,.151,brass,16)
  rod(t+Z*.344,Z,.09,.082,steel,6)
  for _,x in {85.58,86.92} do
   block(P(x,20.835,4.13),V(.182,1.324,.149),pipe)
   block(P(x,21.5,4.13),V(.37,.106,.44),edge,CFrame.Angles(-.38,0,0))
  end
  run(.063,steel,.12,{P(85.52,20.41,3.05),P(85.52,20.41,2.84),P(85.31,20.69,2.84),P(83.72,20.69,2.84),P(83.72,20.33,2.84)})
  rod(P(85.52,20.41,4.24),Z,2.62,.083,"928471",14)
  for _,z in {3.38,4.14,4.92} do
   rod(P(85.52,20.41,z),Z,.215,.136,bronze,14)
   rod(P(85.52,20.41,z+.11),Z,.057,.16,iron,8)
  end
  block(P(85.52,20.794,4.92),V(.20,.783,.141),iron)
  block(P(85.52,21.17,4.92),V(.33,.117,.367),iron,CFrame.Angles(-.55,0,0))
 elseif name=="WhistleLever" then
  local p=whistlePivot
  rod(p,Z,.29,.134,pipe,12)
  rod(p+Z*.156,Z,.06,.085,steel,6)
  beam(p,P(87.48,19.43,5.43),.115,.084,"171819")
  beam(p,P(86.00,20.17,5.43),.164,.126,iron)
  local loop={P(87.45,19.43,5.43),P(87.93,19.46,5.43)}
  for i=1,12 do local a=i*math.pi/12 table.insert(loop,P(87.93+.21*math.sin(a),19.25+.21*math.cos(a),5.43)) end
  table.insert(loop,P(87.45,19.02,5.43))
  table.insert(loop,P(87.45,19.46,5.43))
  sweep(loop,.039,"999588",10)
  rod(P(87.45,19.39,5.43),Z,.132,.073,bronze,8)

 elseif name=="Lining" then
  -- Points along the inner roof skin. Follow its changing curvature from crown to eave.
  local profile={{0,22.15},{.66,22.14},{1.29,22.11},{1.9,22.05},{2.48,21.97},{3.03,21.86},{3.56,21.74},{4.04,21.60},{4.50,21.43},{4.92,21.25},{5.30,21.05},{5.64,20.83},{5.94,20.60},{6.27,20.30},{6.56,19.99},{6.81,19.67},{7.02,19.34},{7.18,19},{7.28,18.6},{7.31,18.29}}
  local wood={"70422a","74462f","693c26","7e4c30","76432a","75472d","6a402a"}
  local function curve(x,i,s,d)
   local a,b=profile[math.max(i-1,1)],profile[math.min(i+1,#profile)]
   local pt=profile[i]
   local normal=if i==1 then -Y else V(0,a[1]-b[1],s*(b[2]-a[2])).Unit
   return P(x,pt[2],s*pt[1])+normal*d
  end
  for _,s in {-1,1} do
   for i=1,#profile-1 do
    local a,b=curve(85.09,i,s,.081),curve(85.09,i+1,s,.081)
    local d=b-a
    local rot=CFrame.Angles(-s*math.atan2(d.Y,math.abs(d.Z)),0,0)
    block((a+b)*.5,V(9.49,.077,d.Magnitude-.009),wood[1+(i*3+s)%#wood],rot)
    rod(b-Y*.032,X,9.48,.027,"331c15",8)
    rod(b-d.Unit*.052-Y*.04,X,9.48,.014,"905835",6)
   end
   for i=0,5 do
    local y=11.878+i*.409
    block(P(85.15,y,6.686*s),V(9.28,.399,.101),wood[(i+3)%7+1])
    rod(P(85.15,y+.19,6.63*s),X,9.28,.029,"371f16",8)
    rod(P(85.15,y+.138,6.63*s),X,9.28,.015,"955e39",6)
   end
   block(P(85.15,14.26,6.58*s),V(9.34,.26,.176),green)
   block(P(85.15,11.76,6.57*s),V(9.34,.18,.164),iron)
   block(P(85.15,18.455,6.783*s),V(9.3,.86,.149),green)
   block(P(85.15,18.916,6.774*s),V(9.31,.105,.241),pipe)
   -- The conduit hugs the board faces and terminates in the socket collar.
   for _,x in {86.21,88.68} do
    local path={}
    for i=1,17 do table.insert(path,curve(x,i,s,.168)) end
    table.insert(path,P(x,18.96,s*6.802))
    table.insert(path,P(x,18.55,s*6.649))
    sweep(path,.049,"242d29",10)
    for _,i in {3,7,10,13,16} do
     local p=path[i]
     local dir=(path[i+1]-path[i-1]).Unit
     rod(p,dir,.077,.071,steel,10)
     rod(p,X,.236,.029,edge,8)
    end
    rod(P(x,18.58,s*6.63),Z,.21,.181,iron,14)
    rod(P(x,18.58,s*6.49),Z,.09,.12,edge,12)
    rod(P(x,18.58,s*6.42),Z,.075,.073,steel,8)
   end
   local z=4.77*s
   rod(P(86.21,21.117,z),Y,.15,.174,green,14)
   rod(P(86.21,20.881,z),Y,.09,.208,bronze,16)
   rod(P(86.21,20.65,z),Y,.061,.181,edge,16)
   rod(P(86.37,21.101,z),X,5.9,.048,"252c26",10)
   for _,x in {84.96,86.21,87.44,88.68,89.27} do
    rod(P(x,21.101,z),X,.102,.075,edge,10)
   end
   run(.052,iron,.114,{P(83.43,21.10,z),P(83.43,20.83,z),P(83.72,20.51,s*4.2),P(83.72,20.03,s*3.81)})
   run(.048,iron,.147,{P(89.29,21.10,z),P(89.51,21.07,z),P(89.51,20.64,s*5.54),P(89.51,19.98,s*6.19),P(89.51,18.6,s*6.69)})
   block(P(89.43,18.59,6.58*s),V(.56,.412,.188),iron)
   for _,x in {89.24,89.62} do rod(P(x,18.59,6.478*s),Z,.062,.047,steel,6) end
  end
 elseif name=="Manifold" then
  -- Three feeds above the shelf, with the five stoker cocks staggered 3 over 2.
  for _,z in {-3.76,-3.21,-2.66} do
   local p=P(84.57,16.028,z)
   wheel(p,.205,"992e21")
   rod(p+X*.278,X,.34,.099,edge,12)
   rod(p+X*.151,X,.078,.116,bronze,8)
   wheel(P(84.50,15.01,z),.194,"a43323")
  end
  for _,z in {-3.475,-2.925} do wheel(P(84.50,14.53,z),.187,"9f3023") end
  block(P(84.187,14.39,-3.21),V(.138,2.32,1.484),"24262a")
  block(P(84.35,15.661,-3.46),V(.483,.084,2.16),edge)
  for _,z in {-3.865,-2.555} do
   for _,y in {13.34,15.437} do rod(P(84.267,y,z),X,.073,.051,steel,6) end
  end
  for i=1,7 do block(P(84.262,13.40+i*.106,-3.21),V(.065,.044,.885),iron,CFrame.Angles(0,0,.38)) end
  for _,k in {{4.94,18.43,.265},{5.36,16.1,.238},{4.82,15.94,.188},{2.48,17.93,.183}} do
   local p=P(84.73,k[2],-k[1])
   wheel(p,k[3],"962e20")
   rod(p+X*.38,X,.43,.095,iron)
   rod(p+X*.21,X,.16,.127,bronze,8)
  end
  run(.125,iron,.34,{P(83.72,19.96,-3.42),P(84.24,19.35,-4.71),P(84.28,17.7,-5.15),P(84.28,15.42,-5.51),P(84.28,14.2,-5.51),P(84.27,13.51,-4.98),P(84.27,11.56,-4.98)})
  run(.089,pipe,.22,{P(83.72,19.96,-3.42),P(84.25,18.54,-4.55),P(84.26,16.28,-4.79),P(84.26,15.23,-4.69),P(84.26,15.23,-3.86)})
  for _,d in {{18.43,-4.94},{16.1,-5.36},{15.94,-4.82},{17.93,-2.48}} do
   local p=P(84.26,d[1],d[2])
   rod(p,Y,.37,.162,edge,12)
   rod(p+Y*.2,Y,.135,.176,bronze,8)
   rod(p-Y*.204,Y,.11,.17,steel,8)
  end
  run(.041,bronze,.26,{P(84.18,16.52,-4.3),P(84.6,16.35,-4.41),P(84.6,15.18,-4.41),P(84.6,15.18,-4.77),P(84.6,15.87,-4.77)})
  block(P(84.37,14.94,-5.3),V(.362,.62,.693),iron)
  rod(P(84.56,14.94,-5.3),X,.08,.209,steel,24)
  rod(P(84.609,14.94,-5.3),X,.027,.161,"d6c7a4",24)
  beam(P(84.633,14.89,-5.37),P(84.633,15.03,-5.21),.015,.02,dark)
  run(.041,"ae3121",.09,{P(84.29,14.09,-6.648),P(84.29,14.09,-6.34),P(84.29,13.75,-6.34),P(84.29,13.75,-6.648)})
  for _,s in {-1,1} do
   for _,y in {15.986,16.707} do
    if y<16.1 then continue end
    local p=P(84.72,y,s*1.682)
    wheel(p,.157,"982f23")
    rod(p+X*.304,X,.38,.074,iron)
    rod(p+X*.187,X,.105,.113,bronze,8)
   end
  end
  wheel(P(84.77,18.53,2.55),.19,"af3926")
  rod(P(84.37,18.53,2.55),X,.61,.105,edge)
  wheel(P(85.03,15.967,5.68),.194,"af3926")
  rod(P(84.63,15.967,5.68),X,.61,.105,edge)
 elseif name=="DialTrim" then
  -- Concentric rolled rims leave the original face artwork and moving hands visible.
  for i,k in {{84.85,16.95,-4.30,.357},{84.85,16.95,-3.33,.388},{84.85,17.97,5.66,.373},{84.85,18.73,5.01,.327},{84.85,16.96,5.37,.416},{84.225,17.62,-.44,.335},{84.225,16.4,-.88,.225}} do
   local p=P(k[1],k[2],k[3])
   local r=k[4]
   local finish=if i==5 then steel else "b58a53"
   ring(p+X*.068,X,r+.027,.052,if i==5 then edge else bronze,32)
   ring(p-X*.001,X,r,.038,finish,32)
   ring(p-X*.03,X,r-.014,.011,if i==5 then silver else "dfbd7e",32)
  end
  for _,z in {4.903,5.844} do
   for _,y in {16.501,17.426} do
    rod(P(84.532,y,z),X,.115,.049,steel,6)
   end
  end
  for _,s in {-1,1} do
   local z=1.682*s
   for _,y in {17.23,18.79} do
    rod(P(84.222,y,z),Y,.22,.208,bronze,12)
    rod(P(84.222,y+.064,z),Y,.065,.225,brass,12)
   end
   for _,u in {-.115,.115} do rod(P(84.334,18.012,z+u),Y,1.54,.024,brass,8) end
  end
 elseif name=="BackheadFittings" then
  -- Equalizing valve casting and the air brake pedestal beneath the regulator.
  local alloy="888984"
  block(P(85.855,14.455,3.99),V(.119,2.072,1.102),"747875")
  for _,z in {3.513,4.455} do
   for _,y in {13.495,15.392} do rod(P(85.936,y,z),X,.106,.074,silver,6) end
  end
  for i,y in {14.89,13.83} do
   local p=P(86.14,y,4.03)
   rod(p+X*.124,X,.286,.352,alloy,16)
   rod(p,Y,.663,.246,alloy,16)
   rod(p+Y*.24,Y,.086,.288,"a7a59a",16)
   rod(p+Y*.33,Y,.085,.196,steel,12)
   rod(p+Y*.41,Y,.115,.105,silver,6)
   rod(p-Y*.254,Y,.083,.267,steel,14)
   rod(p-X*.244,X,.077,.098,bronze,8)
   rod(p-X*.295,X,.044,.064,silver,6)
   for _,d in {1,-1} do
    rod(p+Z*(.236*d),Y,.41,.067,"979b99",8)
    rod(p+Z*(.236*d)+Y*.22,Y,.107,.073,silver,6)
   end
   local side=if i==1 then -1 else 1
   local at=p+Y*.127
   run(.072,alloy,.085,{at,at+Z*(.349*side),at+Z*(.47*side)+Y*.126,at+Z*(.926*side)+Y*.126})
   rod(at+Z*(.81*side)+Y*.126,Z,.517,.088,if i==1 then silver else pipe,14)
   rod(at+Z*(1.072*side)+Y*.126,Z,.034,.073,steel,12)
  end
  rod(P(86.14,14.362,4.03),Y,.496,.165,steel)
  rod(P(86.14,14.312,4.03),Y,.159,.202,alloy,8)
  for i=1,9 do block(P(85.853,11.991+i*.103,3.987),V(.116,.06,.824),edge,CFrame.Angles(0,0,.44)) end
  run(.081,iron,.221,{P(86.14,13.57,4.03),P(86.14,13.21,4.03),P(85.942,12.89,4.69),P(85.942,11.46,4.69)})
  run(.033,bronze,.18,{P(86.14,14.04,4.03),P(86.14,14.04,3.577),P(86.14,13.29,3.48),P(85.62,12.51,3.47),P(85.62,11.21,3.47)})
  -- Instrument bracket, black control case, latch, selector, lamps and conduit.
  block(P(84.743,15.881,2.232),V(1.074,1.483,1.264),"242629")
  block(P(85.32,15.881,2.232),V(.123,1.431,1.215),iron)
  block(P(85.387,15.881,2.232),V(.054,1.319,1.114),"181b20")
  block(P(84.791,16.625,2.232),V(1.314,.067,1.334),edge)
  for _,y in {15.252,16.502} do
   for _,z in {1.714,2.75} do rod(P(85.424,y,z),X,.072,.043,steel,6) end
  end
  for i=0,2 do
   local p=P(85.43,16.388,1.96+.245*i)
   rod(p,X,.101,.087,steel,14)
   rod(p-X*.058,X,.049,.056,if i==0 then "81231a" else "3b473c",12)
  end
  for _,y in {15.482,15.955} do
   local p=P(85.46,y,2.359)
   rod(p,X,.182,.127,edge,16)
   rod(p-X*.091,X,.052,.104,pipe,14)
   beam(p-X*.136,p-X*.136+V(0,-.14,if y>15.6 then -.078 else .128),.06,.082,steel)
   for k=-3,3 do
    local d=Y*math.cos(k*.609)+Z*math.sin(k*.609)
    rod(p+X*.036+d*.194,X,.025,.016,"cac3ac",6)
   end
   block(p+V(.014,0,-.42),V(.12,.222,.15),edge)
   rod(p+V(-.079,0,-.42),X,.137,.041,silver)
  end
  run(.048,pipe,.184,{P(85.12,15.27,2.17),P(85.33,14.77,2.09),P(85.33,13.95,1.83),P(85.33,12.17,1.83),P(84.641,11.21,2.31)})
  -- Washout plugs, gauge siphon and the shelf over the moving firedoors.
  for _,s in {-1,1} do
   for _,y in {16.48,18.717} do
    local z=if y>17 then s*1.124 else s*.856
    if y<17 and s<0 then continue end
    local p=P(83.91,y,z)
    rod(p,X,.52,.241,edge,18)
    rod(p-X*.26,X,.062,.191,"54453a",16)
    rod(p-X*.31,X,.075,.128,"7e6653",6)
    rod(p-X*.348,X,.033,.071,iron,6)
   end
  end
  block(P(84.312,15.758,.205),V(.786,.078,2.544),edge)
  block(P(84.694,15.818,.205),V(.055,.176,2.546),iron)
  for _,z in {-.612,-.34,.501} do
   local p=P(84.451,15.807,z)
   rod(p+Y*.147,Y,.286,.109,if z>0 then bronze else "765240",12)
   rod(p+Y*.303,Y,.061,.087,steel,10)
   rod(p+Y*.383,Y,.10,.046,brass,8)
  end
  run(.032,"855535",.19,{P(84.105,18.95,.134),P(84.321,18.36,.134),P(84.321,18.09,.634),P(84.321,17.918,1.232),P(84.321,17.761,1.671)})
  run(.036,bronze,.142,{P(84.11,17.33,-.44),P(84.39,17.05,-.44),P(84.39,17.05,.256),P(84.39,16.08,.256),P(84.13,15.71,.256)})
  rod(P(84.316,18.37,.134),Y,.259,.088,brass,8)
  rod(P(84.316,18.442,.134),X,.611,.047,bronze)
  wheel(P(84.64,18.442,.134),.134,"912919")
  for _,s in {-1,1} do
   run(.042,pipe,.18,{P(84.46,18.493,.978*s),P(84.46,19.06,1.093*s),P(84.46,19.42,.677*s),P(84.46,19.885,.677*s)})
   block(P(84.433,18.577,.998*s),V(.128,.17,.15),edge)
  end
 end
 m:RemoveUnused()
 local mid=m:GetCenter()
 for _,id in m:GetVertices() do m:SetPosition(id,m:GetPosition(id)-mid) end
 return m,CFrame.new(mid/.28+offset-V(600,0,0)),m:GetSize()/.28
end

local result={}
for _,name in {"CabPipes","CabDetail","Firebox","Lining","Quadrant","Manifold","DialTrim","BackheadFittings","Throttle","WhistleLever"} do
 local build=if remove[name] then trim else details
 local mesh,cf,size=build(name)
 assert(#mesh:GetFaces()<16000 and mesh:GetCenter().Magnitude<.0001,name)
 result[name]={mesh=mesh,cf=cf,size=size}
 task.wait()
end
return result
