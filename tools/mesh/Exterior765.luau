-- Studio Edit authoring source for the group assets in tools/studio/Exterior765.luau.
-- Use a copy of the pre-install Rail Drive model. Returns a mesh, CFrame and Size
-- per name. No uploads or edits to the template. Destroy the meshes after use.
-- Edit-mode, Rail Drive only. Baked components are indexed on the original mesh assets.
local ss=game:GetService("ServerStorage")
local e=ss.RailroadStock["765"]
local A=game:GetService("AssetService")
assert(game.PlaceId==5690559708 and game.CreatorId==445190 and not game:GetService("RunService"):IsRunning())
assert(e:GetAttribute("RailDrive") and e:GetAttribute("StockId")=="stock-765")
local source={
	Cab={"rbxassetid://139760398915777",53},
	Casting={"rbxassetid://117681572614223",257},
	Delivery={"rbxassetid://107908413194314",173},
	LeftLines={"rbxassetid://110764257230234",97},
	RightLines={"rbxassetid://110179259505750",197},
	FeedLines={"rbxassetid://93843170624984",92},
	SheetMetal={"rbxassetid://71253489184857&version=1",74},
	Tender={"rbxassetid://71954875399630",215},
	TankDetails={"rbxassetid://136608572502306",31},
	TankServices={"rbxassetid://110474791522986",191},
	TankHardware={"rbxassetid://131958623113898",296},
	Lamps={"rbxassetid://134137732915686&version=1",38},
	Injector={"rbxassetid://137900217110450",74},
}
local V=Vector3.new
local offset=V(0,0,-23.34495)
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

local function original(name)
 local p=assert(e:FindFirstChild("NKP_"..name,true))
 assert(p.MeshId==source[name][1],name.." changed")
 return p
