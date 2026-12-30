-- Generate paint and tangent normals for the continuous tank flank.
-- Material coordinates stay in the same sheet space across the UV fold.
local A=game:GetService("AssetService")
local W=1024
local noise,sqrt,exp,clamp=math.noise,math.sqrt,math.exp,math.clamp
local function buf() return buffer.create(4*W*W) end
local color,norm=buf(),buf()
local function byte(n) return clamp(math.round(n),0,255) end
local function put(b,i,r,g,t)
 buffer.writeu8(b,i,byte(r))
 buffer.writeu8(b,i+1,byte(g))
 buffer.writeu8(b,i+2,byte(t))
 buffer.writeu8(b,i+3,255)
end
-- Use the original seam spacing. All rivets and their shadows continue
-- beneath the independent gold lettering, including through the counters.
local function nearest(v,t) return v-t*math.round(v/t) end
local function sample(x,y)
 local i=math.floor((x-76)/110+.5)
 local dx=x-(76+110*i)
 local dy=nearest(y-19,13.25)
 if y<13 or y>352 then
  local h=if y<13 then 7 else (if y<361 then 357 else 365)
  dx,dy=nearest(x-(h==365 and 6 or 0),12),y-h
 end
 local r=dx*dx+dy*dy
 local grain=noise(x*.397,y*.41,4.35)
 local oil=noise(x*.0091,y*.013,1.33)+.33*noise(x*.024,y*.03,7.3)
 local rain=noise(x*.113+.12*oil,y*.007,6.66)
 local fine=noise(x*.565,y*.065,8.39)
 local enamel=26.5+3.1*oil+2.1*grain+1.1*rain+.8*fine+3.2*math.max(0,rain-.27)
 local nx,ny=grain*.042,fine*.041
 if r<20 and i>=0 and i<=17 then
  local rad=sqrt(r)
  local mask=clamp((2.53-rad)*1.52,0,1)
  enamel+=mask*(18-5*dy-2*dx)-9*exp(-((rad-2.55)^2)/.82)
  nx+=dx*.36*mask
  ny-=dy*.36*mask
 end
 local nz=sqrt(math.max(.02,1-nx*nx-ny*ny))
 return enamel,nx,ny,nz
end
for y=0,W-1 do
 for x=0,W-1 do
  local u=x-12+(if y>=512 then 1000 else 0)
  local v=clamp(y%512-70,-3,374)
  local a,nx,ny,nz=sample(u+.5,v+.5)
  local i=4*(x+y*W)
  put(color,i,a-1,a,a+2.1)
  put(norm,i,128+127*nx,128+127*ny,128+127*nz)
 end
 if y%24==0 then task.wait() end
end
local function material(b)
 local img=assert(A:CreateEditableImage({Size=Vector2.new(W,W)}))
 img:WritePixelsBuffer(Vector2.zero,img.Size,b)
 return img
end
return {Paint=material(color),Relief=material(norm)}
