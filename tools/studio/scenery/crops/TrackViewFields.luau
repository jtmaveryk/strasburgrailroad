return function(rail)
local a=game.AssetService
local root=Instance.new("Folder") root.Name=rail and "Rail Mud Crops" or "Crossing Fields"
local cache={}
local function ground(x,z)
local k=x*10000+z
if cache[k]==nil then
local hit=workspace:Raycast(Vector3.new(x,110,z),Vector3.yAxis*-150)
cache[k]=hit and hit.Instance==workspace.Terrain and hit.Material==Enum.Material.Mud and hit.Position.Y or false
end
return cache[k]
end
for side=0,1 do for col=0,(rail and 4 or 3) do
local corn=(side+col)%2==1
local ref=workspace["Trackside Fields"][corn and "Corn" or "WestWheat"]
local model=Instance.new("Model") model.Name=(side==0 and "North " or "South ")..ref.Name..(col+1)
local width=side==0 and 640 or 544
local x0=-9952+(width+8)*col
if rail then width=640 x0=(side==0 and -6896 or -7752)+648*col end
local sign=side==0 and -1 or 1
local h=corn and 3.9 or 1.66
local top=a:CreateEditableMesh() local stalk=a:CreateEditableMesh()
local function quad(e,p,q,r,s,u,v,U,V)
local b,c,d,f=e:AddVertex(p),e:AddVertex(q),e:AddVertex(r),e:AddVertex(s)
local i,j,k,l=e:AddUV(Vector2.new(u,v)),e:AddUV(Vector2.new(U,v)),e:AddUV(Vector2.new(U,V)),e:AddUV(Vector2.new(u,V))
e:SetFaceUVs(e:AddTriangle(b,c,d),{i,j,k})
e:SetFaceUVs(e:AddTriangle(b,d,f),{i,k,l})
end
local cells={}
for i=0,width/16-1 do
local x=x0+i*16
local near=nil
for j=0,(rail and 39 or 55) do
local z=sign*(48+j*16)
local ok=rail and (side==1 or x+16<=-4020) or not rail and (side==0 or x+16<=-7760)
if rail and side==0 and col==0 and x>=-6624 and z<=-160 and z> -208 then ok=false end
for dx=0,16,8 do for dz=0,16,8 do if not ground(x+dx,z+sign*dz) then ok=false end end end

if ok then
near=near or j
cells[i*100+j]=true
local low=math.min(z,z+sign*16)
local function point(X,Z) return Vector3.new(X,ground(X,Z)+h,Z) end
local function uv(X,Z)
local u=(X-x0)/width
local depth=rail and 640 or 896 local v=(Z-(side==0 and -depth-48 or 48))/depth
return Vector2.new(corn and .458+u*.318 or .8055+u*.181,.016+v*(corn and .59 or .355))
end
local v=0
local A,B,C,D=point(x,low),point(x,low+16),point(x+16,low+16),point(x+16,low)
local function vertex(p)
local drop=0
return top:AddVertex(p-Vector3.yAxis*drop*(h+1)),top:AddUV(uv(p.X,p.Z))
end
local a1,u1=vertex(A)
local b1,u2=vertex(B)
local c1,u3=vertex(C)
local d1,u4=vertex(D)
top:SetFaceUVs(top:AddTriangle(a1,b1,c1),{u1,u2,u3})
top:SetFaceUVs(top:AddTriangle(a1,c1,d1),{u1,u3,u4})
do
local band=j-near
local rows=band<(corn and 6 or 5) and (band<2 and 7 or 5) or 0
for n=0,rows-1 do
local Z=z+sign*((n+.5)*16/rows)
local y1=ground(x,Z) local y2=ground(x+16,Z)
if y1 and y2 then
local function pair(X,Y)
local wave=math.sin(.071*X+.14*Z)+.47*math.sin(.19*X-.32*Z)
local depth=math.abs(Z)-48-16*near
local t=math.clamp((depth-6+wave*2)/(corn and 90 or 74),0,1)
local fade=1-t*t*(3-2*t)
local b=Vector3.new(X,Y-.65,Z+.32*wave)
local height=h+.16+fade*((corn and 14.1 or 5.35)-h-.16+.25*wave+.18*math.sin(Z*4+X))
return b,b+Vector3.new(0,height,sign*(.36*wave+(n%2==0 and .53 or -.53)))
end
local b,B=pair(x,y1) local c,C=pair(x+16,y2)
local u=(n*.371+j*.173)%1
quad(stalk,B,C,c,b,u,corn and .633 or .836,u+(corn and .54 or 1.08),corn and .819 or .991)
end end end
end end end
for key in cells do
local x=x0+math.floor(key/100)*16 local z=sign*(48+(key%100)*16)
local function edge(k,X,Z,A,B)
if cells[k] then return end
local p=Vector3.new(X,ground(X,Z)+h,Z) local q=Vector3.new(A,ground(A,B)+h,B)
local down=Vector3.yAxis*(h+.8)
quad(top,p,q,q-down,p-down,corn and .49 or .007,corn and .32 or .59,corn and .51 or .105,corn and .325 or .609)
end
edge(key-100,x,z,x,z+sign*16)
edge(key+100,x+16,z,x+16,z+sign*16)
edge(key+1,x,z+sign*16,x+16,z+sign*16)

