-- Reduce only local edges. Require a closed shared edge, common color,
-- a valid one-ring, and a small point-to-plane error on every incident triangle.
-- The bounding supports are locked at the original extremities.
local function reduce(data,sz,level)
 local vs,fs,ns,cs=data.pos,data.faces,data.norms,data.colors
 local target=math.clamp(sz.Magnitude*.0035,.004,.025)
 local total=#fs/3
 if total<72 then return data end
 local tol=math.min(target,if level==1 then .012 elseif level==2 then .006 else .003)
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
 for pass=1,if level==3 then 2 else 5 do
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
  local cap=if level==1 then .35 elseif level==2 then .12 else .045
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
     if c.Magnitude<1e-8 or c.Unit:Dot(n)<.98 then return false end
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

local function simplifyItem(item,level)
 local z=reduce(parse(item.b),item.size,level)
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
local function distanceToFace(p,a,b,c)
 local ab,ac,ap=b-a,c-a,p-a
 local d1,d2=ab:Dot(ap),ac:Dot(ap)
 if d1<=0 and d2<=0 then return ap.Magnitude end
 local bp=p-b
 local d3,d4=ab:Dot(bp),ac:Dot(bp)
 if d3>=0 and d4<=d3 then return bp.Magnitude end
 local vc=d1*d4-d3*d2
 if vc<=0 and d1>=0 and d3<=0 and d1>d3 then return (ap-ab*(d1/(d1-d3))).Magnitude end
 local cp=p-c
 local d5,d6=ab:Dot(cp),ac:Dot(cp)
 if d6>=0 and d5<=d6 then return cp.Magnitude end
 local vb=d5*d2-d1*d6
 if vb<=0 and d2>=0 and d6<=0 and d2>d6 then return (ap-ac*(d2/(d2-d6))).Magnitude end
 local va=d3*d6-d5*d4
 if va<=0 and d4>=d3 and d5>=d6 and d4-d3+d5-d6>0 then return (bp-(c-b)*((d4-d3)/(d4-d3+d5-d6))).Magnitude end
 local n=ab:Cross(ac)
 if n.Magnitude<1e-10 then return math.min(ap.Magnitude,bp.Magnitude,cp.Magnitude) end
 return math.abs(n.Unit:Dot(ap))
