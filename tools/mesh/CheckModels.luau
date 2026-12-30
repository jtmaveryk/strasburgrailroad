-- Check the in-place installations without making a second train library.
local function collect()
 local r={rows={},assets={},models=0,visuals=0,partTally=0,sourceTally=0,hidden=0}
 local used,total={},0
 for i,e in session.catalog do
  local ops=session.applied[e.id]
  if not ops then continue end
  local m=e.model
  assert(m and m.Parent and m:GetAttribute("RailMeshVersion")==1,e.id.." root")
  local a=auditSwap(ops)
  local pre=ops.pre
  assert(a.parts==pre.parts+#ops.add-#ops.take)
  for _,attr in {"hinges","welds","seats"} do assert(a[attr]==pre[attr],e.id.." changed "..attr) end
  local jids,parts,solid,deco,facesMax,uses={},0,0,0,0,0
  local missing,missingCount=0,0
  local refs={}
  for _,j in e.jobs do
   local v=assert(session.verified[j.key])
   local ap=assert(session.approved[v.id],"Approval missing "..j.name)
   assert(ap.name==j.name and ap.group==445190 and ap.state=="Active" and ap.moderation=="Approved")
   assert(j.triangles==v.faces and v.faces<=15800)
   local asset=used[j.key]
   if not asset then
    local receipt=json:JSONDecode(w.UploadRecords[j.key].Value)
    assert(receipt.id==v.id and receipt.name==ap.name and receipt.triangles==v.faces and receipt.group==445190)
    asset={id=v.id,name=ap.name,key=j.key,creatorGroupId=ap.group,status=ap.state,moderation=ap.moderation,revision=ap.revision,createdAt=ap.createdAt,
     faces=v.faces,vertices=receipt.vertices,sourceParts=receipt.parts,palette=v.colors,offsetError=v.errorCenter,sizeError=v.errorSize,placements=0,models={}}
    used[j.key]=asset
    table.insert(r.assets,asset)
   end
   asset.placements+=1
   if not table.find(asset.models,e.id) then table.insert(asset.models,e.id) end
   table.insert(jids,v.id)
   refs[v.id]=(refs[v.id] or 0)+1
   parts+=#j.list
   solid+=j.solids
   facesMax=math.max(facesMax,v.faces)
  end
  for _,pair in ops.add do
   local p,parent=pair[1],pair[2]
   assert(p.Parent==parent and p:IsDescendantOf(m) and not p.CanCollide and not p.CanQuery and not p.CanTouch,e.id.." geometry parent or physics mismatch")
   if p:IsA("MeshPart") then
    local id=assert(p.MeshId:match("%d+"))
    assert(p.Massless and refs[id] and refs[id]>0 and p.RenderFidelity==Enum.RenderFidelity.Automatic)
    refs[id]-=1
    uses+=1
   else
    assert(p.Name=="DetailMass" and p:IsA("Part") and p.Transparency==1 and not p.CastShadow)
   end
  end
  assert(uses==#e.jobs)
  for _,pair in ops.take do assert(not pair[1].Parent) end
  for _,pair in ops.hide do assert(pair[1].Parent and pair[1].Transparency==1 and not pair[1].CastShadow) end
  assert(parts==#ops.take+#ops.hide and ops.solids==pre.unions-a.unions)
  if not e.stat and ops.mass>0 and not e.meta then
   assert(math.abs(a.mass-pre.mass)<math.max(pre.mass*.00003,.05))
  end
  table.insert(r.rows,{id=e.id,name=m.Name,mode=e.meta and e.meta.mode or "catalog",before=pre,after=a,ride=m:GetAttribute("RideBalance") or 0,
   sourceParts=parts,removed=#ops.take,hidden=#ops.hide,solids=solid,solidsRemoved=ops.solids,added=#ops.add,visuals=uses,meshFaces=ops.tris,
   sourceSolidFaces=ops.old,largestMesh=facesMax,assetIds=jids})
  r.models+=1 r.visuals+=uses r.partTally+=a.parts r.sourceTally+=pre.parts r.hidden+=#ops.hide
  if i%6==0 then task.wait() end
 end
 table.sort(r.assets,function(a,b) return a.name<b.name end)
 return r
end
-- Verify the installed meshes against the original per-model ledger. Counts
-- do not require keeping detached obsolete part instances in the place.
local function recoveredAudit()
 local r={rows={},assets={},models=0,visuals=0,partTally=0,sourceTally=0,hidden=0}
 local receipts,known={},{}
 for _,v in w.UploadRecords:GetChildren() do
  local item=json:JSONDecode(v.Value)
  if item.id then receipts[item.id]=item end
 end
 for _,e in session.catalog do
  if not session.done[e.id] then continue end
  local source=assert(session.preRows[e.id])
  local row=table.clone(source)
  local m=e.model
  assert(m.Parent and m:GetAttribute("RailMeshVersion")==1 and m.Name==row.name and (not e.meta or m:GetAttribute("StaticDisplayId")==e.id))
  local stats=auditSwap({entry=e})
  local body,proxies,partCount,max,total=0,0,0,0,0
  local ids={}
  for _,p in m:GetDescendants() do
   if not p:IsA("BasePart") then continue end
   if p.Name=="DetailMass" then
    proxies+=1
    assert(p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery and p.Transparency==1 and not p.CastShadow and not p.Massless,e.id.." physical proxy changed")
   end
   local n=p:GetAttribute("RailMeshParts")
   if not n then continue end
   local id=assert(p.MeshId:match("%d+"))
   local record=assert(receipts[id])
   local approval=assert(session.approved[id])
   assert(approval.name==record.name and approval.group==445190 and approval.state=="Active" and approval.moderation=="Approved")
   assert(record.parts==n and record.triangles==p:GetAttribute("RailMeshFaces") and record.triangles<=15800)
   assert(p:IsA("MeshPart") and p.RenderFidelity==Enum.RenderFidelity.Automatic and p.Massless and p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch)
   assert((p.Size-Vector3.new(table.unpack(record.size))).Magnitude<.006,e.id.." mesh size")
   local asset=known[id]
   if not asset then
    local v=session.verified[record.key] or session.pastMeshes[id]
    assert(v and v.id==id and v.faces==record.triangles,e.id.." unavailable verification: "..record.name)
    asset={id=id,name=record.name,key=record.key,creatorGroupId=approval.group,status=approval.state,moderation=approval.moderation,revision=approval.revision,createdAt=approval.createdAt,
     faces=v.faces,vertices=record.vertices,sourceParts=n,palette=v.colors,offsetError=v.errorCenter,sizeError=v.errorSize,placements=0,models={}}
    table.insert(r.assets,asset) known[id]=asset
   end
   if not table.find(asset.models,e.id) then table.insert(asset.models,e.id) end
   asset.placements+=1
   table.insert(ids,id)
   body+=1 total+=record.triangles max=math.max(max,record.triangles) partCount+=n
  end
  local edits=session.revisionCounts and session.revisionCounts[e.id]
  local expected=table.clone(source.after)
  local weight=e.id=="stock-089" and session.restoredBoxcar
  local addedWeight=weight and #weight.adding or 0
  if weight then 
   assert(weight.n==source.removed and math.abs(weight.restored-source.before.mass)<.05)
   expected.mass=source.before.mass
   expected.parts+=addedWeight expected.proxy+=addedWeight
  end
  if edits then expected.parts+=edits.extra expected.meshes+=edits.extra end
  for _,k in {"parts","proxy","seats","hinges","welds","visualWelds","meshes","unions","trim"} do
   assert(stats[k]==expected[k],e.id.." "..k.." "..stats[k].."/"..expected[k])
  end
  local baseline=source.before
  assert(math.abs(stats.mass-expected.mass)<math.max(.05,expected.mass*.00004),e.id.." mass "..stats.mass.."/"..expected.mass)
  assert(body==source.visuals+(edits and edits.extra or 0) and partCount==source.sourceParts and proxies+body==source.added+addedWeight+(edits and edits.extra or 0))
  assert(total==source.meshFaces+(edits and edits.delta or 0) and (m:GetAttribute("RideBalance") or 0)==source.ride,e.id.." changed configuration")
  local refs={}
  for _,id in source.assetIds do
   local replacements=session.replacements and session.replacements[id] or {id}
   for _,nextId in replacements do refs[nextId]=(refs[nextId] or 0)+1 end
  end
  for _,id in ids do assert(refs[id] and refs[id]>0,e.id.." unexpected asset "..id) refs[id]-=1 end
  for id,n in refs do assert(n==0,e.id.." missing "..id) end
  row.assetIds=ids row.after=stats row.meshFaces=total row.largestMesh=max row.visuals=body row.added=body+proxies
  table.insert(r.rows,row)
  r.models+=1 r.visuals+=body r.partTally+=stats.parts r.sourceTally+=baseline.parts r.hidden+=row.hidden
  if r.models%6==0 then task.wait() end
 end
 table.sort(r.assets,function(a,b) return a.name<b.name end)
 return r
end
