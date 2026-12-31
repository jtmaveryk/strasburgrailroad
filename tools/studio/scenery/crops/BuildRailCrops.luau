return function()
local a=game.AssetService
local root=Instance.new("Folder") root.Name="Rail Mud Crops"
local cache={}
local function ground(x,z)
local k=x*10000+z
if cache[k]==nil then
local hit=workspace:Raycast(Vector3.new(x,110,z),Vector3.yAxis*-150)
cache[k]=hit and hit.Instance==workspace.Terrain and hit.Material==Enum.Material.Mud and hit.Position.Y or false
end
return cache[k]
end
for side=0,1 do for col=0,4 do
local corn=(side+col)%2==1
local ref=workspace["Trackside Fields"][corn and "Corn" or "WestWheat"]
local model=Instance.new("Model") model.Name=(side==0 and "North " or "South ")..ref.Name..(col+1)
local x0=(side==0 and -6896 or -7752)+648*col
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
for i=0,39 do
local x=x0+i*16
local near=nil
for j=0,39 do
local z=sign*(48+j*16)
local ok=side==1 or x+16<=-4020
for dx=0,16,8 do for dz=0,16,8 do if not ground(x+dx,z+sign*dz) then ok=false end end end
if side==0 and col==0 and x>=-6624 and z<=-160 and z> -208 then ok=false end
if ok then
near=near or j
cells[i*100+j]=true
local low=math.min(z,z+sign*16)
local function point(X,Z) return Vector3.new(X,ground(X,Z)+h,Z) end
local function uv(X,Z)
local u=(X-x0)/640
local v=(Z-(side==0 and -688 or 48))/640
return Vector2.new(corn and .458+u*.318 or .8055+u*.181,.016+v*(corn and .59 or .355))
end
local v=0
local A,B,C,D=point(x,low),point(x,low+16),point(x+16,low+16),point(x+16,low)
local function vertex(p)
local drop=0 for offset=4,20,4 do if not ground(p.X,p.Z-sign*offset) then drop=(24-offset)/20 break end end
return top:AddVertex(p-Vector3.yAxis*drop*(h+1)),top:AddUV(uv(p.X,p.Z))
end
local a1,u1=vertex(A)
local b1,u2=vertex(B)
local c1,u3=vertex(C)
local d1,u4=vertex(D)
top:SetFaceUVs(top:AddTriangle(a1,b1,c1),{u1,u2,u3})
top:SetFaceUVs(top:AddTriangle(a1,c1,d1),{u1,u3,u4})
do
local light=side==1 and col==0
local band=j-near
local rows=light and (band<2 and 5 or band<4 and 3 or band<6 and 2 or 0) or 4
for n=0,rows-1 do
local Z=z+sign*((n+.5)*16/rows)
local y1=ground(x,Z) local y2=ground(x+16,Z)
if y1 and y2 then
local b=Vector3.new(x,y1-.65,Z) local c=Vector3.new(x+16,y2-.65,Z)
local function tip(X)
local depth=math.abs(Z)-48
local t=math.clamp((depth-9+5*math.sin(X*.038)+3*math.sin(X*.087))/420,0,1)
if light then t=math.clamp((depth-16*near-12+4*math.sin(X*.055))/80,0,1) end
local fade=.24+.76*(1-t*t*(3-2*t))
if light then fade=1-t*t*(3-2*t) end
return Vector3.new(0,h+.32+fade*((corn and 12.7 or 4.85)-h-.32+.18*math.sin(Z*7)),sign*(n%2==0 and .8 or -.8))
end
quad(stalk,b+tip(x),c+tip(x+16),c,b,n*.24,corn and .633 or .836,n*.24+(corn and .54 or 1.08),corn and .819 or .991)
end end end
end end end
for key in cells do
local x=x0+math.floor(key/100)*16 local z=sign*(48+(key%100)*16)
local function edge(k,X,Z,A,B)
if cells[k] then return end
local p=Vector3.new(X,ground(X,Z)+h,Z) local q=Vector3.new(A,ground(A,B)+h,B)
local down=Vector3.yAxis*(h+.8)
quad(top,p,q,q-down,p-down,.007,.59,.105,.609)
end
edge(key-100,x,z,x,z+sign*16)
edge(key+100,x+16,z,x+16,z+sign*16)
edge(key+1,x,z+sign*16,x+16,z+sign*16)