end
-- Compare removed vertices and modified face centers to nearby triangles.
local function withinTolerance(source,target,epsilon)
 local function makeIndex(t)
  local tris={}
  local v,i=t.pos,t.faces
  for j=1,#i,3 do
   local a,b,c=v[i[j]],v[i[j+1]],v[i[j+2]]
   local lo=a:Min(b):Min(c) local hi=a:Max(b):Max(c)
   table.insert(tris,{a,b,c,lo,hi,(lo+hi)*.5})
  end
  local function tree(tri,level)
   local lo=Vector3.one*math.huge local hi=-lo
   for _,k in tri do lo=lo:Min(k[4]) hi=hi:Max(k[5]) end
   local node={lo=lo-Vector3.one*epsilon,hi=hi+Vector3.one*epsilon}
   if #tri<=9 or level>26 then node.faces=tri return node end
   local r=hi-lo
   local axis=if r.X>=r.Z and r.X>=r.Y then "X" elseif r.Z>=r.Y then "Z" else "Y"
   local middle=(hi[axis]+lo[axis])*.5
   local left,right={},{}
   for _,k in tri do
    table.insert(if k[6][axis]<middle then left else right,k)
   end
   if #left==0 or #right==0 then
    left={} right={}
    for j,k in tri do table.insert(if j<=#tri*.5 then left else right,k) end
   end
   node.a=tree(left,level+1) node.b=tree(right,level+1)
   return node
  end
  return tree(tris,1)
 end
 local function close(node,p)
  if p.X<node.lo.X or p.Y<node.lo.Y or p.Z<node.lo.Z or p.X>node.hi.X or p.Y>node.hi.Y or p.Z>node.hi.Z then return false end
  if not node.faces then return close(node.a,p) or close(node.b,p) end
  for _,tr in node.faces do
   if distanceToFace(p,tr[1],tr[2],tr[3])<=epsilon then return true end
  end
  return false
 end
 local function mark(t)
  local vertex,tri={},{}
  local idx=t.faces
  for j=1,#idx,3 do
   vertex[idx[j]]=true vertex[idx[j+1]]=true vertex[idx[j+2]]=true
   tri[idx[j]*4294967296+idx[j+1]*65536+idx[j+2]]=true
  end
  return vertex,tri
 end
 local _,original=mark(source)
 local verts,changed=mark(target)
 local old,now
 local visits=0
 local t=os.clock()
 local function loop(test,other)
  local pos,fs=test.pos,test.faces
  local used=if test==source then changed else original
  local tree=nil
  for n=1,#fs,3 do
   local i,j,k=fs[n],fs[n+1],fs[n+2]
   if used[i*4294967296+j*65536+k] then continue end
   if not tree then tree=makeIndex(other) end
   if test==source then
    for z=n,n+2 do
     local v=fs[z]
     if not verts[v] then
      verts[v]=true visits+=1
      if not close(tree,pos[v]) then return false,"vertex" end
     end
    end
   end
   visits+=1
   if not close(tree,(pos[i]+pos[j]+pos[k])/3) then return false,if test==source then "source" else "replacement" end
   if n%159==1 and os.clock()-t>.026 then task.wait() t=os.clock() end
  end
  return true
 end
 local good,why=loop(source,target)
 if good then good,why=loop(target,source) end
 return good,why,visits
end
local function beginVerification(ids,epsilon)
 assert(not session.proximity or not session.proximity.active)
 local q={active=true,elapsed=0,n=0,bad={},checked=0,total=#ids}
 session.proximity=q
 task.spawn(function()
  local c=session.csg local t0=os.clock() local t=t0
  for _,i in ids do
   local r=c.cache[c.labels[i]]
   if r and r.simplified and r.n~=r.tris then
    local ok,good,problem,n=pcall(function()
     return withinTolerance(parse(r.b),getSurface(r),epsilon)
    end)
    q.checked+=n or 0
    if not ok or not good then table.insert(q.bad,{i,if ok then problem else tostring(good),r.n,r.tris}) end
   end
   q.n+=1
   q.elapsed=os.clock()-t0
   if os.clock()-t>.014 then task.wait() t=os.clock() end
  end
  q.active=false
 end)
 return "checking surfaces"
end
local function tune(indices,force)
 local s=session.csg
 local old=session.initialSurfaces or {}
 session.initialSurfaces=old
 local state={active=true,start=os.clock(),n=0,total=#indices,changed=0,tris=0,previous=0,original=0,errors={},levels={0,0,0,0}}
 session.tune=state
 local exact={} for _,i in force do exact[i]=true end
 task.spawn(function()
  local t=os.clock()
  local ok,why=pcall(function()
   for _,i in indices do
    local id=s.labels[i]
    local original=assert(s.cache[id])
    if not old[id] then old[id]=original end
    local raw=parse(original.b)
    local choice,used
    for level=1,3 do
     if exact[i] then break end
     local trial=table.clone(original) trial.report=nil
     simplifyItem(trial,level)
     if trial.tris>=original.n or trial.tris>15800 then break end
     if withinTolerance(raw,getSurface(trial),.035) then
      choice=trial used=level break
     end
    end
    if not choice then
     choice=table.clone(original) choice.simplified=nil choice.tris=original.n choice.report=nil used=4
    end
    if choice.tris<=15800 then
     s.cache[id]=choice
     state.changed+=1
     state.previous+=original.tris
     state.tris+=choice.tris
     state.original+=original.n
     state.levels[used]+=1
    else table.insert(state.errors,i) end
    state.n+=1
    if os.clock()-t>.01 then task.wait() t=os.clock() end
   end
  end)
  if not ok then state.error=tostring(why) end
  state.seconds=os.clock()-state.start state.active=false
 end)
 return #indices
end
