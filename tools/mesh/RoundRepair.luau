-- The effective size of a bare Part can be smaller than Size on a legacy
-- cylinder or ball. A SpecialMesh still uses its own scale and offset.
local function effectiveSize(p)
 if p.ClassName=="Part" and (p.Shape==Enum.PartType.Cylinder or p.Shape==Enum.PartType.Ball) and not p:FindFirstChildWhichIsA("DataModelMesh") then
  return p.ExtentsSize
 end
 return p.Size
end
local function roundJob(j)
 local nextList={}
 local total,edits,peak=0,0,0
 for _,item in j.list do
  local c=table.clone(item)
  if c.kind=="Cylinder" or c.kind=="Ball" or c.kind=="Rivet" then
   local s=effectiveSize(c.p)
   local diff=(c.p.Size-s).Magnitude
   if diff>.0005 and (s-c.size).Magnitude>.0005 then
    assert((c.p.Size-c.size).Magnitude<.0001)
    peak=math.max(peak,diff)
    c.size=s
    c.n=#primitive(c.kind,c.size).faces/3
    edits+=1
   end
  end
  total+=c.n table.insert(nextList,c)
 end
 if edits==0 then return end
 local x=table.clone(j)
 x.list=nextList x.triangles=total
 return x,edits,peak
end
-- Identify affected source cylinders by comparing to the archived instances.
local function affectedParts()
 local choices,seen={},{}
 local total={groups=0,models=0,eligible=0,confirmed=0,queued=0,parts=0,known=0,absent=0,physical=0}
 local sources={}
 for _,e in session.catalog do
  if not session.done[e.id] then continue end
  local b=session.referenceContext.byId[e.id]
  local sets,prior={},{}
  local function key(p) return p.Parent.Name.."|"..p.Name.."|"..tostring(p.CFrame).."|"..tostring(p.Size) end
  local items={}
  for _,p in e.model:GetDescendants() do
   if p.ClassName=="Part" then
    local k=key(p)
    prior[k]=(prior[k] or 0)+1
   elseif p.ClassName=="MeshPart" and p:GetAttribute("RailMeshFaces") then
    local id=p.MeshId:match("%d+")
    local c=choices[id] or {records={},id=id,affected=0}
    choices[id]=c
    table.insert(c.records,{e.id,p})
    table.insert(items,{p,c})
   end
  end
  local count=0
  for _,g in b.groups do for _,p in g.parts do
   if p.ClassName~="Part" or p.Transparency~=0 or p.CanCollide or not p.Anchored then continue end
   local d=(p.Size-effectiveSize(p)).Magnitude
   if d<=.0005 then continue end
   local k=key(p)
   if (prior[k] or 0)>0 then prior[k]-=1 continue end
   local item=isCandidate(p,b)
   if not item then total.absent+=1 continue end
   local s=sets[p.Parent.Name] or {} sets[p.Parent.Name]=s
   table.insert(s,p) count+=1
  end end
  if count==0 then continue end
  total.parts+=count total.models+=1
  sources[e.id]=sets
  for _,r in items do
   local p,c=r[1],r[2] local s=sets[p.Parent.Name]
   if not s then continue end
   local h=p.ExtentsSize*.5+Vector3.one*.019
   for _,a in s do
    if a.Material~=p.Material then continue end
    local u=p.ExtentsCFrame:PointToObjectSpace(a.Position):Abs()
    if u.X>h.X or u.Y>h.Y or u.Z>h.Z then continue end
    c.affected+=1
   end
  end
  task.wait()
 end
 local refined={}
 for _,j in session.refinedPlan.unique do refined[j.key]=j end
 local ledger={}
 for _,v in w.UploadRecords:GetChildren() do local r=json:JSONDecode(v.Value) if r.id then ledger[r.id]=r end end
 local list={}
 for id,c in choices do
  local rec=ledger[id]
  local j=refined[rec.key] or session.mapped[rec.key]
  total.groups+=1
  if j then
   total.known+=1
   local t,n,peak=roundJob(j)
   if t then c.source=j c.peak=peak c.changed=n total.confirmed+=1 end
  elseif c.affected>0 then
   assert(rec and session.pastMeshes[id],rec.name)
   total.queued+=1 table.insert(list,id)
  end
 end
 table.sort(list)
 session.roundStudy={choices=choices,sources=sources,ledger=ledger,queue=list,totals=total}
 return json:JSONEncode(total)
