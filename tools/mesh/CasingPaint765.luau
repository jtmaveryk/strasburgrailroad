-- Resample the unmarked black enamel below the side windows into both UV layouts.
-- Preserve the tank's rivet relief. Use the physical values sampled on the cab panel.
local A=game:GetService("AssetService")
local e=game.ServerStorage.RailroadStock["765"]
local cab=e.NKP_Cab.SurfaceAppearance
local function read(content)
 local im=A:CreateEditableImageAsync(content)
 local b=im:ReadPixelsBuffer(Vector2.zero,im.Size)
 local n=im.Size.X im:Destroy() return b,n
end
local base,w=read(cab.ColorMapContent)
assert(w==1024)
local function img(b,n)
 local a=A:CreateEditableImage({Size=Vector2.new(n,n)})
 a:WritePixelsBuffer(Vector2.zero,a.Size,b)
 return a
end
local function swatch(c)
 local src,n=read(c)
 local val=buffer.readu32(src,4*(math.floor(.153*n)*n+math.floor(.81*n)))
 local b=buffer.create(4*32*32)
 for i=0,1023 do buffer.writeu32(b,4*i,val) end
 return img(b,32)
end
local function coat(tank)
 local b,n
 if tank then b,n=read(e.Tender.NKP_TankSkin.SurfaceAppearance.ColorMapContent) assert(n==w)
 else b=buffer.create(w*w*4) end
 local function mirror(x,r) return math.abs(x%(2*r)-r) end
 for j=0,w-1 do
  for i=0,w-1 do
   local x,y=i,j
   if tank then x=i-12+(if j>=512 then 1000 else 0) y=j%512-70 end
   local ix=755+mirror(math.floor(x*(if tank then .83 else 1.36)),244)
   local iy=132+mirror(math.floor(y*(if tank then .82 else 1.66)+11*math.noise(x*.012,y*.004,2.5)),68)
   local src=4*(iy*w+ix)
   local id=4*(j*w+i)
   local d=0
   if tank then
    local a=buffer.readu8(b,id+1)-26
    d=math.sign(a)*math.max(0,math.abs(a)-3)
   end
   for k=0,2 do buffer.writeu8(b,id+k,math.clamp(buffer.readu8(base,src+k)+d,0,255)) end
   buffer.writeu8(b,id+3,255)
  end
  if j%40==0 then task.wait() end
 end
 return img(b,w)
end
return {Tank=coat(true),Jacket=coat(false),Rough=swatch(cab.RoughnessMapContent),Metal=swatch(cab.MetalnessMapContent)}
