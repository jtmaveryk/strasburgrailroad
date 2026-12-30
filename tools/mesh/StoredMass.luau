-- Original archived, fully anchored coach variants have no active rig.
-- Conserve their removed first moments per parent even if later re-rigged.
local function restoreStoredMass(apply)
 assert(not session.storageWeights)
 local ids={"stock-008","stock-010","stock-012","stock-015","stock-046"}
 local pending,log={},{}
 for _,id in ids do
  local ops=session.applied[id]
  local e=ops.entry
  assert(not e.model:GetAttribute("StockBuild") and not e.meta)
  for _,p in e.model:GetDescendants() do
   if p:IsA("BasePart") then assert(p.Anchored) end
   if p:IsA("BaseScript") and p.Enabled then assert(not p.Name:lower():find("weld")) end
  end
  local byParent={}
  for _,j in e.jobs do
   if j.g.h then continue end
   for _,item in j.list do
    local p=item.p
    if item.keep or p.Massless then continue end
    assert(not p.Parent)
    if not byParent[j.g.group] then byParent[j.g.group]={} end
    table.insert(byParent[j.g.group],p)
   end
  end
  local stored=table.clone(ops)
  stored.add=table.clone(ops.add)
  local a=auditSwap(ops)
  local rec={id=id,before=ops.pre.mass,without=a.mass,proxies={},after=a.mass}
  for parent,list in byParent do
   assert(parent==e.model or parent:IsDescendantOf(e.model))
   local frame=e.model:GetPivot()
   local p,drift,mass=parkMass(nil,list,frame)
   assert(p and p.Anchored and p.Transparency==1 and not p.CanCollide and not p.CanTouch and not p.CanQuery and not p.CastShadow)
   local errorMoment=Vector3.zero
   for _,q in list do errorMoment+=((q.CFrame*q.CenterOfMass)-p.Position)*(q.Mass/mass) end
   assert(errorMoment.Magnitude<.006,id.." error "..errorMoment.Magnitude)
   table.insert(rec.proxies,{group=parent.Name,parts=#list,mass=p.Mass,centerError=errorMoment.Magnitude,size={p.Size.X,p.Size.Y,p.Size.Z}})
   table.insert(stored.add,{p,parent})
   rec.after+=p.Mass
   stored.delta+=drift stored.mass+=mass
  end
  assert(#rec.proxies>0 and math.abs(rec.after-rec.before)<math.max(.001,rec.before*.00002))
  table.insert(log,rec)
  table.insert(pending,{stored=stored,id=id,n=#ops.add})
 end
 local ok,err=pcall(function()
  if not apply then return end
  for _,v in pending do
   local next=v.stored
   for i=v.n+1,#next.add do local pair=next.add[i] pair[1].Parent=pair[2] end
   local s=auditSwap(next)
   assert(s.parts==next.pre.parts+#next.add-#next.take)
   assert(math.abs(next.pre.mass-s.mass)<math.max(.001,next.pre.mass*.00002))
  end
 end)
 if not ok or not apply then
  for _,v in pending do
   for i=v.n+1,#v.stored.add do v.stored.add[i][1]:Destroy() end
  end
  assert(ok,err)
 else
  for _,v in pending do session.applied[v.id]=v.stored end
  session.storageWeights=log
 end
 return json:JSONEncode(log)
end
local function boxcar(apply)
 local id="stock-089"
 local orig=session.referenceById[id] local e=session.byId[id] local m=e.model
 assert(not session.restoredBoxcar and not m:GetAttribute('StockBuild'))
 local byParent,used={},{} local n=0 local total=0 local groups={}
 for _,p in m:GetDescendants() do if p:IsA("BasePart") then
  assert(p.Anchored and p.Name~="DetailMass")
  if p:GetAttribute("RailMeshParts") then
   table.insert(groups,p.Parent)
   continue
  end
  local best,score=nil,.0075
  for _,q in orig:GetDescendants() do
   if q.ClassName==p.ClassName and p.Name==q.Name and p.Parent.Name==q.Parent.Name and not used[q] then
    local d=(q.Position-p.Position).Magnitude+(q.Size-p.Size).Magnitude+(q.CFrame.XVector-p.CFrame.XVector).Magnitude+(q.CFrame.YVector-p.CFrame.YVector).Magnitude
    if d<score then best=q score=d end
   end
  end
  assert(best, p:GetFullName())
  used[best]=true
 end end
 for _,p in orig:GetDescendants() do if p:IsA("BasePart") and not used[p] then
  assert(p:IsA("UnionOperation") and p.Anchored and not p.CanCollide and #p:GetChildren()==0,p.Name)
  local parent
  for _,g in groups do if p.Parent.Name==g.Name then assert(not parent or parent==g) parent=g end end
  assert(parent and ((p.Parent==orig)==(parent==m)))
  byParent[parent]=byParent[parent] or {}
  table.insert(byParent[parent],p)
  n+=1 if not p.Massless then total+=p.Mass end
 end end
 local pre=auditSwap({entry=e})
 local old=session.preRows[id].before
 assert(n==32 and n==session.preRows[id].removed and math.abs(total+pre.mass-old.mass)<.05)
 local r={id=id,n=n,lost=total,mass=old.mass,bare=pre.mass,restored=pre.mass,adding={}}
 local patches={}
 for group,list in byParent do
  local p,drift,mass=parkMass(nil,list,m:GetPivot())
  if p then
   local errorMoment=Vector3.zero
   for _,q in list do if not q.Massless then errorMoment+=((q.CFrame*q.CenterOfMass)-p.Position)*(q.Mass/mass) end end
   assert(errorMoment.Magnitude<.006)
   table.insert(r.adding,{group=group.Name,n=#list,mass=p.Mass,errorMoment=errorMoment.Magnitude})
   table.insert(patches,{p,group})
   r.restored+=p.Mass
  end
 end
 assert(math.abs(r.restored-old.mass)<.05)
 if apply then
  for _,pair in patches do pair[1].Parent=pair[2] end
  local post=auditSwap({entry=e})
  if post.parts~=pre.parts+#patches or math.abs(post.mass-old.mass)>.05 then
   for _,pair in patches do pair[1]:Destroy() end
   error("Boxcar check failed")
  end
  session.restoredBoxcar=r
 else
  for _,pair in patches do pair[1]:Destroy() end
 end
 return json:JSONEncode(r)
end
