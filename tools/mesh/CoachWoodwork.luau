-- Reduce only local edges. Require a closed shared edge, common color,
-- a valid one-ring, and a small point-to-plane error on every incident triangle.
-- The bounding supports are locked at the original extremities.
local function reduce(data,sz,level)
 local vs,fs,ns,cs=data.pos,data.faces,data.norms,data.colors
 local target=math.clamp(sz.Magnitude*.0035,.004,.025)
 local total=#fs/3
 if total<72 then return data end
 local tol=math.min(target,if level==1 then .009 elseif level==2 then .005 else .002)
 local removed=0
 local min,max=Vector3.one*math.huge,Vector3.one*-math.huge
 for _,p in vs do min=min:Min(p) max=max:Max(p) end
 local fixed=table.clone(data.fixed or {})
 for _,k in {"X","Y","Z"} do
  local l,h
  for i,v in vs do
   if not l and v[k]==min[k] then l=i end
   if not h and v[k]==max[k] then h=i end
  end
  fixed[l]=true fixed[h]=true
 end
 for pass=1,5 do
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
  local cap=if level==1 then .31 elseif level==2 then .25 else .11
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
 local src=parse(item.b) src.fixed=item.fixed local z=reduce(src,item.size,level)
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
-- Protect the neighborhood of outliers. Always restart each trial from
-- the original surface, so local approximation errors cannot accumulate.
local function refine(id,level,tolerance)
 local data=session.csg.cache[id]
 local fresh=table.clone(data)
 fresh.fixed={}
 local function single(source)
  local j={frame=CFrame.identity,triangles=source.tris,tint=Color3.new(1,1,1),
   list={{cf=CFrame.identity,kind="Solid",record=source,size=source.size}}}
  return generate(j)
 end
 local before,lo,hi=single(data)
 local function sample(source,target)
  local s=getSurface(source)
  local counterpart=getSurface(if target==before then data else fresh)
  local faces,points=counterpart.faces,counterpart.pos
  local highCount=0
  local unique={} local n,sum,high,count=0,0,0,0
  local function point(v,k)
   local d=unique[v]
   if not d then
    local face,p,uvw=target:FindClosestPointOnSurface(v)
    d=(v-p).Magnitude
    if d>tolerance then
     -- Query long, slender triangles directly if precision is insufficient.
     highCount+=1
     for j=1,#faces,3 do
      local a,b,c=points[faces[j]],points[faces[j+1]],points[faces[j+2]]
      if math.min(a.Z,b.Z,c.Z)<v.Z+d and math.max(a.Z,b.Z,c.Z)>v.Z-d
       and math.min(a.Y,b.Y,c.Y)<v.Y+d and math.max(a.Y,b.Y,c.Y)>v.Y-d then
       d=math.min(d,distanceToFace(v,a,b,c))
      end
     end
     if highCount%25==0 then task.wait() end
    end
    unique[v]=d
    n+=1 sum+=d*d high=math.max(high,d)
   end
   if d>tolerance then
    for j=k,k+2 do
     local i=s.faces[j]
     if not fresh.fixed[i] then fresh.fixed[i]=true count+=1 end
    end
   end
  end
  for k=1,#s.faces,3 do
   local a,b,c=s.pos[s.faces[k]],s.pos[s.faces[k+1]],s.pos[s.faces[k+2]]
   point(a,k) point(b,k) point(c,k) point((a+b)*.5,k) point((b+c)*.5,k) point((c+a)*.5,k) point((a+b+c)/3,k)
   if k%3000==1 then task.wait() end
  end
  return {n=n,rms=math.sqrt(sum/n),max=high,protect=count,crossChecks=highCount}
 end
 local z={}
 local after
 local ok,err=pcall(function()
  for step=1,6 do
   simplifyItem(fresh,level)
   local l,h
   after,l,h=single(fresh)
   local a,b=sample(data,after),sample(fresh,before)
   after:Destroy() after=nil
   local mx=math.max(a.max,b.max)
   z={id=id,level=level,tries=step,before=data.tris,after=fresh.tris,maxDimensionError=math.max((lo-l).Magnitude,(hi-h).Magnitude),forward=a,reverse=b,peak=mx}
   if mx<=tolerance then
    z.valid=withinTolerance(parse(data.b),getSurface(fresh),tolerance+.0002)
    break
   end
   if a.protect+b.protect==0 then
    local fixed=table.clone(fresh.fixed)
    local t=parse(data.b)
    for i=1,#t.faces,3 do
     local x,y,v=t.faces[i],t.faces[i+1],t.faces[i+2]
     if fixed[x] or fixed[y] or fixed[v] then fresh.fixed[x]=true fresh.fixed[y]=true fresh.fixed[v]=true end
    end
   end
  end
 end)
 before:Destroy() if after then after:Destroy() end
 assert(ok,tostring(err))
 if z.valid then
  session.coachTrials=session.coachTrials or {}
  session.coachTrials[id.."/"..level]={detail=fresh,checks=z}
 end
 return z
