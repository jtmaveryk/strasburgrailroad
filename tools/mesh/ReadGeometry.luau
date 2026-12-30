local ser=game:GetService("SerializationService")
local geom=game:GetService("GeometryService")
local u8,u16,u32,f32,read=buffer.readu8,buffer.readu16,buffer.readu32,buffer.readf32,buffer.readstring
local function chunk(b,off,n,len)
 if n==0 then local a=buffer.create(len) buffer.copy(a,0,b,off,len) return a end
 if u32(b,off)==0xfd2fb528 then local a=buffer.create(n) buffer.copy(a,0,b,off,n) return game:GetService("EncodingService"):DecompressBuffer(a,Enum.CompressionAlgorithm.Zstd,len) end
 local o=buffer.create(len)
 local i,j,last=off,0,off+n
 local function count(k)
  if k==15 then repeat local v=u8(b,i) i+=1 k+=v until v~=255 end
  return k
 end
 while i<last do
  local token=u8(b,i) i+=1
  local lit=count(bit32.rshift(token,4))
  buffer.copy(o,j,b,i,lit) i+=lit j+=lit
  if i==last then break end
  local gap=u16(b,i) i+=2 assert(gap>0 and gap<=j)
  local amount=count(bit32.band(token,15))+4
  while amount>0 do local c=math.min(amount,gap) buffer.copy(o,j,o,j-gap,c) j+=c gap+=c amount-=c end
 end
 assert(j==len)
 return o
end
local function chunks(o,call)
 local b=ser:SerializeInstancesAsync(if typeof(o)=='table' then o else {o})
 local i=32
 while i<buffer.len(b) do
  local n,len=u32(b,i+4),u32(b,i+8)
  local k=read(b,i,4)
  if k=="SSTR" or k=="PROP" then
   if call(k,chunk(b,i+16,n,len)) then return end
  end
  i+=16+(n>0 and n or len)
 end
end
local function hx(b,start,n)
 local a={} for j=start,math.min(start+n,buffer.len(b))-1 do table.insert(a,string.format("%02x",u8(b,j))) end return table.concat(a)
end
local function rebuild(p)
 local c=p:Clone() c:ClearAllChildren()
 local r=geom:SubtractAsync(c,{},{SplitApart=false,CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Precise})
 c:Destroy()
 assert(#r==1)
 return r[1]
end
local function meshBuffer(o)
 local result
 chunks(o,function(k,b)
 if k=="SSTR" then
 local i=8
 for x=1,u32(b,4) do local n=u32(b,i+16) i+=20
 if n>=23 and read(b,i+14,9)=="SolidMesh" then result=buffer.create(n-14) buffer.copy(result,0,b,i+14,n-14) return true end
 i+=n end return true end end)
 return result
end
local function parse(b)
 local off=13
 local function values(dim)
  local count=u32(b,off) assert(u32(b,off+4)==0 and count<=200000)
  local a=table.create(count)
  off+=8
  for i=1,count do
   a[i]=Vector3.new(f32(b,off),f32(b,off+4),dim==3 and f32(b,off+8) or 0)
   off+=4*dim
  end
  return a
 end
 local function indices(maximum)
  local n=u32(b,off) off+=8
  assert(n<=60000,"too many indices "..n)
  local a=table.create(n)
  local index=0
  for i=1,n do
   local v=u8(b,off) off+=1
   if v>=128 then
    v=(v-128)*65536+u8(b,off)*256+u8(b,off+1) off+=2
    if v>=4194304 then v-=8388608 end
   elseif v>=64 then v-=128 end
   index+=v
   assert(index>=0 and index<maximum,("bad index %d/%d at %d (%d/%d)"):format(index,maximum,off,i,n))
   a[i]=index+1
  end
  return a
 end
 local pos,normal,uv,color=values(3),values(3),values(2),values(3)
 local ip,inn,iuv,ic=indices(#pos),indices(#normal),indices(#uv),indices(#color)
 assert(#ip%3==0 and #ip==#inn and #ic==#ip and #iuv==0 and off==buffer.len(b),"incomplete: "..table.concat({#ip,#inn,#iuv,#ic,off,buffer.len(b)},","))
 return {pos=pos,norm=normal,col=color,faces=ip,norms=inn,colors=ic}
end
-- Work only on stripped, disposable copies. File content keys let identical parts share a geometry read.
local function unionIds(list)
 local clones={}
 for i,p in list do
  local c=p:Clone() c:ClearAllChildren() c.Name=tostring(i)
  table.insert(clones,c)
 end
 local map,keys={},{}
 chunks(clones,function(k,b)
  if k~="PROP" then return end
  local n=u32(b,4) local label=read(b,8,n) local i=9+n
  if label=="Name" then
   for j=1,#list do local n=u32(b,i) i+=4 map[j]=tonumber(read(b,i,n)) i+=n end
  elseif label=="Content" then
   local c=#list
   local u=i+4*c
   local left=u32(b,u) u+=4
   for j=1,c do
    local typ=u8(b,i+3*c+j-1)
    if typ==2 then
     local sz=u32(b,u) u+=4
     keys[j]=read(b,u,sz) u+=sz left-=1
    else assert(typ==0,"unsupported union reference") end
   end
   assert(left==0 and u32(b,u)==0)
  end
 end)
 for _,c in clones do c:Destroy() end
 local ans={}
 assert(#map==#list)
 for j,index in map do ans[list[index]]=keys[j] or false end
 return ans
end