end
if side==1 and col==0 then
stalk:Destroy()
stalk=a:CreateEditableMesh()
for key in cells do
local x=x0+math.floor(key/100)*16 local z=48+key%100*16
local function border(neighbor,X,Z,dx,dz,ox,oz)
if cells[neighbor] then return end
for n=0,4 do
local inset=.35+n*3.22
local function pair(t)
local u,v=X+dx*t+ox*inset,Z+dz*t+oz*inset
local y=ground(u,v) or ground(X+dx*t,Z+dz*t)
local b=Vector3.new(u,y-.8,v)
local a=math.sin(u*.17+v*.34)
return b,b+Vector3.new(ox*a*.55,12.7-5.7*(n/4)^2+.38*a,oz*a*.55)
end
local b,B=pair(0) local c,C=pair(1)
local u=(key*.33+n*.275)%1
quad(stalk,B,C,c,b,u,.633,u+.54,.819)
end end
border(key-1,x,z,16,0,0,1)
border(key+1,x,z+16,16,0,0,-1)
border(key-100,x,z,0,16,1,0)
border(key+100,x+16,z,0,16,-1,0)
end
top:Destroy()
top=a:CreateEditableMesh()
local used,rects,corners,front,edges={},{},{},{},{}
for k in cells do
local x=math.floor(k/100) local z=k%100
for _,u in {x,x+1} do
front[u]=math.min(front[u] or 100,z)
for _,v in {z,z+1} do
local b=u*100+v
if not (cells[b] and cells[b-1] and cells[b-100] and cells[b-101]) then edges[b]=true end
end end end
local function free(u,v) return cells[u*100+v] and not used[u*100+v] end
for x=0,39 do for z=0,39 do if free(x,z) then
local w,d=1,1
while x>=2 and x+w<37 and w<4 and free(x+w,z) do w+=1 end
while d<(w==1 and 2 or 4) do
local ok=true
for u=x,x+w-1 do if not free(u,z+d) then ok=false end end
if not ok then break end d+=1 end
for u=x,x+w-1 do for v=z,z+d-1 do used[u*100+v]=true end end
for _,u in {x,x+w} do for _,v in {z,z+d} do corners[u*100+v]=true end end
table.insert(rects,{x,z,w,d})
end end end
local function point(u,v)
local X,Z=x0+16*u,48+16*v
local y=ground(X,Z)
if not y then y=ground(x0+16*math.floor(u),48+16*math.floor(v)) end
local height=h
if edges[u*100+v] then height=.65 end
if front[u] and v==front[u] then height=-.85 end
return {top:AddVertex(Vector3.new(X,y+height,Z)),top:AddUV(Vector2.new(.458+.318*u/40,.016+.59*v/40))}
end
local function tri(A,B,C)
top:SetFaceUVs(top:AddTriangle(A[1],B[1],C[1]),{A[2],B[2],C[2]})
end
for _,r in rects do
local x,z,w,d=table.unpack(r)
local ring={}
local function add(u,v) if corners[u*100+v] then table.insert(ring,point(u,v)) end end
for v=z,z+d-1 do add(x,v) end
for u=x,x+w-1 do add(u,z+d) end
for v=z+d,z+1,-1 do add(x+w,v) end
for u=x+w,x+1,-1 do add(u,z) end
if #ring==4 then tri(ring[1],ring[2],ring[3]) tri(ring[1],ring[3],ring[4])
else
local mid=point(x+w/2,z+d/2)
for n,p in ring do tri(mid,p,ring[n%#ring+1]) end end
end
end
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