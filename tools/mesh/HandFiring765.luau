-- Rebuild chamber, coal stage and fireman's shovel on the graphite 765 in Edit.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local e=game.ServerStorage.RailroadStock["765"]
assert(e:GetAttribute("NKP765Graphite") and e:GetAttribute("RailDrive"))
local A=game:GetService("AssetService")
local V,C=Vector3.new,CFrame.new
local offset=V(-600,0,-23.34495)
local coalMesh=A:CreateEditableMeshAsync(e.Tender.NKP_Coal.MeshContent)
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
 local function bar(a,b,d,col,n)
  local axis=(b-a).Unit
  local u=axis:Cross(if math.abs(axis.Y)<.90 then Y else Z).Unit
  local v=axis:Cross(u)
  local l,h={},{}
  n=n or 10
  for i=1,n do
   local t=math.pi*2*i/n
   local side=(u*math.cos(t)+v*math.sin(t))*(d*.5)
   l[i]=vertex(a+side) h[i]=vertex(b+side)
  end
  for i=1,n do
   local j=i%n+1
   quad(l[i],l[j],h[j],h[i],col)
   if i>1 and i<n then face(l[1],l[j],l[i],col) face(h[1],h[i],h[j],col) end
  end
 end
 local function lump(center,w)
  local l,h={},{}
  local top=vertex(center+Y*w*.72)
  local low=vertex(center-Y*w*.58)
  local base=r(0,6.28)
  for i=1,5 do
   local a=base+i*1.25664
   local dir=V(math.cos(a),0,math.sin(a)*.83)
   l[i]=vertex(center+(dir*r(.72,1.15)-Y*r(.12,.37))*w)
   h[i]=vertex(center+(dir*r(.49,.92)+Y*r(.24,.56))*w)
  end
  local col=pick({"171719","252628","101115","1f2225","242322","151619","363537"})
  for i=1,5 do
   local j=i%5+1
   quad(l[j],l[i],h[i],h[j],col)
   face(h[j],h[i],top,if i==3 then "3d3d40" else col)
   face(l[i],l[j],low,"101014")
  end
 end
 local function floor(x,z)
  local t=math.max(0,83.39-x)
  return 12.952-.24*math.min(t,1.7)+.096*t+.05*math.sin(z*6+x*8)+.046*math.sin(z*11-x*4)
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
  -- Splay into the combustion chamber, returning all four edges behind the casting.
  for _,b in {{82.57,1.93,1.21},{82.09,2.58,1.53}} do
   local q={}
   for i=1,32 do
    local a=math.pi*i/16
    local function edge(t) return math.sign(t)*math.abs(t)^.32 end
    q[i]=vertex(P(b[1],13.695+b[3]*edge(math.cos(a)),b[2]*edge(math.sin(a))))
   end
   for i=1,32 do local j=i%32+1 quad(prev[i],q[i],q[j],prev[j],"3c2219") end
   prev=q
  end
  block(P(76.62,13.93,0),V(.14,4.3,5.8),"190e0a")
  block(P(79.56,15.60,0),V(6.02,.20,5.51),"160e0a")
  block(P(79.68,12.08,0),V(6.32,.20,5.59),"180c08")
  for _,s in {-1,1} do
   block(P(79.7,13.8,s*2.64),V(6.10,3.65,.20),"21110b")
  end
  for i=0,10 do
   local y=12.28+i*.305
   local function brick() return pick({"422115","492317","351711","452218","552819","38201c"}) end
   for j=-4,4 do block(P(76.73,y,j*.624+(i%2)*.296),V(r(.12,.18),.294,.613),brick()) end
   for _,s in {-1,1} do
    for j=0,9 do block(P(76.92+j*.55+(i%2)*.24,y,s*2.489),V(.534,.297,r(.10,.18)),brick()) end
   end
  end
  for j=-6,6 do
   local z=j*.389
   for k=0,9 do
    block(P(76.98+.55*k,14.57+.145*k-.10*z*z,z),V(.57,.18,.39),pick({"291a14","3c2418","35211a","47271d"}),CFrame.Angles(-z*.19,0,-.249))
   end
  end
  for j=-15,15 do block(P(79.85,12.283,j*.152),V(6.29,.182,.095),"342b24") end
  for j=-1,1 do block(P(83.432+j*.053,12.957,0),V(.034,.036,1.59),"4d4032") end
 elseif name=="CoalStage" then
  -- The bunker slides feed a shallow, flared steel shovel plate. Keep the
  -- outside corners clear for the two gangway entrances.
  local lip="68635b"
  block(P(94.97,13.56,0),V(.23,4.65,4.15),"121316")
  block(P(95.36,11.54,0),V(.99,.23,3.8),iron)
  block(P(94.75,12.74,0),V(.23,2.52,3.4),"07070a")
  block(P(94.12,11.55,0),V(1.74,.13,3.66),edge,CFrame.Angles(0,0,-.12))
  block(P(93.27,11.44,0),V(.095,.072,3.71),lip)
  for i=-1,1 do
   block(P(94.05,11.33,i*1.43),V(1.30,.14,.09),iron,CFrame.Angles(0,0,.31))
   block(P(94.13,11.38,i*1.43),V(1.45,.09,.18),edge,CFrame.Angles(0,0,-.12))
  end
  for _,s in {-1,1} do
   local z=s*1.78
   block(P(94.65,13.62,z),V(.215,4.43,.197),iron)
   block(P(94.53,13.62,z),V(.045,4.43,.252),"444449")
   block(P(94.04,11.75,z),V(1.57,.50,.089),iron,CFrame.Angles(0,0,-.25))
   block(P(94.05,12.01,z),V(1.68,.056,.113),edge,CFrame.Angles(0,0,-.25))
   for j=0,9 do
    local p=P(94.51,11.83+j*.41,z)
    bar(p,p+.056*X,.086,if j%3==0 then "696058" else steel,6)
   end
   for j=1,2 do
    local p=P(94.37,13.78+j*.94,z)
    block(p,V(.09,.31,.46),edge)
    bar(p-Y*.16,p+Y*.16,.11,steel)
    for _,w in {-1,1} do bar(p+Z*w*.155,p+Z*w*.155+X*.092,.073,steel,6) end
   end
  end
  for i=0,3 do
   local y=13.99+i*.49
   block(P(94.59,y,0),V(.158,.473,3.40),if i%2==0 then "282729" else "222326")
   block(P(94.50,y-.20,0),V(.052,.043,3.23),"424142")
   for _,s in {-1,1} do
    local p=P(94.48,y,s*1.35)
    bar(p,p+.05*X,.09,edge,6)
   end
  end
  for _,z in {-1.19,1.19} do
   block(P(94.43,14.79,z),V(.055,2.09,.16),iron)
   for i=0,3 do local p=P(94.42,14.01+.49*i,z) bar(p,p+.04*X,.07,steel,6) end
  end
  bar(P(94.28,14.21,-.45),P(94.28,14.21,.45),.086,steel)
  for _,z in {-.45,.45} do bar(P(94.28,14.21,z),P(94.53,14.21,z),.091,edge) end
  for i=1,42 do
   local p=P(r(93.34,93.71),11.54,r(-1.57,1.57))
   block(p,V(r(.11,.49),.012,.014),pick({"484746","575350","343436"}),CFrame.Angles(0,r(-.26,.26),-.12))
  end
  -- Two curved keepers for the shovel socket and shaft.
  for _,y in {12.02,13.36} do
   local p=P(94.53,y,-1.64)
   local q=P(93.24+(14.04-y)*.3057,y,-1.44)
   bar(p,q-.1*Y,.069,iron)
   bar(q-.1*Y,q-.1*Y+.16*Z,.061,edge)
   bar(q-.1*Y+.16*Z,q+.05*Y+.16*Z,.063,edge)
  end
 elseif name=="GateCoal" then
  -- Several irregular ranks bridge the gap between the closed slide and lip.
  for i=0,8 do
   local x=93.54+i*.137
   if i>0 then
    local depth=1.96*(i/8)^1.7
    block(P(x+.04,11.63+depth*.5,0),V(.16,depth+.07,3.20),"131417")
   end
   for j=-9,9 do
    local z=j*.171+r(-.055,.055)
    local crown=1-math.min(1,math.abs(z)*.52)
    local y=11.63+1.96*(i/8)^1.7+crown*.125+math.noise(i*.42,z*.97)*.12
    for k=1,2 do lump(P(x+r(-.086,.086),y-r(.002,.21),z+r(-.07,.07)),r(.115,.242)) end
   end
  end
  for i=1,55 do lump(P(r(93.30,93.60),r(11.505,11.625),r(-1.67,1.67)),r(.018,.080)) end
 elseif name=="Shovel" then
  -- A dish pressed from one piece of steel, rolled edges, ferrule, wooden
  -- shaft and a D handle. Local +X runs from the grip to the cutting edge.
  local prev
  for _,a in {{1.24,.227,.143},{1.40,.405,.053},{1.68,.456,.004},{2.19,.461,-.045},{2.50,.425,-.078},{2.565,.414,-.09}} do
   local row={}
   for j=-6,6 do
    local u=j/6
    row[j]=vertex(V(a[1]-.079*u^4,a[3]+.115*u^2+.132*u^10*math.min(1,(2.565-a[1])*2.2),a[2]*u))
    if prev and j> -6 then
     quad(prev[j-1],prev[j],row[j],row[j-1],if a[1]>2.50 then "9a9383" elseif math.abs(j)>4 then "41434a" else "58595e")
    end
   end
   prev=row
  end
  bar(-X*.55,X*.98,.108,"774d32",14)
  bar(-X*.49,X*.81,.115,"865b3b",16)
  bar(X*.81,X*1.32,.132,"2b2b2d")
  bar(X*.81,X*.90,.143,"78716a")
  bar(X*1.30,V(1.71,.028,0),.093,"3b3b40")
  for _,s in {-1,1} do
   local q=V(-.74,0,.20*s)
   bar(-X*.428,q,.062,"434042")
   bar(q,q-.18*X,.058,edge)
   bar(X*1.27,V(1.48,.11,.225*s),.047,edge)
   bar(.996*X+.06*Z*s,.996*X+.078*Z*s,.051,steel)
  end
  bar(-X*.50,-X*.412,.133,steel)
  bar(V(-.91,0,-.226),V(-.91,0,.226),.114,"58371f",14)
 elseif name=="ShovelLoad" then
  for i=1,41 do
   local x,z=r(1.46,2.32),r(-.32,.32)
   lump(V(x,.116+.074*math.cos(3.4*(x-1.91))-.18*math.abs(z)+r(-.051,.065),z),r(.063,.141))
  end
 elseif name=="BunkerCrown" then
  -- The heaped surface peaks between the rolled upper edges.
  for i=1,415 do
   local x=r(99.65,121.91)
   local z=r(-5.93,5.93)
   local y=e.Tender.NKP_Coal
   if not y then error("Missing load") end
   local sc=y.MeshSize/y.Size
   local pos=y.CFrame:PointToObjectSpace(P(x,25,z)+offset)*sc
   local _,p=coalMesh:RaycastLocal(pos,y.CFrame:VectorToObjectSpace(-Y*9)*sc)
   if p then
    local q=y.CFrame*(p/sc)-offset
    lump(q,r(.084,.283))
   end
  end
 elseif name=="Firebed" or name=="GrateCoal" then
  local hot=name=="Firebed"
  if hot then
   local prev
   for i=0,33 do
    local row={}
    for j=0,35 do
     local x,z=83.378-.202*i,(j-17.5)*math.min(.146,.069+.012*i)
     row[j]=vertex(P(x,floor(x,z)+r(-.025,.022),z))
     if prev and j>0 then quad(prev[j-1],prev[j],row[j],row[j-1],pick({"ff7414","ffa428","ff510a","ffbd36","dd2803"})) end
    end
    prev=row
   end
  end
  -- Fractured clinker with a hot, uneven lower crust.
  for i=0,34 do for j=-12,12 do
   local x,z=83.229-i*.187+r(-.042,.036),j*math.min(.189,.091+.014*i)+r(-.052,.052)
   local size=r(.085,.21)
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
    local x,z=r(77.01,82.87),r(-1.51,1.51)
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
  for i=1,93 do
   local x,z=r(77.27,82.72),r(-1.81,1.81)
   z*=math.clamp((83.75-x)*.69,.54,1)
   local base=P(x,floor(x,z)-.16,z)
   local height=r(.43,1.94)*math.clamp((83.48-x)*.79,.26,1)
   local width=r(.066,.209)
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
  block(P(82.55,2*12.87-h+.01,0),V(.02,.02,.02),"14100e")
 end
 m:RemoveUnused()
 local mid=m:GetCenter()
 local size=m:GetSize()/.28
 for _,id in m:GetVertices() do m:SetPosition(id,m:GetPosition(id)-mid) end
 local cf=C(mid/.28+offset)
 if name=="CoalStage" or name=="GateCoal" then cf+=X*.58 end
 if name=="Hearth" or name=="Firebed" or name=="GrateCoal" or name:match("^Flame") then cf+=X*e:GetAttribute("NKP765BackheadShift") end
 if name=="Shovel" or name=="ShovelLoad" then cf=C(mid/.28) end
 return m,cf,size
