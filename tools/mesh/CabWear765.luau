-- Generate the diffuse and relief texture for the cab in Studio. No runtime image generation.
local A=game:GetService("AssetService")
local size=Vector2.new(1024,1024)
local maps={}
for _,k in {"Color"} do maps[k]=buffer.create(4*1024*1024) end
local height=buffer.create(4*1024*1024)
local random=Random.new(8673)
local noise,abs,min,max,exp=math.noise,math.abs,math.min,math.max,math.exp
local function byte(n) return math.clamp(math.round(n),0,255) end
local function write(b,i,r,g,blue)
 buffer.writeu8(b,i,byte(r))
 buffer.writeu8(b,i+1,byte(g))
 buffer.writeu8(b,i+2,byte(blue))
 buffer.writeu8(b,i+3,255)
end
local function pixels(x,y)
 local pore=random:NextNumber(-1,1)
 local blot=noise(x*.016,y*.017,2.31)+.55*noise(x*.055,y*.056,1.11)
 local fleck=noise(x*.27,y*.27,8.94)
 if y<320 then
  -- Long walnut fibers, little pores, a few tight eyes and varnish rubbed thin.
  local drift=5*noise(x*.003,y*.013,1.4)+1.2*noise(x*.012,y*.032,7.1)
  local dx=(x-270-290*math.sin(math.floor(y/80)*4.4))/45
  local dy=(y%80-40)/9
  local ring=dx*dx+dy*dy
  local eye=exp(-ring)
  local v=y+drift-10*dy*eye
  local f=noise(x*.014,v*.52,4.34)
  local grain=noise(x*.006,v*.149,.43)
  local stripe=noise(x*.003,v*.058,2.34)
  local score=max(0,abs(noise(x*.019,v*.48,6.34))-.42)*3
  local value=196+48*grain+46*f+20*stripe+10*pore-44*score-57*eye+13*math.sin(21*ring)*eye
  return value-9,value+3,value+10,.095*f+.032*pore-.17*score
 end
 local dust=noise(x*.004,y*.008,3.345)
 local scratch=max(0,abs(noise(x*.032,(y+.26*x)*.62,9.12))-.46)*3
 local pits=max(0,abs(fleck+.34*pore)-.56)*2
 local scuff=blot*46+fleck*34+13*pore+35*dust+72*scratch-68*pits
 if y<720 then
  -- Smuts above the firehole and a rubbed, oxidized band near the door.
  local z=(x-512)/66
  local h=(590-y)/32
  local r=math.sqrt((z/1.39)^2+(h/1.09)^2)+.08*blot
  local patina=exp(-((r-.87)^2)*12)
  local soot=exp(-(z*z*.63+(h-1.44)^2*.83))
  local stain=max(0,noise(x*.24,y*.018,7.467)+.48*blot-.15)
  local value=194+scuff*(.54+.46*math.clamp((y-553)/60,0,1))-34*soot-41*stain+32*patina
  local rust=patina*(9+blot*18)+8*stain
  return value+rust+3,value-rust*.32,value-1.3*rust,.055*fleck+.034*pore-.127*pits-.09*scratch
 end
 -- Diamond tread with brighter crests in the boot paths and dirt at the edges.
 local z=(x-512)/120
 local t=(y-735)/42
 local i,j=math.floor(z/.229+.5),math.floor(t/.229+.5)
 local a,b=z/.229-i,(t/.229-j)*(if (i+j)%2==1 then 1 else -1)
 local lug=math.clamp((1-abs(a+b)*.99-abs(a-b)*4.3)*2.2,0,1)
 local boots=exp(-((abs(z)-1.31)^2)*1.2)*(.72+.3*blot)
 local value=142+scuff*.58+22*boots+lug*(32+47*boots)
 return value+5,value+2,value-4,lug*.84+.047*pore-.08*pits
end
for y=0,1023 do
 for x=0,1023 do
  local k=(y*1024+x)*4
  local r,g,b,h=pixels(x,y)
  write(maps.Color,k,r,g,b)
  -- Bake highlights and edge wear into the diffuse map for vertex-tinted meshes.
  buffer.writef32(height,k,h)
 end
 if y%64==0 then task.wait() end
end
local function sample(x,y) return buffer.readf32(height,4*((y%1024)*1024+x%1024)) end
for y=0,1023 do
 for x=0,1023 do
  local n=Vector3.new(sample(x-1,y)-sample(x+1,y),sample(x,y+1)-sample(x,y-1),1).Unit
  local i=4*(y*1024+x)
  local shade=(n.X*.57+n.Y*.82)*(if y>=720 then 102 else 48)
  for j=i,i+2 do buffer.writeu8(maps.Color,j,byte(buffer.readu8(maps.Color,j)+shade)) end
 end
 if y%64==0 then task.wait() end
end
for name,data in maps do
 local img=A:CreateEditableImage({Size=size})
 img:WritePixelsBuffer(Vector2.zero,size,data)
 maps[name]=img
end
return maps