end
local fronts={}
for key in cells do
local X=x0+math.floor(key/100)*16
local depth=48+key%100*16
for _,u in {X,X+16} do fronts[u]=math.min(fronts[u] or math.huge,depth) end
end
for _,id in top:GetVertices() do
local p=top:GetPosition(id)
local dist=math.abs(p.Z)-fronts[p.X]
if dist<48 then
local t=math.clamp((dist-14)/32,0,1)
local y=ground(p.X,p.Z)-1.25+(h+1.25)*t*t*(3-2*t)
top:SetPosition(id,Vector3.new(p.X,math.min(y,p.Y),p.Z))
end
end
if rail and side==1 and col==0 then
for j=2,12 do
local z=48+j*16
for n=(j>=11 and -10 or j==10 and -4 or -1),18 do
local X=-7608-2.25*n
local function pair(Z)
local y=ground(X,Z) or ground(-7616,Z) or ground(-7632,Z) or 29
local b=Vector3.new(X+.35*math.sin(Z*.29+n),y-.7,Z)
local fade=math.min(1,(Z-60)/43,(280-Z)/41)*(1-(math.max(0,n)/19)^1.7)
return b,b+Vector3.new(.45*math.cos(n),4.25+9.8*fade+.35*math.sin(n+Z),0)
end
local b,B=pair(z) local c,C=pair(z+16)
local u=(n*.37+j*.54)%1
quad(stalk,B,C,c,b,u,.633,u+.54,.819)
end end end
if not rail and side==0 and col==2 then
for k in cells do
local x=x0+math.floor(k/100)*16 local j=k%100
if x>=-8480 and x<=-8400 and j<10 then
for _,dir in {-1,1} do
if not cells[k+100*dir] then
local edge=x+8+dir*8
for n=0,12 do
local X=edge-dir*(.4+n*1.95)
local function pair(Z)
local b=Vector3.new(X,(ground(X,Z) or ground(edge,Z))-.75,Z)
local rise=2.1+3.45*(1-(n/13)^1.5)+.22*math.sin(X*.67+Z*.14)
return b,b+Vector3.new(dir*.46*math.sin(n+Z),rise,0)
end
local b,B=pair(-48-j*16) local c,C=pair(-64-j*16)
local u=(n*.376+j*.21)%1
quad(stalk,B,C,c,b,u,.836,u+1.08,.991)
end end end end end end
if not rail and side==0 and col==2 then
for x=-8496,-8400,16 do
for n=0,19 do
local z=-176-n*2
local function pair(X)
local b=Vector3.new(X,ground(X,z)-.75,z)
return b,b+Vector3.new(0,5.6-3.6*(n/19)^1.4+.18*math.sin(X+n),.32)
end
if ground(x,z) and ground(x+16,z) then
local b,B=pair(x) local c,C=pair(x+16)
quad(stalk,B,C,c,b,n*.27,.836,n*.27+1.08,.991)
end end end end
local links,offset={},{}
local function connect(p,q)
links[p]=links[p] or {} links[p][q]=true
links[q]=links[q] or {} links[q][p]=true
end
for key in cells do
local p=Vector3.new(x0+math.floor(key/100)*16,0,sign*(48+key%100*16))
local x,z=Vector3.xAxis*16,Vector3.zAxis*sign*16
if not cells[key-100] then connect(p,p+z) end
if not cells[key+100] then connect(p+x,p+x+z) end
if not cells[key-1] then connect(p,p+x) end
if not cells[key+1] then connect(p+z,p+z+x) end
end
local zero=Vector3.zero
for step=1,7 do
local nextOffsets={}
for p,neighbors in links do
local sum,n=zero,0
for q in neighbors do sum+=q-p+(offset[q] or zero) n+=1 end
local d=(offset[p] or zero):Lerp(sum/n,.5)
if not ground(p.X+d.X,p.Z+d.Z) then d=offset[p] or zero end
nextOffsets[p]=d
end
offset=nextOffsets
end
-- Carry the rounded headland shape through adjacent planting rows.
local nodes={}
local dx,dz=Vector3.xAxis*16,Vector3.zAxis*16
for key in cells do
local p=Vector3.new(x0+math.floor(key/100)*16,0,sign*(48+key%100*16))
for _,v in {p,p+dx,p+dz*sign,p+dx+dz*sign} do
if not links[v] then nodes[v]=true end
end
end
for pass=1,36 do
local nextMap=table.clone(offset)
for p in nodes do
local avg=((offset[p+dx] or zero)+(offset[p-dx] or zero)+(offset[p+dz] or zero)+(offset[p-dz] or zero))*.25
nextMap[p]=(offset[p] or zero):Lerp(avg,.85)
end
offset=nextMap
end
local function shift(x,z)
local X=x0+16*math.floor((x-x0)/16)
return (offset[Vector3.new(X,0,z)] or zero):Lerp(offset[Vector3.new(X+16,0,z)] or zero,(x-X)/16)
end
for _,e in {top,stalk} do
for _,id in e:GetVertices() do
local p=e:GetPosition(id)
local z=math.floor(p.Z/16)*16
local d=shift(p.X,z):Lerp(shift(p.X,z+16),(p.Z-z)/16)
if d.Magnitude>.001 then
local q=p+d
local y=ground(q.X,q.Z) local base=ground(p.X,p.Z)
e:SetPosition(id,q+Vector3.yAxis*(y and base and y-base or 0))
end
end
end
for name,e in {Canopy=top,Stalks=stalk} do
if #e:GetFaces()>0 then
local center=e:GetCenter()
for _,id in e:GetVertices() do e:SetPosition(id,e:GetPosition(id)-center) end
local result,content=a:CreateDataModelContentAsync(Content.fromObject(e))
assert(result==Enum.CreateContentResult.Success,tostring(result))
local p=a:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Box})
p.Position=center p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.DoubleSided=true p.Name=name p.Color=ref[name].Color
ref[name]:FindFirstChildOfClass("SurfaceAppearance"):Clone().Parent=p
p.Parent=model
end e:Destroy() end
model.Parent=root
end end
root.Parent=workspace return root
end