end
local items={}
for _,name in {"Hearth","Firebed","GrateCoal","Flame1","Flame2","Flame3","CoalStage","GateCoal","Shovel","ShovelLoad","BunkerCrown"} do
 local m,cf,size=details(name)
 assert(#m:GetFaces()<20000,name)
 local part=A:CreateMeshPartAsync(Content.fromObject(m),{RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=Enum.CollisionFidelity.Box})
 items[name]={part=part,mesh=m,cf=cf,size=size,faces=#m:GetFaces()}
 task.wait()
end
coalMesh:Destroy()
-- Drop only the hidden upper ashpan faces below the grate. The original
-- sloped end otherwise divides the deeper chamber two studs from the door.
local boiler=e.NKP_Boiler
local shell=A:CreateEditableMeshAsync(boiler.MeshContent)
local scale=boiler.MeshSize/boiler.Size
local count=0
for _,v in shell:GetVertices() do
 local pos=boiler.CFrame*(shell:GetPosition(v)/scale)-offset
 if math.abs(pos.Y-14.182)<.003 and (math.abs(pos.X+78.62)<.005 or math.abs(pos.X+62.072)<.005) then
  shell:SetPosition(v,boiler.CFrame:PointToObjectSpace(offset+V(pos.X,11.98,pos.Z))*scale)
  count+=1
 end
end
assert(count>=6 and count<=48,tostring(count))
assert(shell:GetCenter().Magnitude<.005)
items.Boiler={mesh=shell,cf=boiler.CFrame,size=boiler.Size,faces=#shell:GetFaces(),
 part=A:CreateMeshPartAsync(Content.fromObject(shell),{RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=Enum.CollisionFidelity.Box})}
return items