end
local function edit(name)
 local p=original(name)
 local m=assert(A:CreateEditableMeshAsync(p.MeshContent,{FixedSize=false}))
 local list,vs=scan(p,m)
 assert(#list==source[name][2],name.." components changed")
 local cf=p.CFrame-offset
 local sc=p.Size/p.MeshSize
 local function transform(i,fn)
  for id in list[i].verts do m:SetPosition(id,cf:PointToObjectSpace(fn(vs[id]))/sc) end
 end
 local function omit(ids)
  for _,i in ids do for _,f in list[i].faces do m:RemoveFace(f) end end
 end
 local function black(i)
  -- Same black enamel swatch as the lamp barrels in the stock atlas.
  local uv=m:AddUV(Vector2.new(.107,.327))
  for _,f in list[i].faces do m:SetFaceUVs(f,{uv,uv,uv}) end
 end
 local function move(ids,delta)
  for _,i in ids do transform(i,function(v) return v+delta end) end
 end
 if name=="Delivery" then
  omit({30,31,32,33,36,37,41,43,47,48,49,50,52,53,56,106})
 elseif name=="SheetMetal" then
  for _,i in {1,2,11,12,51,52,67,68,69,70} do
   transform(i,function(v) return V(v.X,v.Y,math.sign(v.Z)*(7.21+(math.abs(v.Z)-7.21)*.43)) end)
  end
 elseif name=="Cab" then
  for i=14,46 do omit({i}) end
  omit({48,49,50,51,53})
 elseif name=="Casting" then
  -- Remove the two square posts on each pilot step. Keep the diagonal braces.
  omit({13,14,59,60,61,62})
 elseif name=="RightLines" then
  omit({3,22,23,24,25,27,28,29,40,41,51})
 elseif name=="LeftLines" then
  omit({1,2,5,10,11,12,14,15,16,17,18,21,22,25,26,28,38,40,43,44,45,46,61,66,67,77,82,84})
 elseif name=="FeedLines" then
  -- Keep the main engineer's delivery line, the low left pipe and the truck connections.
  omit({16,22,23,25,26,41,42,46,47,56,69,77})
 elseif name=="TankServices" or name=="Tender" then
  for i,g in list do
   local c=(g.lo+g.hi)*.5
   local z=math.abs(c.Z)
   if c.X < -752.05 and z>2.8 and z<4.25 and c.Y<6.3 then omit({i}) end
  end
  if name=="Tender" then
   omit({85,114,115,116,117,118,119,128,133,134,135,136,137,193,194})
   for _,i in {66,67,124,130} do black(i) end
   for _,i in {99,111,122,156,161,200} do
    local c=(list[i].hi+list[i].lo)*.5
    transform(i,function(v) return c+(v-c)*V(.51,.59,1) end)
    black(i)
   end
   for _,i in {14,15,16,17,18,19} do
    local c=(list[i].hi+list[i].lo)*.5
    transform(i,function(v) return c+(v-c)*V(1,.62,1) end)
   end
  end
 elseif name=="TankHardware" then
  for i,g in list do
   local c=(g.lo+g.hi)*.5
   if c.Y>19.3 and math.abs(c.Z)>6.4 and c.X < -698 and c.X > -724 then omit({i}) end
  end
  for _,i in {149,151,153,157,159,161} do
   local c=(list[i].hi+list[i].lo)*.5
   transform(i,function(v) return c+(v-c)*V(1,.62,1) end)
  end
 elseif name=="TankDetails" then
  for _,i in {11,12,20} do black(i) end
 elseif name=="Lamps" then
  -- Open the barrel fronts and seat both reflector assemblies behind their bezels.
  for _,i in {13,33} do
   local g=list[i]
   for _,f in g.faces do
    local a,b,c=table.unpack(m:GetFaceVertices(f))
    if math.min(vs[a].X,vs[b].X,vs[c].X)>g.hi.X-.005 then m:RemoveFace(f) end
   end
  end
  for i=1,#list do
   local shift=1.24
   if table.find({16,17,20,27},i) then shift-=.345
   elseif i==37 then shift-=.385
   elseif i==21 or i==24 then shift-=.53 end
   transform(i,function(v)
    if (i==14 or i==15) and v.X < -620.8 then return v end
    return v+V(shift,0,0)
   end)
  end
 else error(name) end
 m:RemoveUnused()
 local center=m:GetCenter()
 local pos=cf*(center*sc)+offset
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
 local function valve(p,side,r)
  rod(p,Z,.42,.075,steel,8)
  local c=p+Z*side*.22
  rod(c,Z,.1,.09,red,6)
  for i=0,1 do rod(c,if i==0 then X else Y,r*2,.032,red,6) end
  local points={}
  for i=0,16 do local a=i*math.pi/8 table.insert(points,c+V(math.sin(a)*r,math.cos(a)*r,0)) end
  sweep(points,.036,red,6,true)
 end

 if name=="Injector" then
  -- Fireman's side. The large insulated pipe runs under the staybolts.
  run(.163,pipe,.67,{P(62.1,13.45,-5.77),P(63.98,13.45,-5.77),P(63.98,10.84,-5.77),P(77.74,10.84,-5.77),P(78.72,10.55,-5.77),P(83.55,10.55,-5.77),P(83.55,7.88,-5.77)})
  for _,x in {65.2,71.5,77.26,82.74} do
   local y=if x>78 then 10.55 else 10.84
   boss(P(x,y,-5.77),X,.163)
   rod(P(x,y,-5.21),Z,1.06,.082,iron)
  end
  run(.335,iron,.62,{P(64.17,9.05,-4.64),P(64.17,9.05,-5.46),P(65.1,8.4,-5.75),P(77.72,9.58,-5.75),P(78.75,10.1,-5.67),P(80.29,10.1,-4.2)})
  for _,x in {65.95,71.38,77.22} do
   local y=8.4+.0935*(x-65.1)
   rod(P(x,y,-5.75),V(-1,.094,0),.18,.406,edge)
   block(P(x,y+.41,-5.73),V(.14,.84,.15),edge)
   rod(P(x,y+.78,-5.25),Z,1.13,.079,iron,8)
   rod(P(x,y+.78,-5.84),Z,.092,.097,edge,6)
  end
  run(.065,edge,.28,{P(67.1,8.7,-5.76),P(68.3,8.02,-5.76),P(76.81,8.95,-5.76),P(78.55,9.76,-5.76),P(78.55,14.7,-5.76)},8)
  run(.045,"824332",.32,{P(67.12,8.69,-5.64),P(68.3,7.89,-5.55),P(76.85,8.78,-5.55),P(78.7,9.59,-5.55),P(79.5,9.55,-4.84)},8)
  run(.108,pipe,.35,{P(77.71,14.63,-5.55),P(77.71,12.82,-5.55),P(78.73,12.82,-5.55),P(78.73,10.1,-5.55),P(77.54,9.68,-5.71)})
  for _,y in {10.42,11.81,12.82} do boss(P(78.73,y,-5.55),Y,.118) end
  valve(P(78.73,11.81,-5.8),-1,.215)
  rod(P(64.17,9.05,-4.98),Z,.19,.459,edge,16)
  bolts(P(64.17,9.05,-5.09),Z,.393,8)
  run(.065,pipe,.26,{P(78.94,12.39,-4.59),P(78.94,12.39,-5.74),P(77.45,12.39,-5.74),P(77.45,10.84,-5.74)},8)
  rod(P(77.72,12.82,-5.56),Z,.51,.173,edge,8)
  -- Open frame and paired pump heads below the fireman's window.
  block(P(86.19,8.24,-4.57),V(5.52,2.46,.34),dark)
  block(P(86.17,7.31,-5.01),V(5.82,.17,1.2),iron)
  block(P(86.04,8.36,-5.29),V(2.27,1.3,.82),iron)
  for _,x in {85.26,86.82} do
   rod(P(x,8.8,-5.5),Z,1.46,.71,iron,20)
   rod(P(x,8.8,-6.22),Z,.14,.755,edge,24)
   rod(P(x,8.8,-6.32),Z,.11,.53,"474a4a",20)
   rod(P(x,8.8,-6.4),Z,.16,.35,iron,16)
   rod(P(x,8.8,-6.5),Z,.12,.2,steel,8)
   bolts(P(x,8.8,-6.32),Z,.63,8)
   rod(P(x,9.83,-5.53),Y,.97,.121,pipe)
  end
  rod(P(86.04,8.02,-5.94),Z,.64,.376,edge)
  bolts(P(86.04,8.02,-6.27),Z,.285,6)
  run(.112,pipe,.34,{P(83.54,8.07,-5.76),P(83.54,7.76,-5.76),P(88.35,7.76,-5.76),P(88.35,9.83,-5.76),P(89.36,9.83,-4.24)})
  boss(P(83.55,8.28,-5.77),Y,.165)
  run(.19,iron,.38,{P(86.01,5.13,-5.2),P(86.94,5.435,-5.183),P(87.962,5.435,-5.183)})
  for _,x in {86.93,87.72} do boss(P(x,5.435,-5.183),X,.19) end
  rod(P(87.35,6.57,-5.183),Y,2.27,.132,pipe)
  boss(P(87.35,6.45,-5.183),Y,.132)
  valve(P(87.35,6.45,-5.41),-1,.17)
  -- Engineer's side. Keep the feed run over the truck clear of the valve gear.
  run(.079,pipe,.4,{P(80.59,13.5,5.54),P(77.88,13.5,5.54),P(76.65,10.03,5.54),P(76.65,9.49,4.85)},8)
  run(.18,iron,.73,{P(76.12,14.73,5.1),P(76.12,13.53,5.89),P(77.46,10.5,5.89),P(78.95,9.41,5.89),P(83.68,8.94,5.89),P(86.4,8.69,5.49),P(86.4,8.69,4.08)})
  boss(P(76.12,13.63,5.84),Y,.18)
  boss(P(82.31,9.08,5.89),V(1,.1,0),.18)
  run(.33,iron,.64,{P(66.96,9.28,4.72),P(66.96,8.6,5.38),P(78.92,9.77,5.31),P(82.41,9.24,5.16),P(86.84,8.56,4.1)})
  for _,x in {68.25,75.18,78.21} do rod(P(x,8.6+.098*(x-66.96),5.36),V(-1,.098,0),.21,.381,edge) end
  block(P(86.86,8.34,4.34),V(4.42,2.43,.36),dark)
  block(P(88.64,9.39,5.31),V(1.19,1.39,1.2),iron)
  rod(P(88.64,8.59,5.36),X,1.06,.306,edge)
  rod(P(88.64,9.09,5.93),Z,.07,.157,dark)
  run(.18,edge,.29,{P(85.86,6.96,6.16),P(86.86,6.96,6.16),P(86.905,5.029,5.936)})
  boss(P(86.89,5.58,6),Y,.19)
  run(.114,pipe,.18,{P(84.6,6.96,6.05),P(84.6,8.26,6.05),P(85.81,8.26,6.05),P(85.81,8.74,5.42)})
  boss(P(84.6,7.92,6.05),Y,.12)
  valve(P(84.6,7.92,6.3),1,.189)
  run(.058,edge,.27,{P(76.86,11.59,5.91),P(78.1,10.64,5.58),P(80.43,10.2,6),P(87.67,10.2,6),P(87.67,8.04,6),P(89.38,8.04,5.1)},8)
  run(.104,iron,.37,{P(88.58,8.61,5.36),P(88.58,6.88,5.36),P(89.44,5.21,4.02),P(89.44,4.56,3.15)},8)
  valve(P(88.58,7.45,5.57),1,.169)
  rod(P(86.4,8.69,4.61),Z,.18,.448,edge,16)
  bolts(P(86.4,8.69,4.72),Z,.356,8)
  rod(P(86.4,8.69,5.1),Z,.49,.267,pipe)
  for i=0,2 do
   local y=9.97-.102*i
   run(.036,edge,.26,{P(88.58,y,5.83),P(86.43,y-.21,5.83),P(84.67,y-.13,5.83),P(83.14,y+.13,5.83),P(82.81,10.29,5.83)},7)
  end
  for _,x in {85.29,87.37} do block(P(x,9.79,5.83),V(.089,.86,.145),pipe) end
  for _,s in {-1,1} do
   block(P(89.33,8.16,s*4.9),V(.21,4.32,.22),edge,CFrame.Angles(0,0,-.185))
   block(P(86.24,9.94,s*5.54),V(6.84,.16,.21),iron)
   for _,x in {83.52,84.23,86.9,88.76} do rod(P(x,9.94,s*5.68),Z,.17,.08,edge,6) end
   block(P(83.43,5.93,s*5.04),V(1.14,1.21,1.35),iron)
   block(P(83.43,5.94,s*5.77),V(1.24,1.16,.13),edge)
   block(P(83.43,6.05,s*5.86),V(.68,.36,.06),iron)
   block(P(83.43,6.58,s*5.06),V(1.17,.12,1.51),edge)
   for _,x in {82.94,83.92} do for _,y in {5.51,6.36} do rod(P(x,y,s*5.85),Z,.1,.067,steel,6) end end
   rod(P(83.43,6.95,s*5.1),Y,.79,.138,pipe)
   rod(P(83.43,7.31,s*5.38),Z,1.32,.138,pipe)
   rod(P(83.43,7.31,s*5.91),Y,.72,.127,iron)
   boss(P(83.43,7.31,s*5.91),Y,.127)
   block(P(82.23,5.51,s*5.31),V(1.14,.126,.211),edge,CFrame.Angles(0,0,-.196))
   rod(P(81.73,5.41,s*5.05),Z,.78,.124,iron)
   rod(P(81.73,5.41,s*5.47),Z,.14,.102,steel,6)
  end

 elseif name=="Journals" then
  for _,s in {-1,1} do
   for _,ax in {{79.747,3.721},{70.832,3.321}} do
    local x,y=unpack(ax)
    local function at(dx,dy,z) return P(x+dx,y+dy,s*z) end
    -- Hinged journal lids with a lower lip, retaining hasp and hinge pin.
    block(at(0,0,5.175),V(1.43,1.39,.31),pipe)
    block(at(0,0,5.39),V(1.37,1.35,.213),edge,CFrame.Angles(-s*.122,0,0))
    block(at(0,-.604,5.53),V(1.33,.106,.19),iron)
    rod(at(0,.686,5.39),X,1.47,.106,iron)
    for _,dx in {-.49,.49} do
     rod(at(dx,.686,5.39),X,.259,.151,edge)
     block(at(dx,.5,5.39),V(.235,.36,.128),edge)
    end
    block(at(0,.34,5.55),V(.339,.599,.14),iron)
    rod(at(0,.497,5.636),Z,.13,.104,steel,6)
    block(at(0,.084,5.65),V(.18,.32,.128),edge,CFrame.Angles(-s*.32,0,0))
    run(.042,edge,.18,{at(.75,.44,4.94),at(.94,.37,5.36),at(1.14,-.33,5.36),at(1.44,-.37,5.22),at(1.64,.46,4.86)},7)
    run(.039,iron,.19,{at(-.69,.33,4.86),at(-.93,.34,5.1),at(-1.28,-.29,5.1),at(-1.79,-.33,4.87)},7)
   end
   run(.046,edge,.22,{P(79.45,4.57,s*4.85),P(78.61,5.46,s*4.87),P(76.13,5.74,s*4.87),P(72.34,5.45,s*4.87),P(71.09,4.17,s*4.87)},7)
   block(P(80.74,5.04,s*5.11),V(2.17,.192,.18),edge,CFrame.Angles(0,0,-.32))
   rod(P(79.76,4.7,s*5.02),Z,.52,.13,iron)
   block(P(75.29,2.99,s*4.98),V(6.31,.08,.25),edge,CFrame.Angles(0,0,-.041))
   for _,x in {72.37,75.29,78.21} do block(P(x,3.26+(x-75.29)*.041,s*4.88),V(.197,.52,.24),iron) end
  end
 elseif name=="CrownBoxes" then
  for _,s in {-1,1} do
   local z=s*1.82
   block(P(77.46,21.39,z),V(2.69,.29,2.98),pipe,CFrame.Angles(-s*.3,0,0))
   block(P(77.46,21.96,z),V(2.51,1.09,2.47),iron)
   block(P(77.46,22.53,z),V(2.65,.128,2.61),edge)
   block(P(77.46,22.62,z),V(2.51,.085,2.45),iron)
   for _,x in {76.5,78.42} do
    block(P(x,21.99,z),V(.097,1.09,2.52),pipe)
    for _,d in {-.953,.953} do rod(P(x,22.68,z+d),Y,.087,.082,edge,6) end
   end
   block(P(77.46,21.99,s*3.08),V(1.28,.578,.061),pipe)
   for _,x in {77,77.92} do rod(P(x,22,s*3.131),Z,.075,.071,steel,6) end
  end
  rod(P(77.46,22,0),Z,1.43,.18,pipe)
  boss(P(77.46,22,0),Z,.179)
  run(.176,pipe,.48,{P(77.46,14.83,5.33),P(77.46,17.56,5.79),P(77.46,19.32,5.03),P(77.46,20.85,3.91),P(77.46,21.97,3.65),P(77.46,21.97,3.01)},14)
  for _,a in {{16.23,5.56},{18.52,5.378},{20.14,4.43}} do
   local y,z=unpack(a)
   rod(P(77.46,y,z),V(0,1,if y<17 then .17 else -.59),.135,.242,edge)
   rod(P(77.46,y,z-.33),Z,.66,.097,iron,8)
  end
  rod(P(77.46,21.97,3.21),Z,.12,.29,edge)
  run(.086,iron,.25,{P(78.32,22,3.04),P(78.32,22,3.47),P(79.1,21.14,3.47),P(80.38,21.14,3.47)},8)
 elseif name=="HoseLoop" then
  -- Return the rear service hose to the right-hand mounting bracket.
  local pts={P(151.35,6.06,1.81),P(152.45,6.06,1.81),P(152.58,5.56,1.81),P(152.68,4.53,1.51),P(152.66,3.48,1.25),P(152.54,2.78,1.42),P(152.47,2.48,1.99),P(152.44,2.61,2.58),P(152.44,3.23,2.88),P(152.47,4.24,2.63),P(152.54,5.35,2.17),P(152.34,5.89,2.17),P(151.49,5.89,2.17)}
  run(.106,pipe,.48,pts,12)
  for _,z in {1.81,2.17} do
   rod(P(152.36,5.86,z),Y,.45,.16,edge,10)
   rod(P(152.37,5.68,z),Y,.12,.19,steel,8)
  end
  rod(P(152.51,2.51,1.88),V(0,-.31,1),.19,.152,edge,10)
  block(P(152.54,5.65,1.97),V(.28,.142,.77),edge)
 elseif name=="LampBrackets" then
  -- Inner walls face into the barrel. Leave room for the moving upper reflector.
  for _,spec in {{18.301,.865,17.951,18.606},{15.746,.942,17.588,17.992}} do
   local y,r,x,back=unpack(spec)
   local function around(a,d,radius) return vertex(P(d,y+math.cos(a)*radius,math.sin(a)*radius)) end
   for i=1,48 do
    local a,b=(i-1)*math.pi/24,i*math.pi/24
    quad(around(a,x,r),around(b,x,r),around(b,back,r),around(a,back,r),edge)
   end
   rod(P(back,y,0),X,.06,r+.02,if y>17 then dark else "727574",48)
   for i=1,8 do
    local a=(i+.5)*math.pi/4
    rod(P(x-.02,y+(r+.05)*math.cos(a),(r+.05)*math.sin(a)),X,.053,.037,steel,6)
   end
  end
  for _,s in {-1,1} do
   for _,y in {14.617,17.172} do
    block(P(19.46,y-.24,s*.735),V(2.96,.181,.141),iron,CFrame.Angles(0,0,.108))
    block(P(20.42,y-.279,s*.735),V(.24,.59,.179),pipe)
    for _,x in {18.18,19.17,20.37} do rod(P(x,y-.24+(19.46-x)*.108,s*.823),Z,.08,.074,edge,6) end
   end
   run(.052,pipe,.215,{P(20.75,15.19,s*1.12),P(19.48,15.19,s*1.36),P(19.19,16.12,s*1.36),P(19.19,16.12,s*.94)},8)
  end
  run(.057,pipe,.219,{P(20.77,18.86,1.15),P(19.9,18.86,1.11),P(19.29,18.55,.78)},8)
 end
 m:RemoveUnused()
 local mid=m:GetCenter()
 for _,id in m:GetVertices() do m:SetPosition(id,m:GetPosition(id)-mid) end
 return m,CFrame.new(mid/.28+offset-V(600,0,0)),m:GetSize()/.28
end

local result={}
for _,name in {"Cab","Casting","Delivery","LeftLines","RightLines","FeedLines","SheetMetal","Tender","TankDetails","TankServices","TankHardware","Lamps","Injector","Journals","CrownBoxes","LampBrackets","HoseLoop"} do
 local build=if source[name] and name~="Injector" then edit else details
 local mesh,cf,size=build(name)
 assert(#mesh:GetFaces()<16000 and mesh:GetCenter().Magnitude<.0001,name)
 result[name]={mesh=mesh,cf=cf,size=size}
 task.wait()
end
return result
