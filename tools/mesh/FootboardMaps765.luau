-- 765 shell and footboard maps. Upper island is the cylindrical boiler jacket.
-- A second island covers the walking plate. Seven strips fit the timber profile.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local A=game:GetService("AssetService")
local W=1024
local size=Vector2.new(W,W)
local random=Random.new(194409)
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
local joints={}
for _,station in {32.93,38.895,44.463,49.729,53.638,59.741,65.364,70.849,74.689,80.244} do
 table.insert(joints,13+(station-32.92)*21)
end
local burns={}
for i=1,112 do
 table.insert(burns,{random:NextNumber(77,947),random:NextNumber(588,828),random:NextNumber(.07,1.6),
  random:NextNumber(-.44,.49),random:NextNumber(4,45)})
end
local scratches=buffer.create(1024*1024*4)
for _,g in burns do
 local x,y,depth,dx,L=unpack(g)
 for i=0,math.floor(L) do
  local v=x+dx*i+.4*noise(i*.51,x)
  local h=depth*math.sin(math.pi*i/L)
  local k=v-floor(v)
  local p=4*(floor(v)+floor(y+i)*W)
  buffer.writef32(scratches,p,h*(1-k))
  buffer.writef32(scratches,p+4,h*k)
 end
end
local function pixel(x,y)
 local pore=random:NextNumber(-1,1)
 local fine=noise(x*.38,y*.381,2.59)
 local sun=noise(x*.016,y*.025,12.74)
 if y<568 then
  local ridge=300
  for _,k in joints do ridge=min(ridge,abs(k-x)) end
  local line=band((ridge-3)*.37)
  local dirt=band((ridge-3)*.129)
  local soot=band((y-286)/75)
  local film=noise(.19*x,.022*y,17.3)
  local wash=noise(.712*x,.016*y,18.25)*.54+noise(.076*x,.009*y,7.14)*.5
  local scale=clamp((.7*film+.66*wash+.07*pore+.09*fine-.153)*2.8,0,.9)
  local bleed=band((abs(y-286)-138)/69)
  local muted=band((y-286)/190)
  local v=30-4.5*soot+3.7*sun+2.1*fine+1.86*pore+scale*(6.7*bleed+2.1)+wash*2-4*dirt-3*line
  local h=.017*pore+.028*fine+.012*film-.031*line
  local rh=105+46*soot+17*sun+18*film+10*fine+10*pore+26*scale+12*dirt
  return v+2*dirt,v+1.5,v+3-4.8*dirt-2*scale,rh,h
 elseif y<847 then
  local dx,dy=(x-512)/90,(y-580)/75
  local wear=band((abs(dx)-1.47)/1.516)*(.52+.48*band((dy-1.7)/1.63))
  local edge=exp(-max(0,min(5.32-abs(dx),dy,3.47-dy))/.23)
  local score=buffer.readf32(scratches,4*(floor(y)*W+floor(x)))
  local scuff=.3*noise(x*.52,y*.092,3.44)+.7*noise(x*.088,y*.036,4.38)
  local polish=clamp(.79*wear+.53*scuff-.44*sun,0,1)
  local grit=max(0,noise(x*.173,y*.189,.71)+.22*fine-.283)
  local v=59+13*sun+9*fine+6.6*pore+19*polish-11*edge-22*grit+21*score
  local h=.032*pore+.042*fine-.083*score-.045*grit+.017*scuff
  return v+4*grit+1.6*edge,v,v-2*grit-1.7*edge,169+23*sun+23*fine-52*polish+31*grit-36*score,h
 elseif y<873 then
  local v=if x<215 then 64 elseif x<554 then 46 elseif x<672 then 43 else 108
  return v+3,v+1,v-2,138,.004*pore
 end
 local j=clamp(floor((y-875)/20),0,6)
 local t=y-875-j*20
 local index=({2,-4,1,3,-2,0,-1})[j+1]
 local edge=band(min(abs(t),abs(20-t))/1.8)
 local grain=y+.73*noise(x*.021,y*.063,j+.525)+2.8*noise(x*.005,y*.037,j+.1)
 local a=noise(x*.018,.315*grain,14.12)
 local b=noise(x*.049,.704*grain,17.412)
 local polish=clamp(.45+.068*index+.64*a+sun*.5,0,1)
 local plug=0
 for _,stop in {63,387,685,959} do
  local radius=sqrt(((x-stop)/2.785)^2+((t-10)/1.238)^2)
  if radius<=2.3 then plug=max(plug,band(radius)-band((radius-1.3)/.38)) end
 end
 local v=64+index+10*sun+19*a+8*b+4.3*fine+4*pore-17*edge+9*polish+22*plug
 local h=.066*a+.034*b+.022*fine+.019*pore-.119*edge+.073*plug
 return v+6-4*plug,v-8,v-18+5*plug,181-24*polish+24*a+6*b-39*plug,h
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
for n,b in {JacketPaint=color,ShoeWear=rough,Grain=normal} do
 local map=assert(A:CreateEditableImage({Size=size}))
 map:WritePixelsBuffer(Vector2.zero,size,b)
 out[n]=map
end
return out