end
local function panelJobs()
 assert(not session.panelsInstalled)
 local plan={jobs={},unique={},keys={},entries={}}
 local report={jobs={},total=0,faces=0,prior=0,usage=0,vertices=0,peakFit=0,checks={}}
 local function register(j,wood)
  assert(j.triangles<=15800 and j.remove==#j.list and j.solids==j.remove and j.tint)
  local found
  for _,other in plan.unique do
   if j.fingerprint==other.fingerprint and fit(j,other) then found=other break end
  end
  if not found then
   found=j
   local i=#plan.unique+1
   j.uses=0 j.asset=i
   j.key="strasburg-coach-details-6105-"..i
   j.name=if wood then "Strasburg Railroad Coach Woodwork "..i else "Strasburg Railroad Coach Underframe"
   j.description=if wood then "Woodwork detail for historic passenger cars at Strasburg Railroad, The Last Spike." else "Metal underframe detail for historic passenger cars at Strasburg Railroad, The Last Spike."
   local mesh,lo,hi=generate(j)
   local vertices=#mesh:GetVertices()
   assert(#mesh:GetFaces()==j.triangles and vertices<=60000 and (mesh:GetSize()-(hi-lo)).Magnitude<.018)
   mesh:Destroy()
   table.insert(plan.unique,j) plan.keys[j.key]=i
   table.insert(report.jobs,{name=j.name,faces=j.triangles,count=#j.list,vertices=vertices,first=j.entry.id})
   report.vertices+=vertices
  end
  found.uses+=1
  j.asset=found.asset j.key=found.key j.name=found.name
  report.jobs[found.asset].uses=found.uses
  report.peakFit=math.max(report.peakFit,j.fitError or 0)
  report.usage+=1 report.total+=#j.list report.prior+=j.before report.faces+=j.triangles
  table.insert(plan.jobs,j)
  if not plan.entries[j.entry.id] then plan.entries[j.entry.id]={} end
  table.insert(plan.entries[j.entry.id],j)
 end
 local woods,metal="17365233853","17440611832"
 for _,id in {woods,metal} do
  local checks=session.coachTrials[id.."/1"].checks
  assert(checks.valid and checks.peak<.0161 and checks.maxDimensionError==0)
  table.insert(report.checks,checks)
 end
 for _,e in session.catalog do
  if not session.applied[e.id] then continue end
  for _,g in e.groups do
   local parts={[woods]={},[metal]={}}
   for index,p in g.parts do
    local id=session.csg.ids[p]
    if not parts[id] or not p.Parent or p.Transparency~=0 then continue end
    local item=assert(isCandidate(p,e))
    local replacement=session.coachTrials[id.."/1"].detail
    assert(item.id==id and item.color and not item.keep and p.Massless and p.UsePartColor and
     p.Anchored and not p.CanCollide and p.Parent==g.group and not e.secure[p] and g.h~=p and #p:GetChildren()==0 and
     not p:HasTag("RailFineDetail") and (replacement.size-p.Size).Magnitude<.001)
    item.order=index item.record=replacement item.n=replacement.tris
    table.insert(parts[id],item)
   end
   for _,id in {woods,metal} do
    local found=parts[id]
    if #found==0 then continue end
    local batches={}
    partition(found,found[1].cf,batches,15800)
    for _,batch in batches do register(makeJob(e,g,batch,false),id==woods) end
   end
  end
 end
 assert(report.total==150)
 session.coachPlan=plan
 return json:JSONEncode(report)
end
local function nameCoach(names)
 local plan=session.coachPlan
 assert(#names==#plan.unique)
 local taken={}
 for _,v in w.UploadRecords:GetChildren() do local row=json:JSONDecode(v.Value) taken[row.name]=row.key end
 for i,j in plan.unique do
  local n=names[i]
  assert(n:match("^Strasburg Railroad ") and #n<=50 and (not taken[n] or taken[n]==j.key),n)
  taken[n]=j.key
 end
 for _,j in plan.jobs do j.name=names[j.asset] end
 return #plan.unique
end
-- Extend completed coach jobs with massless fittings. Only commit after
-- every group receipt, protected reference and original ledger checks out.
local function installPanelJobs(commit)
 assert(not session.panelsInstalled)
 local rows,staged,stats={},{},{before=0,after=0,take=0,placed=0,models=0,oldFaces=0,newFaces=0}
 for id,jobs in session.coachPlan.entries do
  local e=assert(session.byId[id]) local ops=assert(session.applied[id])
  assert(ops.entry==e and e.model:GetAttribute("RailMeshVersion")==1)
  local seen={} local prior=auditSwap(ops)
  for _,j in jobs do
   local v=assert(session.verified[j.key]) local a=assert(session.approved[v.id])
   assert(a.name==j.name and a.group==445190 and a.moderation=="Approved" and a.state=="Active")
   for _,r in j.list do
    assert(not seen[r.p] and r.p.Parent and r.p.Massless and not r.p.CanCollide and #r.p:GetChildren()==0)
    seen[r.p]=true
   end
  end
  local copy=table.clone(e) copy.jobs=jobs
  local patch=prepareSwap(copy)
  assert(#patch.add==#jobs and #patch.hide==0 and patch.mass==0 and #patch.take==patch.solids)
  local merged=table.clone(ops)
  merged.add=table.clone(ops.add) merged.take=table.clone(ops.take)
  for _,x in patch.add do table.insert(merged.add,x) end
  for _,x in patch.take do table.insert(merged.take,x) end
  merged.solids+=patch.solids merged.old+=patch.old merged.tris+=patch.tris
  local list=table.clone(e.jobs)
  for _,j in jobs do table.insert(list,j) end
  table.insert(staged,{id=id,patch=patch,merged=merged,e=e,list=list,prior=prior})
  local left=prior.parts+#patch.add-#patch.take
  stats.before+=prior.parts stats.after+=left stats.take+=#patch.take stats.placed+=#patch.add stats.models+=1
  stats.oldFaces+=patch.old stats.newFaces+=patch.tris
  table.insert(rows,{id=id,before=prior.parts,after=left,oldFaces=patch.old,newFaces=patch.tris,parts=#patch.take,meshes=#patch.add})
 end
 assert(stats.take==150 and stats.placed==23 and stats.oldFaces==702150 and stats.newFaces==276320)
 if commit then
  local ok,err=pcall(function()
   for _,x in staged do
    for _,r in x.patch.add do r[1].Parent=r[2] end
    for _,r in x.patch.take do r[1].Parent=nil end
    local check=auditSwap(x.merged)
    for _,k in {"hinges","seats","welds","proxy","mass"} do assert(check[k]==x.prior[k]) end
    assert(check.parts==x.prior.parts+#x.patch.add-#x.patch.take and check.unions==x.prior.unions-x.patch.solids)
   end
  end)
  if not ok then
   for _,x in staged do
    for _,pair in x.patch.take do pair[1].Parent=pair[2] end
    for _,pair in x.patch.add do pair[1]:Destroy() end
   end
   error(err)
  end
  for _,x in staged do
   x.e.jobs=x.list session.locked[x.id]=x.list session.applied[x.id]=x.merged
  end
  session.panelsInstalled=true
 else
  for _,x in staged do for _,pair in x.patch.add do pair[1]:Destroy() end end
 end
 table.sort(rows,function(a,b) return a.id<b.id end)
 return json:JSONEncode({stats=stats,rows=rows,commit=commit})
end
