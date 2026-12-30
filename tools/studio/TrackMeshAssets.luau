-- Source for the group assets. Leave disabled to avoid creating new inventory entries.
local CREATE_MISSING=false
if not CREATE_MISSING then return game.ServerStorage.TrackMeshAssets:GetAttributes() end
assert(game.CreatorType==Enum.CreatorType.Group and game.CreatorId==445190 and game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local storage=game:GetService("ServerStorage")
local receipts=storage:FindFirstChild("TrackMeshAssets")
if not receipts then receipts=Instance.new("Folder") receipts.Name="TrackMeshAssets" receipts.Parent=storage end
local function upload(key,object,assetType,name)
 if receipts:GetAttribute(key) then object:Destroy() return end
 local ok,content=pcall(function()
  return game:GetService("AssetService"):CreatePlatformContentAsync(object,assetType,{Name="Strasburg Railroad "..name,CreatorType=Enum.AssetCreatorType.Group,CreatorId=445190,Description="Track detail for Strasburg Railroad, The Last Spike."})
 end)
 object:Destroy()
 if not ok then error(type(content)=="table" and game:GetService("HttpService"):JSONEncode(content) or tostring(content)) end
 assert(content.Uri:match("^rbxassetid://%d+"))
 receipts:SetAttribute(key,content.Uri)
 task.wait(1.55)
end

local function makeTimber(count)
 local em=game:GetService("AssetService"):CreateEditableMesh()
 local colors,normals={},{}
 local function box(center,size,hex,bottom)
  local color=colors[hex] or em:AddColor(Color3.fromHex(hex),1)
  colors[hex]=color
  local verts={}
  local function point(v)
   if not verts[v] then verts[v]=em:AddVertex(center+v*size*.5) end
   return verts[v]
  end
  local X,Y,Z=Vector3.xAxis,Vector3.yAxis,Vector3.zAxis
  local function quad(normal,right)
   local up=normal:Cross(right)
   local a,b,c,d=point(normal-right-up),point(normal+right-up),point(normal+right+up),point(normal-right+up)
   local norm=normals[normal] or em:AddNormal(normal)
   normals[normal]=norm
   local u=math.abs(right:Dot(size))*.24
   local v=math.abs(up:Dot(size))*.24
   local y=if count>=32 then (center.Z*.13)%1 else center.Z*.13
   local s,t,m,n=em:AddUV(Vector2.new(0,y)),em:AddUV(Vector2.new(u,y)),em:AddUV(Vector2.new(u,y+v)),em:AddUV(Vector2.new(0,y+v))
   local function tri(i,j,k,l,h,g)
    local f=em:AddTriangle(i,j,k)
    em:SetFaceColors(f,{color,color,color})
    em:SetFaceNormals(f,{norm,norm,norm})
    em:SetFaceUVs(f,{l,h,g})
   end
   tri(a,b,c,s,t,m)
   tri(a,c,d,s,m,n)
  end
  quad(X,Z) quad(-X,Z) quad(Z,X) quad(-Z,X) quad(Y,X)
  if bottom then quad(-Y,X) end
 end
 local wood={"3e3731","2f2b29","38332f","464039","352e29","413932"}
 local rng=Random.new(56423+count)
 for i=1,count do
  local z=(i-(count+1)/2)*2.125
  box(Vector3.new(0,-.092,z),Vector3.new(11.5,.58,.94),wood[rng:NextInteger(1,#wood)],true)
  for _,x in {-3.328,3.328} do
   box(Vector3.new(x,.237,z),Vector3.new(1.5,.078,.81),"2e2926")
   for _,sign in {-1,1} do
    box(Vector3.new(x+.54*sign,.329,z+.18*sign),Vector3.new(.16,.106,.17),"403a34")
   end
  end
  if i%12==0 then task.wait() end
 end
 em:RemoveUnused()
 assert(#em:GetFaces()==72*count)
 return em
end

local A=game:GetService("AssetService")
local function railImage(kind,guard)
 local width,height=256,256
 local img=A:CreateEditableImage({Size=Vector2.new(width,height)})
 local data=buffer.create(width*height*4)
 local random=Random.new(6289)
 for y=0,height-1 do
  local v=(y+.5)/height
  local distance=math.abs(v-.777)
  local head=math.clamp((.068-distance)*125,0,1)
  local grain=math.noise(y*.71,.1,7)*9
  local base=math.noise(y*.061,1.24,7)*9
  for x=0,width-1 do
   local wear=math.noise(x/27,y/2.5,.9)*5+grain+random:NextNumber(-2,2)
   local patina=base+math.noise(x/13,y/9,.11)*10+math.noise(x*.72,y*.6,.8)*7
   local raw=Color3.fromRGB(70+patina,59+patina*.9,51+patina*.8)
   local polished=Color3.fromRGB(114+wear,116+wear,118+wear)
   if guard then polished=Color3.fromRGB(94+wear,92+wear,89+wear) end
   local col=raw:Lerp(polished,math.clamp((.064-distance)*90,0,1))
   if kind=="Roughness" then
    local r=math.round(190+patina*.9-((guard and 47 or 117)+wear)*head)
    col=Color3.fromRGB(r,r,r)
   elseif kind=="Metalness" then
    local m=math.round(48+patina+164*head)
    col=Color3.fromRGB(m,m,m)
   end
   local n=4*(x+y*width)
   buffer.writeu8(data,n,math.round(col.R*255))
   buffer.writeu8(data,n+1,math.round(col.G*255))
   buffer.writeu8(data,n+2,math.round(col.B*255))
   buffer.writeu8(data,n+3,255)
  end
 end
 img:WritePixelsBuffer(Vector2.zero,img.Size,data)
 return img
end

local function woodMaps()
 local A=game:GetService("AssetService")
 local width=512
 local size=Vector2.new(width,width)
 local pixels=width*width
 local data={TimberColor=buffer.create(pixels*4),TimberNormal=buffer.create(pixels*4),TimberRoughness=buffer.create(pixels*4)}
 local heights=buffer.create(pixels*4)
 local rng=Random.new(445190)
 local function field(x,y,w,h,z)
  local a,b=x*w,y*h
  local function lerp(p,q,t) return p+(q-p)*t end
  return lerp(lerp(math.noise(a,b,z),math.noise(a-w,b,z),x),lerp(math.noise(a,b-h,z),math.noise(a-w,b-h,z),x),y)
 end
 local function write(b,n,r,g,blue)
  buffer.writeu8(b,n,math.clamp(math.round(r),0,255))
  buffer.writeu8(b,n+1,math.clamp(math.round(g),0,255))
  buffer.writeu8(b,n+2,math.clamp(math.round(blue),0,255))
  buffer.writeu8(b,n+3,255)
 end
 local knots={{.32,.28},{.72,.72},{.18,.865},{.865,.118},{.50,.53}}
 for j=0,width-1 do
  local y=j/width
  for i=0,width-1 do
   local x=i/width
   local distortion=field(x,y,3,7,3.71)*.015+field(x,y,7,23,8.21)*.003
   local knot=0
   for _,pair in knots do
    local dx=(x-pair[1])*13
    local dy=(y-pair[2])*28
    local d=dx*dx+dy*dy
    if d<4 then
     distortion-=dy*.041*math.exp(-d)
     knot+=math.exp(-d*5)*(.9+.24*math.sin(math.sqrt(d)*37))
    end
   end
   local t=(y+distortion)%1
   local soft=field(x,t,5,44,1.16)
   local lines=field(x,t,7,162,2.19)
   local fine=field(x,t,26,238,4.23)
   local check=math.clamp((math.abs(field(x,t,4,116,9.34))-.41)*6,0,1)
   local pore=rng:NextNumber(-1,1)
   local value=211+soft*38+lines*43+fine*28+8*pore-76*check-65*knot
   local rough=192+20*soft+19*lines+28*check+pore*7
   local n=(i+j*width)*4
   write(data.TimberColor,n,value+3,value+1,value-3)
   write(data.TimberRoughness,n,rough,rough,rough)
   buffer.writef32(heights,n,.32*soft+.32*lines+.21*fine+.045*pore-.49*check-.4*knot)
  end
  if j%32==0 then task.wait() end
 end
 local function height(i,j) return buffer.readf32(heights,4*((j%width)*width+i%width)) end
 for j=0,width-1 do
  for i=0,width-1 do
   local normal=Vector3.new(height(i-1,j)-height(i+1,j),height(i,j+1)-height(i,j-1),1.22).Unit
   write(data.TimberNormal,(i+j*width)*4,128+127*normal.X,128+127*normal.Y,128+127*normal.Z)
  end
  if j%64==0 then task.wait() end
 end
 local maps={}
 for k,b in data do
  local img=A:CreateEditableImage({Size=size})
  img:WritePixelsBuffer(Vector2.zero,size,b)
  maps[k]=img
 end
 return maps
end

for _,n in {8,16,32,64} do upload("Panel"..n,makeTimber(n),Enum.AssetType.Mesh,"Timber Panel "..n) end

for _,k in {"Color","Roughness","Metalness"} do upload(k,railImage(k),Enum.AssetType.Image,"Rail "..k) end

for _,k in {"Color","Roughness"} do upload("Guard"..k,railImage(k,true),Enum.AssetType.Image,"Guard Rail "..k) end
local maps=woodMaps()
for _,k in {"TimberColor","TimberNormal","TimberRoughness"} do upload(k,maps[k],Enum.AssetType.Image,"Oak "..k:sub(7)) end
return receipts:GetAttributes()
