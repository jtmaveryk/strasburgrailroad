-- Reduce only local edges. Require a closed shared edge, common color,
-- a valid one-ring, and a small point-to-plane error on every incident triangle.
-- The bounding supports are locked at the original extremities.
local function reduce(data,sz)
 local vs,fs,ns,cs=data.pos,data.faces,data.norms,data.colors
 local target=math.clamp(sz.Magnitude*.0035,.004,.025)
 local total=#fs/3
 if total<72 then return data end
 local tol=target
 local removed=0
 local min,max=Vector3.one*math.huge,Vector3.one*-math.huge
 for _,p in vs do min=min:Min(p) max=max:Max(p) end
 local fixed={}
 for _,k in {"X","Y","Z"} do
  local l,h
  for i,v in vs do
   if not l and v[k]==min[k] then l=i end
   if not h and v[k]==max[k] then h=i end
  end
  fixed[l]=true fixed[h]=true
 end
 for pass=1,7 do
  local ring,normals,colors,block={},{},{},table.clone(fixed)
  local function link(a,b,c,t)
   local i=fs[a]
   local e=ring[i] or {} ring[i]=e
   e[#e+1]=fs[b] e[#e+1]=fs[c] e[#e+1]=t
   local color=data.col[cs[a]]
   if colors[i] and (color-colors[i]).Magnitude>.009 then block[i]=true else colors[i]=color end
  end
  for t=1,#fs,3 do
   local a,b,c=vs[fs[t]],vs[fs[t+1]],vs[fs[t+2]]
   local n=(b-a):Cross(c-a)
   if n.Magnitude<1e-8 then block[fs[t]]=true block[fs[t+1]]=true block[fs[t+2]]=true end
   normals[t]=n.Unit
   link(t,t+1,t+2,t) link(t+1,t+2,t,t) link(t+2,t,t+1,t)
  end
  local replace,changed={},0
  local cap=math.min(1.3,math.max(.12,target*40))
  local function legal(i,j,ri,d)
   local paired=0
   local adjacent={}
   for k=1,#ri,3 do
    local a,b,t=ri[k],ri[k+1],ri[k+2]
    local n=normals[t]
    if math.abs(d:Dot(n))>tol then return false end
    adjacent[a]=true
    if a==j or b==j then paired+=1 else
     local c=(vs[a]-vs[j]):Cross(vs[b]-vs[j])
     if c.Magnitude<1e-8 or c.Unit:Dot(n)<.94 then return false end
    end
   end
   if paired~=2 then return false end
   local both=0
   local rj=ring[j]
   for k=1,#rj,3 do if adjacent[rj[k]] then both+=1 end end
   return both==2
  end
  for i,ri in ring do
   if block[i] or #ri<9 or #ri>75 then continue end
   local best,bestLen=nil,cap
   for k=1,#ri,3 do
    local j=ri[k]
    if replace[j] then continue end
    local d=vs[j]-vs[i]
    local len=d.Magnitude
    if len<bestLen and (colors[i]-colors[j]).Magnitude<.009 and legal(i,j,ri,d) then best=j bestLen=len end
   end
   if best then
    replace[i]=best changed+=1
    for k=1,#ri,3 do block[ri[k]]=true block[ri[k+1]]=true end
   end
  end
  if changed==0 then break end
  local f,n,c={},{},{}
  for t=1,#fs,3 do
   local a,b,d=fs[t],fs[t+1],fs[t+2]
   a,b,d=replace[a] or a,replace[b] or b,replace[d] or d
   if a~=b and b~=d and d~=a then
    for j=t,t+2 do
     local source=fs[j] local dest=replace[source] or source
     f[#f+1]=dest c[#c+1]=cs[j]
     local idx=ns[j]
     if dest~=source then
      local high=.92 local base=data.norm[idx]
      local q=ring[dest]
      for k=3,#q,3 do
       local t0=q[k]
       local nd=ns[if fs[t0]==dest then t0 elseif fs[t0+1]==dest then t0+1 else t0+2]
       local dot=data.norm[nd]:Dot(base)
       if dot>high then idx=nd high=dot end
      end
     end
     n[#n+1]=idx
    end
   end
  end
  if #fs-#f~=changed*6 or #f<12 then break end
  fs,ns,cs=f,n,c
  removed+=changed
  if #fs<120 or changed<2 or #fs<total*.42 then break end
 end
 data.faces=fs data.norms=ns data.colors=cs
 return data
end
local function simplifyItem(item)
 local z=reduce(parse(item.b),item.size)
 local size=#z.faces
 local b=buffer.create(size*6)
 for i=1,size do
  buffer.writeu16(b,(i-1)*6,z.faces[i])
  buffer.writeu16(b,(i-1)*6+2,z.norms[i])
  buffer.writeu16(b,(i-1)*6+4,z.colors[i])
 end
 item.simplified=b
 item.tris=size/3
end
local function getSurface(item)
 local z=parse(item.b)
 local b=item.simplified
 if b then
  z.faces,z.norms,z.colors={},{},{}
  for i=1,item.tris*3 do
   z.faces[i]=u16(b,(i-1)*6)
   z.norms[i]=u16(b,(i-1)*6+2)
   z.colors[i]=u16(b,(i-1)*6+4)
  end
 end
 return z
end
local function optimizeSources(from,to)
 local c=session.csg
 local res={done=0,sum=0,after=0,err=0}
 local t=os.clock()
 for i=from,to do
  local id=c.labels[i]
  local item=c.cache[id]
  if item then
   if not item.tris then
    local ok,r=pcall(simplifyItem,item)
    if not ok then res.err+=1 res.problem=tostring(r) end
   end
   res.done+=1 res.sum+=item.n res.after+=item.tris or item.n
  end
  if os.clock()-t>.018 then task.wait() t=os.clock() end
 end
 return res
end
