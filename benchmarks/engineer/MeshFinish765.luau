-- Studio Edit. Trace the uploaded meshes, independent of collision boxes and camera.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local stock=game.ServerStorage.RailroadStock["765"]
assert(stock:GetAttribute("NKP765Graphite")==1 and stock:GetAttribute("RailDrive"))
local A=game:GetService("AssetService")
local V=Vector3.new
local origin=V(-600,0,-23.34495)
local assets,images={},{}
local function mesh(p)
 if not assets[p] then assets[p]=assert(A:CreateEditableMeshAsync(p.MeshContent)) end
 return assets[p]
end
local function cast(p,start,travel)
 local m=mesh(p)
 local q=p.MeshSize/p.Size
 local face,pos=m:RaycastLocal(p.CFrame:PointToObjectSpace(origin+start)*q,p.CFrame:VectorToObjectSpace(travel)*q)
 if not face then return nil end
 return p.CFrame*(pos/q)-origin,face
end
local function sample(p,face)
 local a=p.SurfaceAppearance
 if not images[a.ColorMap] then images[a.ColorMap]=assert(A:CreateEditableImageAsync(a.ColorMapContent)) end
 local atlas=images[a.ColorMap]
 local m=mesh(p)
 local uv=Vector2.zero
 for _,i in m:GetFaceUVs(face) do uv+=m:GetUV(i)/3 end
 local point=Vector2.new(math.floor((uv.X%1)*atlas.Size.X),math.floor((uv.Y%1)*atlas.Size.Y))
 local col=atlas:ReadPixelsBuffer(point,Vector2.one)
 return buffer.readu8(col,0),buffer.readu8(col,1),buffer.readu8(col,2)
end
local function inspect()
 local pilot=stock.NKP_Pilot
 local steps=stock.NKP_Saddles
 local tested=0
 local function graphite(face,p)
  local r,g,b=sample(p,face)
  assert(r>39 and r<124 and math.abs(r-b)<22 and math.abs(g-b)<16,"smokebox atlas")
 end
 for _,side in {-1,1} do
  for level=1,2 do
   local height=6.8644+(13.2443-6.8644)*level/3
   local x=19.6457+(height-9.8898)*.6924
   for _,ds in {-.34,0,.34} do
    local tread=cast(steps,V(-x+ds,height+.18,side*5.82),V(0,-.44,0))
    assert(tread and math.abs(tread.Y-height)<.016,"tread out of pitch")
   end
  end
  local nose=cast(pilot,V(-14.9,2.348,side*4.88),V(-2,0,0))
  assert(nose and math.abs(nose.X+15.89)<.05,"pilot projection")
  assert(not cast(pilot,V(-15.61,3.1,side*4.88),V(0,-1.09,0)),"old footboard still present")
  local vent=assert(stock.NKP_SheetMetal)
  local slide=stock[(if side<0 then "Left" else "Right").." Rear Window"].Sash
  for _,p in {vent,slide} do
   local x=if p==vent then -83.658 else -86.786
   for _,offset in {V(0,.78,0),V(.57,0,0)} do
    local pt=V(x,16.179,side*7)+offset
    for _,sense in {1,-1} do
     local radial=V(0,0,side*sense)
     local hit,f=cast(p,pt+radial*.38,-radial*.81)
     assert(hit,p.Name.." glazing bar")
     local r,g,b=sample(p,f)
     if sense>0 then assert(math.max(r,g,b)<29,p.Name.." outside face")
     else assert(r>80 and r>g*1.38 and g>b*1.20,p.Name.." inside face") end
     tested+=1
    end
   end
  end
 end
 for _,h in {1.722,2.259,2.797,3.334,3.872} do
  local function depth(z)
   local pt=cast(pilot,V(-14.7,h,z),V(-3,0,0))
   return assert(pt,"missing pilot bar").X
  end
  local x,l,r=depth(.05),depth(-2.87),depth(2.87)
  assert(math.abs(l-r)<.014 and x-l>.075,"pilot sweep "..tostring(h))
 end
 local smoke=stock.NKP_Graphite
 local _,face=cast(smoke,V(-18.30,16.6,1.66),V(-5,0,0))
 local _,barrel=cast(smoke,V(-25.47,16.57,7.28),V(0,0,-4))
 assert(face and barrel and smoke.SurfaceAppearance.ColorMap~="")
 graphite(face,smoke)
 graphite(barrel,smoke)
 assert(tested==16)
 return "Four treads, two shortened footboards, five swept bars, sixteen sash faces and graphite on both faces of the smokebox passed"
end
local ok,result=pcall(inspect)
for _,m in assets do m:Destroy() end
for _,a in images do a:Destroy() end
assert(ok,tostring(result))
return result