end
-- Confirm the source pieces and local placement of an installed visual against
-- both the reference archive and the reloaded approved group mesh.
local function mapRoundSource(id,ordinal,epsilon,points)
 local entry=session.roundStudy.choices[id].records[ordinal]
 local root,p=entry[1],entry[2]
 local e=session.referenceContext.byId[root]
 local data=session.roundStudy.ledger[id]
 assert(points)
 local info=session.pastMeshes[id]
 local offset=Vector3.new(table.unpack(data.offset))
 local frame=p.CFrame
 local step=epsilon*2.3
 local cube={}
 local function address(v)
  return math.floor(v.X/step)+math.floor(v.Y/step)*65536+math.floor(v.Z/step)*4294967296
 end
 local deltas={}
 for x=-1,1 do for y=-1,1 do for z=-1,1 do
  table.insert(deltas,x+65536*y+4294967296*z)
 end end end
 for _,v in points do
  local k=address(v) local bucket=cube[k] or {} cube[k]=bucket
  table.insert(bucket,v)
 end
 local function near(q)
  local key=address(q)
  local closest=math.huge
  for _,d in deltas do
   local entries=cube[key+d]
   if not entries then continue end
   for _,v in entries do closest=math.min(closest,(v-q).Magnitude) end
   if closest<.00001 then break end
  end
  return closest
 end
 local list={}
 local worst,count,tri,missing=0,0,0,0
 local possible,group,maybe={},nil,{}
 local vertices=0
 for _,g in e.groups do
  if g.group.Name~=p.Parent.Name then continue end
  for i,candidate in g.parts do
   if candidate.Material~=p.Material or candidate.Transparency>0 then continue end
   local cf=frame:ToObjectSpace(candidate.CFrame)
   local v=cf.Position-offset local radius=candidate.Size.Magnitude*.51
   if math.abs(v.X)-radius>p.Size.X*.5 or math.abs(v.Y)-radius>p.Size.Y*.5 or math.abs(v.Z)-radius>p.Size.Z*.5 then continue end
   local item=isCandidate(candidate,e)
   if not item then
    local k=session.csg.ids[candidate]
    if k and (not session.csg.cache[k] or not session.csg.cache[k].tris) and not session.csg.failed[k] then missing+=1 end
    continue
   end
   item.order=i
   local shape=if item.record then getSurface(item.record) else primitive(item.kind,item.size)
   local scale=if item.record then item.size/item.record.size else Vector3.one
   local transform=frame:ToObjectSpace(item.cf)
   local err,num,miss=0,0,0
   local seen={}
   for _,idx in shape.faces do
    if seen[idx] then continue end
    seen[idx]=true
    local d=near(transform*(shape.pos[idx]*scale))
    num+=1
    if d>epsilon then miss+=1 end
    err=math.max(err,d)
    if miss>=4 and miss==num then break end
   end
   if miss==0 then
    group=group or g
    worst=math.max(worst,err)
    vertices+=num tri+=item.n
    table.insert(list,item)
   elseif num>miss and num>8 and miss/num<.35 and #maybe<6 then
    table.insert(maybe,{item.id or item.kind,num,miss,item.n})
   end
  end
 end
 local row={asset=id,model=root,name=data.name,tri=tri,count=#list,vertices=vertices,requested=data.parts,faces=data.triangles,actual=data.vertices,renderVertices=#points,unresolved=missing,error=worst,partial=maybe}
 local c=session.roundStudy.choices[id]
 if not c.best or math.abs(tri-data.triangles)+math.abs(vertices-data.vertices)<c.best.delta then
  c.best={frame=frame,list=list,g=group,e=e,delta=math.abs(tri-data.triangles)+math.abs(vertices-data.vertices),err=worst}
 end
 if tri==data.triangles and #list==data.parts and vertices==data.vertices then
  local j=makeJob(e,group,list,p:HasTag("RailFineDetail"))
  j.key=data.key j.name=data.name j.frame=frame
  j.fingerprint=nil j.tint=if info.colors==0 then p.Color else nil
  j.material=p.Material j.reflectance=p.Reflectance
  j.detail=p:GetAttribute("DetailSize")
  j.uses=#session.roundStudy.choices[id].records
  local c=session.roundStudy.choices[id]
  c.base=j row.confirmed=true
  local x,n,peak=roundJob(j)
  if x then c.source=j c.peak=peak c.changed=n row.changed=n row.peak=peak end
 end
 return row
end
local function readRoundSources(first,last)
 local t=session.roundStudy
 assert(not (t.scan and t.scan.active))
 local state={active=true,first=first,last=last,count=0,matched=0,changes=0,pieces=0,failed=0,start=os.clock(),i=first}
 t.results=t.results or {} t.scan=state
 local function process(id)
  local ready=session.pastMeshes[id]
  local row
  local raw=game.AssetService:CreateEditableMeshAsync(Content.fromUri("rbxassetid://"..id))
  local vertices=raw:GetVertices()
  local points=table.create(#vertices)
  for k,v in vertices do points[k]=raw:GetPosition(v) end
  raw:Destroy()
  local c=t.choices[id]
  for i,entry in c.records do
   if i>4 then break end
   row=mapRoundSource(id,i,(i==1 and .006 or .018),points)
   if row.confirmed then break end
  end
  return row
 end
 task.spawn(function()
  for i=first,last do
   if state.stop then break end
   state.i=i
   local id=t.queue[i]
   local ok,row=pcall(process,id)
   if ok then
    t.results[id]=row
    if row.confirmed then state.matched+=1 end
    if row.changed then state.changes+=1 state.pieces+=row.changed end
   else state.failed+=1 state.error=tostring(row) t.results[id]={asset=id,err=tostring(row)} end
   state.count+=1
   task.wait(.04)
  end
  state.active=false state.seconds=os.clock()-state.start
 end)
 return last-first+1
end
-- Only a complete set of oriented triangles matching a source primitive
-- authorizes a change to a previously uploaded, split-vertex surface.
local function faceMatcher(mesh)
 local positions,box,claimed={},{},{}
 local step=.04
 local function key(p)
  return math.floor(p.X/step)+math.floor(p.Y/step)*131072+math.floor(p.Z/step)*17179869184
 end
 local around={}
 for x=-1,1 do for y=-1,1 do for z=-1,1 do
  table.insert(around,x+y*131072+z*17179869184)
 end end end
 for _,v in mesh:GetVertices() do
  local p=mesh:GetPosition(v)
  positions[v]=p
  local k=key(p)
  local g=box[k] or {}
  box[k]=g g[#g+1]=v
 end
 local faces,ids={},{}
 local function adjacent(v)
  if faces[v] then return faces[v] end
  local out={}
  for _,f in mesh:GetVertexFaces(v) do
   local tri=ids[f] or mesh:GetFaceVertices(f) ids[f]=tri
   for i=1,3 do if tri[i]==v then
    table.insert(out,{f,positions[tri[i%3+1]],positions[tri[(i+1)%3+1]]})
   end end
  end
  faces[v]=out
  return out
 end
 local function match(geom,cf,epsilon)
  local coords={}
  for i,q in geom.pos do coords[i]=cf*q end
  local used,picked={},{}
  local worst=0
  local cached={}
  local function nearby(a)
   local verts=cached[a]
   if verts then return verts end
   local center=key(a)
   verts={}
   for _,d in around do
    local bucket=box[center+d]
    if not bucket then continue end
    for _,v in bucket do
     local errorV=(positions[v]-a).Magnitude
     if errorV<epsilon then table.insert(verts,{v,errorV}) end
    end
   end
   cached[a]=verts
   return verts
  end
  for i=1,#geom.faces,3 do
   local a,b,c=coords[geom.faces[i]],coords[geom.faces[i+1]],coords[geom.faces[i+2]]
   local best,err=nil,epsilon
   for _,pair in nearby(a) do
    if pair[2]>=err then continue end
    for _,tri in adjacent(pair[1]) do
     local f=tri[1]
     if used[f] or claimed[f] then continue end
     local value=math.max(pair[2],(b-tri[2]).Magnitude,(c-tri[3]).Magnitude)
     if value<err then best=f err=value end
    end
   end
   if not best then return nil,#picked end
   worst=math.max(worst,err)
   used[best]=true
   table.insert(picked,best)
  end
  for _,f in picked do claimed[f]=true end
  return picked,worst
 end
 return match
end
local svc=game:GetService("AssetService")
local function readSurface(id)
 local mesh=svc:CreateEditableMeshAsync(Content.fromUri("rbxassetid://"..id),{FixedSize=false})
 assert(mesh,"No free surface memory")
 return mesh
end
local function findRoundParts(id,mesh,ordinal,epsilon)
 local t=session.roundStudy
 local c=t.choices[id]
 local entry=c.records[ordinal] local root,p=entry[1],entry[2]
 local source=t.sources[root] and t.sources[root][p.Parent.Name]
 if not source then return {},0 end
 local h=p.ExtentsSize*.5+Vector3.one*.019
 local matcher=faceMatcher(mesh)
 local out,highest={},0
 local n=0
 for _,q in source do
  if q.Material~=p.Material then continue end
  local pt=p.ExtentsCFrame:PointToObjectSpace(q.Position):Abs()
  if pt.X>h.X or pt.Y>h.Y or pt.Z>h.Z then continue end
  local kind=q.Shape.Name
  if kind=="Ball" and q.Size.Magnitude<.32 then kind="Rivet" end
  local cf=p.CFrame:ToObjectSpace(q.CFrame)
  local raw=primitive(kind,q.Size)
  local picked,err=matcher(raw,cf,epsilon)
  if picked then
   local newSize=effectiveSize(q)
   local new=primitive(kind,newSize)
   local color=mesh:GetFaceColors(picked[1])
   local tint=#color>0 and mesh:GetColor(color[1]):ToHex() or "none"
   if tint~="none" and tint~="FFFFFF" and tint~="ffffff" and string.lower(tint)~=string.lower(q.Color:ToHex()) then
    error("Unexpected source color for "..p.Name.." "..tint.." / "..q.Color:ToHex())
   end
   table.insert(out,{p=q,kind=kind,cf=cf,old=q.Size,new=newSize,n=#picked,tri=#new.faces/3,tint=tint,picked=picked})
   n+=#picked highest=math.max(err,highest)
  end
 end
 return out,highest
end
local function matchStudy(id)
 local mesh=readSurface(id)
 local t=session.roundStudy local c=t.choices[id]
 local function build()
  assert(#mesh:GetFaces()==t.ledger[id].triangles)
  local best,worst,bestRoot=nil,math.huge,nil
  for k,r in c.records do
   local list,err=findRoundParts(id,mesh,k,.0165)
   if not best or #list>#best or (#list==#best and err<worst) then best=list worst=err bestRoot=r[1] end
   if #list>0 and err<.0004 then break end
   if k>=4 then break end
  end
  local peak,delta=0,0
  for _,q in best do
   q.picked=nil
   peak=math.max(peak,(q.new-q.old).Magnitude)
   delta+=q.tri-q.n
  end
  c.matched=best c.ordinal=bestRoot c.worst=worst
  c.direct={id=id,name=t.ledger[id].name,matched=#best,origin=bestRoot,peak=peak,delta=delta,err=worst,expected=c.changed,total=#c.records}
  return c.direct
 end
 local ok,result=pcall(build)
 mesh:Destroy()
 if not ok then error(result) end
 return result
end
local function beginMatch(ids)
 local t=session.roundStudy
 assert(not (t.direct and t.direct.active))
 local state={active=true,done=0,errors={},targets=#ids,matched=0,count=0,since=os.clock(),occurrences=0}
 t.direct=state
 task.spawn(function()
  for _,id in ids do
   if state.stop then break end
   local ok,r=pcall(matchStudy,id)
   if not ok then table.insert(state.errors,{id,tostring(r)})
   elseif r.matched>0 then
    state.matched+=1 state.count+=r.matched state.occurrences+=r.matched*r.total
   end
   state.done+=1
   task.wait(.06)
  end
  state.active=false state.seconds=os.clock()-state.since
 end)
 return #ids
end
-- Keep every other face on the approved mesh unchanged. Rebuild only fully
-- matched round primitives, using their original face colors and local axes.
local buildWhole=generate
local function rebuildRound(job)
 local rec=job.receipt
 assert(rec.group==445190 and #job.patches>0 and job.direct)
 local content=Content.fromUri("rbxassetid://"..rec.id)
 local mesh=assert(assets:CreateEditableMeshAsync(content,{FixedSize=false}),"Unable to read active group mesh")
 local function process()
  local bounds=Vector3.new(table.unpack(rec.size))
  assert(#mesh:GetFaces()==rec.triangles and (mesh:GetSize()-bounds).Magnitude<.018)
  local function palette()
   local set={}
   for _,k in mesh:GetColors() do set[mesh:GetColor(k):ToHex()]=true end
   return set
  end
  local old=palette()
  local xp=faceMatcher(mesh)
  local fixes={}
  local total=rec.triangles
  for _,q in job.patches do
   local faces,err=xp(primitive(q.kind,q.old),q.cf,.0165)
   assert(faces and #faces==q.n and err<.0165,"Cannot repeat round face match")
   local c=mesh:GetFaceColors(faces[1])[1]
   for _,f in faces do
    local colors=mesh:GetFaceColors(f)
    for _,k in colors do
     assert(c and mesh:GetColor(k):ToHex()==q.tint and mesh:GetColorAlpha(k)==1,"Multi-colored primitive")
    end
   end
   table.insert(fixes,{q,faces,c})
   total+=q.tri-q.n
  end
  assert(total==job.triangles and total<=15800)
  for _,operation in fixes do
   local q,faces,c=operation[1],operation[2],operation[3]
   for _,f in faces do mesh:RemoveFace(f) end
   local geom=primitive(q.kind,q.new)
   local v={}
   for i,x in geom.pos do v[i]=mesh:AddVertex(q.cf*x) end
   local lut={}
   local function norm(i)
    local u=geom.norm[i]
    local k=lut[u]
    if not k then k=mesh:AddNormal(q.cf:VectorToWorldSpace(u).Unit) lut[u]=k end
    return k
   end
   for i=1,#geom.faces,3 do
    local face=mesh:AddTriangle(v[geom.faces[i]],v[geom.faces[i+1]],v[geom.faces[i+2]])
    mesh:SetFaceNormals(face,{norm(i),norm(i+1),norm(i+2)})
    if c then mesh:SetFaceColors(face,{c,c,c}) end
   end
  end
  mesh:RemoveUnused()
  local new=palette()
  for k in old do assert(new[k],"Lost surface color") end
  for k in new do assert(old[k],"Unexpected color") end
  job.expected=new
  assert(#mesh:GetFaces()==job.triangles)
  local lo=Vector3.one*math.huge local hi=-lo
  for _,v in mesh:GetVertices() do local x=mesh:GetPosition(v) lo=lo:Min(x) hi=hi:Max(x) end
  assert(((hi-lo)-mesh:GetSize()).Magnitude<.018 and ((hi+lo)*.5-mesh:GetCenter()).Magnitude<.02)
  local expanded=(mesh:GetSize()-bounds):Max(Vector3.zero)
  assert(expanded.Magnitude<.045,"Unexpected increase in bounds "..expanded.Magnitude)
  return lo,hi
 end
 local ok,lo,hi=pcall(process)
 if not ok then mesh:Destroy() error(lo) end
 return mesh,lo,hi
end
local function generate(job)
 if job.direct then return rebuildRound(job) end
 return buildWhole(job)
end
local function prepareRoundJobs()
 local t=session.roundStudy
 assert(not t.direct.active and not t.scan.active and #t.direct.errors==0 and not (session.roundDelivery and session.roundDelivery.running))
 local pending=session.pendingPlan
 local receipt,byKey,seen={},{},{}
 for _,v in w.UploadRecords:GetChildren() do
  local r=json:JSONDecode(v.Value)
  if r.id then receipt[r.id]=r byKey[r.key]=r seen[r.name]=r.key end
 end
 local plan={unique={},keys={},old={},dropped=0,affected=0,used=0}
 local summary={jobs=0,full=0,selective=0,confirmed=0,before=0,after=0,instances=0,errors={},biggest=0,previous=0,queued=0}
 local function add(id,base,patches,delta,count,largest,instances)
  local old=receipt[id]
  assert(old and old.group==445190 and count>0)
  local found=plan.old[id]
  if found then
   assert(found.triangles==old.triangles+delta and found.changes==count)
   found.uses+=instances
   return
  end
  local j
  if base then
   local altered,n=roundJob(base)
   assert(altered and n==count and #altered.list==old.parts and altered.triangles==old.triangles+delta,"Different rounded signature "..old.name)
   j=altered
   summary.full+=1
  else
   j={direct=true,patches=patches,sourceParts=old.parts,triangles=old.triangles+delta}
   summary.selective+=1
  end
  local version=tonumber(old.name:match(" V(%d+)$")) or 1
  local stem=old.name:gsub(" V%d+$","")
  local label
  repeat version+=1 label=stem.." V"..version until not seen[label]
  assert(#label<=50 and label:match("^Strasburg Railroad [A-Za-z0-9 ]+$"),label)
  j.key=old.key.."-round"
  j.receipt=old j.name=label j.uses=instances j.changes=count j.discrepancy=largest
  j.description="Strasburg Railroad rolling stock for The Last Spike. "..stem:sub(20).." with original round fittings and trim."
  assert(j.triangles<=15800 and not plan.old[id] and not plan.keys[j.key])
  seen[label]=j.key plan.old[id]=j plan.keys[j.key]=j
  table.insert(plan.unique,j)
 end
 for id,c in t.choices do
  if c.source then
   local job,n,d=roundJob(c.source)
   if c.direct and (c.direct.matched~=n or c.direct.delta~=job.triangles-c.source.triangles) then
    table.insert(summary.errors,{id,c.source.name,n,c.direct.matched,c.direct.delta,job.triangles-c.source.triangles})
   end
   add(id,c.source,nil,job.triangles-c.source.triangles,n,d,#c.records)
   summary.confirmed+=1
  elseif c.direct and c.direct.matched>0 then
   add(id,nil,c.matched,c.direct.delta,c.direct.matched,c.direct.peak,#c.records)
  elseif c.affected>0 then assert(c.direct,id) end
 end
 for _,v in session.roundPending.past do
  local j=pending.unique[v[1]] local ref=assert(byKey[j.key])
  local shape,n,d=roundJob(j)
  add(ref.id,j,nil,shape.triangles-j.triangles,n,d,j.uses)
 end
 table.sort(plan.unique,function(a,b)
  if a.receipt.id=="71766442820179" or b.receipt.id=="71766442820179" then return a.receipt.id~=b.receipt.id and a.receipt.id=="71766442820179" end
  return a.name<b.name
 end)
 for i,j in plan.unique do
  j.asset=i
  summary.jobs+=1 summary.before+=j.receipt.triangles*j.uses summary.after+=j.triangles*j.uses
  summary.instances+=j.uses summary.biggest=math.max(summary.biggest,j.triangles)
  summary.previous+=j.changes*(t.choices[j.receipt.id] and #t.choices[j.receipt.id].records or 0)
  summary.queued+=j.changes*j.uses
 end
 session.roundPlan=plan
 return json:JSONEncode(summary)
end
local function validateRounded(indices)
 local plan=session.roundPlan
 assert(not plan.test or not plan.test.active)
 local state={active=true,done=0,errors={},total=#indices,since=os.clock(),worst=0,max=0}
 plan.test=state
 local function trial(j)
  local m,lo,hi=generate(j)
  local n,v=#m:GetFaces(),#m:GetVertices()
  local size=m:GetSize()
  local palette={}
  for _,x in m:GetColors() do palette[m:GetColor(x):ToHex()]=true end
  m:Destroy()
  local old=j.receipt
  local growth=(size-Vector3.new(table.unpack(old.size))):Max(Vector3.zero).Magnitude
  state.worst=math.max(state.worst,growth)
  assert(growth<.045 and n==j.triangles and n<=15800 and v<60000 and (size-(hi-lo)).Magnitude<.018,"Invalid revision size or faces "..growth)
  local count=0 for _ in palette do count+=1 end
  j.preflight={vertices=v,colors=count,faces=n,lo=lo,hi=hi}
  state.max=math.max(state.max,n)
 end
 task.spawn(function()
  for _,i in indices do
   local j=plan.unique[i]
   local ok,err=pcall(trial,j)
   if not ok then table.insert(state.errors,{i,j.name,tostring(err)}) end
   state.done+=1 task.wait(.03)
  end
  state.active=false state.seconds=os.clock()-state.since
 end)
 return #indices
end
local function replaceRoundSet(indices,apply)
 local committed=session.roundInstalled or {}
 local templates=session.pendingPlan
 local parts,updates,rework,receipts={},{},{},{}
 local counts={}
 for k,v in session.revisionCounts do counts[k]=table.clone(v) end
 local result={jobs=0,replaced=0,pending=0,removedTriangles=0,corrected=0,changes={}}
 local seen={}
 for _,i in indices do
  local j=assert(session.roundPlan.unique[i])
  local old=j.receipt
  assert(not committed[old.id] and not seen[old.id],"Repeated round fitting")
  seen[old.id]=true
  local new=assert(session.verified[j.key],"Awaiting verified mesh")
  local a=assert(session.approved[new.id])
  assert(a.name==j.name and a.group==445190 and a.moderation=="Approved" and a.state=="Active")
  local newReceipt=json:JSONDecode(w.UploadRecords[j.key].Value)
  assert(new.id==newReceipt.id and new.faces==j.triangles and newReceipt.parts==old.parts)
  local change={oldId=old.id,newId=new.id,oldFaces=old.triangles,newFaces=j.triangles,
   placements=j.uses,changed=j.changes,oldName=old.name,newName=j.name}
  receipts[old.id]=change
  table.insert(result.changes,change)
  result.jobs+=1 result.corrected+=j.changes*j.uses
  result.removedTriangles+=(old.triangles-j.triangles)*j.uses
  local live=session.roundStudy.choices[old.id]
  local n=0
  if live then
   for _,target in live.records do
    local id,p=target[1],target[2]
    assert(p:IsDescendantOf(session.byId[id].model) and p.MeshId:match("%d+")==old.id and p:GetAttribute("RailMeshParts")==old.parts)
    assert(p.Anchored and p.Massless and not p.CanCollide and not p.CanTouch and not p.CanQuery and #p:GetChildren()==0)
    local count=counts[id] or {extra=0,delta=0}
    counts[id]=count count.delta+=j.triangles-old.triangles
    table.insert(parts,{p=p,snapshot=p:Clone(),ready=new,j=j})
    result.replaced+=1 n+=1
   end
  end
  for _,scheduled in templates.jobs do
   if scheduled.key~=old.key then continue end
   assert(not session.applied[scheduled.entry.id],"Already placed revision")
   local nextJob=assert(roundJob(scheduled))
   assert(nextJob.triangles==j.triangles and #nextJob.list==old.parts,"Shared section mismatch")
   table.insert(updates,{source=scheduled,updated=nextJob,j=j,old=old})
   result.pending+=1 n+=1
  end
  assert(n==j.uses,j.name.." instance count mismatch")
 end
 for id,list in session.replacements do
  local new={}
  for _,dest in list do table.insert(new,receipts[dest] and receipts[dest].newId or dest) end
  rework[id]=new
 end
 for k,v in receipts do if not rework[k] then rework[k]={v.newId} end end
 local function restore(p,prior)
  p:ApplyMesh(prior)
  p.Name=prior.Name p.Size=prior.Size p.CFrame=prior.CFrame
  p:SetAttribute("RailMeshFaces",prior:GetAttribute("RailMeshFaces"))
 end
 local tried=0
 local ok,err=pcall(function()
  for i,r in parts do
   local x,prior,v=r.p,r.snapshot,r.ready
   if not apply then x=prior:Clone() end
   tried=i
   x:ApplyMesh(v.mesh)
   x.Size=v.size x.CFrame=prior.CFrame
   x.Name=r.j.name:sub(20)
   x:SetAttribute("RailMeshFaces",v.faces)
   assert(x.MeshId:match("%d+")==v.id and (x.ExtentsCFrame.Position-prior.CFrame*v.offset).Magnitude<.009,"Mesh center "..x.Name)
   assert(x.Massless and x.Anchored and not x.CanTouch and not x.CanQuery and not x.CanCollide and x.RenderFidelity==Enum.RenderFidelity.Automatic)
   assert(x:GetAttribute("RailMeshParts")==prior:GetAttribute("RailMeshParts") and x.Color==prior.Color and x.Material==prior.Material and x.Reflectance==prior.Reflectance)
   assert(x:HasTag("RailFineDetail")==prior:HasTag("RailFineDetail") and x.CastShadow==prior.CastShadow and x:GetAttribute("DetailSize")==prior:GetAttribute("DetailSize"))
   if not apply then x:Destroy() end
  end
 end)
 if not ok and apply then
  for i=1,tried do restore(parts[i].p,parts[i].snapshot) end
 end
 for _,r in parts do r.snapshot:Destroy() end
 assert(ok,err)
 if apply then
  for _,r in updates do
   local job=r.source
   job.name=r.j.name job.key=r.j.key job.list=r.updated.list job.triangles=r.updated.triangles
   job.description=r.j.description
   if templates.keys then templates.keys[r.old.key]=nil templates.keys[job.key]=job.asset end
  end
  for k,v in receipts do committed[k]=v end
  session.roundInstalled=committed
  session.revisionCounts=counts
  session.replacements=rework
 end
 return json:JSONEncode(result)
end
