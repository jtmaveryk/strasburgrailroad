-- Studio asset bake only. The door and barrel share one graphite finish.
-- The lower right of the same atlas holds the coal skin. All channels are opaque.
local A=game:GetService("AssetService")
local W=1024
local size=Vector2.new(W,W)
local random=Random.new(8673)
local noise,abs,exp,min,max,clamp,floor,sqrt=math.noise,math.abs,math.exp,math.min,math.max,math.clamp,math.floor,math.sqrt
local function byte(v) return clamp(math.round(v),0,255) end
local function put(b,i,r,g,c)
 buffer.writeu8(b,i,byte(r))
 buffer.writeu8(b,i+1,byte(g))
 buffer.writeu8(b,i+2,byte(c))
 buffer.writeu8(b,i+3,255)
end
local function sq(x) return x*x end
local function band(q) return exp(-q*q) end
local function nearest(v,step) return v-step*math.round(v/step) end
-- Fractured fuel fines. A jittered cell and two crossing cleavage planes form a facet.
local function crack(x,y)
 local a,b=x/6.7,y/7.3
 local f,g=floor(a),floor(b)
 local first,second,z,xx,yy=9,9,0,0,0
 for i=f-1,f+1 do for j=g-1,g+1 do
  local dx=i+.5+.81*noise(i*.371,j*.391,5.93)-a
  local dy=j+.5+.89*noise(i*.723,j*.553,1.35)-b
  local ds=dx*dx+dy*dy
  if ds<first then
   second=first
   first,z,xx,yy=ds,noise(i*.566,j*.725,1.713),dx,dy
  elseif ds<second then second=ds end
 end end
 local shape=min(1,3.5*(sqrt(second)-sqrt(first)))
 local facet=1-.66*abs(xx+z*yy)-.51*abs(yy-.45*xx)
 return shape,facet,z
end
local function pixel(x,y)
 local pore=random:NextNumber(-1,1)
 local fleck=noise(.29*x,.25*y,2.86)
 local oxide=noise(x*.009,y*.009,6.53)+.46*noise(x*.037,y*.035,3.27)
 if y>=377 and x>=597 then
  local shape,facet,z=crack(x+1.7*fleck,y+.61*pore)
  local light=14+shape*(10+9*facet+17*z)+5*pore+4*fleck+6*oxide
  return light-1,light,light+1.8,167-47*z+24*fleck+37*(1-shape),(.92+.58*z)*facet*shape+.11*pore
 end
 local dirt,rub,rain,edge,soot=0,0,0,0,0
 if y<377 then
  -- U wraps below the saddle. V runs from the smokebox face to the boiler jacket.
  local t=(x-512)/155
  local s=21.6+(y-16)/30
  local fall=abs(t)*155
  local spot=noise(y*.225,fall*.012,5.42)
  local stain=noise(y*.055,fall*.006,4.41)+.41*spot+.13*noise(y*.54,fall*.039,6)
  rain=(max(0,stain-.05)*1.33+.37*spot)*math.min(1,abs(t)*2)
  local seam=min(abs(s-22.561),abs(s-32.587))
  local seat=sqrt(sq(seam)+sq(nearest(t*5.1977,5.1977*math.pi/28)))
  edge=band((seat-.112)/.061)+.57*band((s-26.6893)/.167)
  rub=band(seat/.088)
  dirt=.51*band(seam/.25)+.38*band((s-21.76)/.22)
  soot=.65*band(t/.53)+.25*band((abs(t)-2.7)/.53)+.22*band((s-24)/1.75)
 else
  local a,b=(302-x)/53,(690-y)/53
  local r=sqrt(a*a+b*b)
  local t=math.atan2(a,b)
  local bolt=sqrt(sq(r-4.9097)+sq(nearest(t,math.pi/18)*4.91))
  local dog=sqrt(sq(r-2.891)+sq(nearest(t-math.pi/18,math.pi/9)*2.89))
  local curl=3.3*noise(x*.013,y*.013,7.29)
  local line=noise((x+curl)*.176,y*.012,6.17)
  local stain=noise((x+curl)*.05,y*.005,1.547)+.34*line
  rain=1.2*max(0,stain-.025)+.4*line
  edge=.64*band((r-3.045)/.085)+.52*band((r-5.04)/.055)+.45*band((r-2.731)/.06)+.74*band((bolt-.116)/.064)
  dirt=.65*band(dog/.29)+.33*band((r-3.023)/.35)+.25*band((r-5.12)/.27)
  rub=.4*band(bolt/.082)+.23*band((r-2.57)/.14)
  soot=.54*band(a/2.65)*band((b-4.37)/1.05)+.24*band((b+4.2)/.8)
 end
 local micro=noise(.095*x,.112*y,4.21)
 local pits=clamp((abs(fleck+.22*pore)-.44)*4.1,0,1)
 local wash=10*oxide+4.7*micro+5.9*fleck+5.4*pore-8*pits
 local v=83+wash-12*soot-10*dirt-13*edge-15*rain+8*rub
 local warm=max(0,.48*edge+.37*dirt+.37*rain+oxide*.21)
 local roughness=177+18*oxide+14*micro+12*pore+11*edge+8*dirt-32*rub
 local h=.059*fleck+.047*pore+.032*micro-.084*pits-.17*edge
 return v+5*warm,v-1-2*warm,v-2-6*warm,roughness,h
end
local color=buffer.create(W*W*4)
local rough=buffer.create(W*W*4)
local normal=buffer.create(W*W*4)
local elev=buffer.create(W*W*4)
for y=0,W-1 do
 for x=0,W-1 do
  local r,g,b,t,h=pixel(x+.5,y+.5)
  local i=4*(y*W+x)
  put(color,i,r,g,b)
  put(rough,i,t,t,t)
  buffer.writef32(elev,i,h)
 end
 if y%28==0 then task.wait() end
end
for y=0,W-1 do
 for x=0,W-1 do
  local i=4*(y*W+x)
  local u=(buffer.readf32(elev,i-(if x==0 then 0 else 4))-buffer.readf32(elev,i+(if x==W-1 then 0 else 4)))*.59
  local v=(buffer.readf32(elev,i+(if y==W-1 then 0 else W*4))-buffer.readf32(elev,i-(if y==0 then 0 else W*4)))*.59
  local k=127.4/sqrt(1+u*u+v*v)
  put(normal,i,127.5+u*k,127.5+v*k,127.5+k)
 end
 if y%64==0 then task.wait() end
end
local out={}
for n,b in {Color=color,Roughness=rough,Normal=normal} do
 local map=assert(A:CreateEditableImage({Size=size}))
 map:WritePixelsBuffer(Vector2.zero,size,b)
 out[n]=map
end
return out
