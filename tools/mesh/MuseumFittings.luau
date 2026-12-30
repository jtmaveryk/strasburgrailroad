-- Supplement the existing museum meshes with opaque, static fittings.
-- The imported packages are separate siblings of these folders.
local function prepareDetails()
 local selected={["prr-460"]="Native details",["prr-3750"]="Native details",["prr-5711-5809"]="Original details"}
 local entries={}
 local index,solids,all={},{},{}
 for i,root in session.roots do
  local detail=session.meta[i] local id=detail.id
  if not selected[id] then continue end
  assert(not session.byId[id] and detail.mode=="meshed")
  local holder=assert(root:FindFirstChild(selected[id]))
  assert(holder:IsA("Folder") and not holder:FindFirstChildWhichIsA("PackageLink",true) and not root:FindFirstChildWhichIsA("PackageLink"))
  local g={parts={},group=holder}
  local e={model=root,id=id,meta=detail,stat=true,secure={},jobs={},groups={g}}
  for _,p in holder:GetChildren() do
   if p.ClassName~="Part" and p.ClassName~="UnionOperation" then continue end
   if p.Name~="Part" and p.Name~="Union" then continue end
   if not p.Anchored or p.Transparency~=0 or p.CanCollide or #p:GetChildren()>0 or p.Material==Enum.Material.Neon or p.Material==Enum.Material.Glass then continue end
   if #p:GetTags()>0 or next(p:GetAttributes()) then continue end
   index[p]=e table.insert(g.parts,p)
   if p:IsA("UnionOperation") then table.insert(solids,p) end
  end
  table.insert(entries,e)
 end
 assert(#entries==3)
 for _,container in {workspace,game.ServerStorage,game.ReplicatedStorage,game.ServerScriptService} do
  local function protect(o) if o and index[o] then index[o].secure[o]=true end end
  for i,p in container:GetDescendants() do
   if p:IsA("ObjectValue") then protect(p.Value)
   elseif p:IsA("JointInstance") or p:IsA("WeldConstraint") or p:IsA("NoCollisionConstraint") then protect(p.Part0) protect(p.Part1)
   elseif p:IsA("Model") then protect(p.PrimaryPart)
   elseif p:IsA("Highlight") or p:IsA("SurfaceGui") or p:IsA("BillboardGui") then protect(p.Adornee) end
   if i%5000==0 then task.wait() end
  end
 end
 local urls=unionIds(solids)
 local unique={}
 local count={}
 for p,e in index do
  if e.secure[p] then continue end
  count[e.id]=(count[e.id] or 0)+1
  if urls[p] then
   local id=assert(urls[p]:match("%d+"))
   session.csg.ids[p]=id
   if not unique[id] and not session.csg.cache[id] then
    local q=p:Clone() q:ClearAllChildren() q.CFrame=CFrame.identity q.Name=id
    table.insert(all,q) unique[id]=true
   end
  end
 end
 session.sideProject={entries=entries}
 local b=game:GetService("SerializationService"):SerializeInstancesAsync(all)
 local encoded=buffer.tostring(game:GetService("EncodingService"):Base64Encode(b))
 for _,p in all do p:Destroy() end
 return json:JSONEncode({surfaces=encoded,counts=count,n=#all})
end
local function nativeShapes(rows)
 local s=session.csg
 local enc=game:GetService("EncodingService")
 local n=0
 for _,r in rows do
  if s.cache[r.id] then continue end
  local b=enc:DecompressBuffer(enc:Base64Decode(buffer.fromstring(r.b)),Enum.CompressionAlgorithm.Zstd,r.len)
  local raw=parse(b)
  assert(#raw.faces==3*r.n and #raw.col==r.cols and r.n<15800)
  -- These small detail pieces are already low-poly. Retain the original faces.
  s.cache[r.id]={b=b,n=r.n,tris=r.n,cols=r.cols,size=Vector3.new(table.unpack(r.size))}
  n+=1
 end
 return n
end
local function detailJobs()
 local side=session.sideProject
 local plan={jobs={},unique={},keys={}}
 local base={["prr-460"]="460",["prr-3750"]="3750",["prr-5711-5809"]="5711 and 5809"}
 local result={}
 for _,e in side.entries do
  assert(not session.byId[e.id])
  local g=e.groups[1]
  local entries={}
  local delayed={}
  e.jobs={}
  for i,p in g.parts do
   local item=isCandidate(p,e)
   if item then
    assert(not item.keep and item.p==p)
    item.order=i
    table.insert(entries,item)
   else table.insert(delayed,session.csg.ids[p] or p.ClassName) end
  end
  if #entries<2 then table.insert(result,{e.id,0,0,0,delayed}) continue end
  local j=makeJob(e,g,entries,false)
  for _,v in entries do assert(v.p.Material==j.material and math.abs(v.p.Reflectance-j.reflectance)<.001) end
  j.key="museum-"..e.id.."-fittings-6105"
  j.name="Strasburg Railroad PRR "..base[e.id].." Fittings"
  j.description="Exterior fittings for the Pennsylvania Railroad museum display at Strasburg Railroad, The Last Spike."
  j.uses=1
  local mesh,lo,hi=generate(j)
  local vertices=#mesh:GetVertices()
  assert(#mesh:GetFaces()==j.triangles and j.triangles<=15800 and (mesh:GetSize()-(hi-lo)).Magnitude<.018)
  mesh:Destroy()
  table.insert(plan.jobs,j) table.insert(plan.unique,j) table.insert(e.jobs,j)
  j.asset=#plan.unique plan.keys[j.key]=j.asset
  table.insert(result,{e.id,#entries,j.triangles,j.solids,delayed,vertices,j.name,tostring(hi-lo)})
 end
 session.sidePlan=plan
 return json:JSONEncode(result)
end
