-- Preserve an assembly's mass and first moment. Approximate its diagonal
-- inertia with a noncontact cuboid for each spatial batch of dynamic details.
local function parkMass(job,removed,frame)
 local mass=0
 local center=Vector3.zero
 local m2=Vector3.zero
 local function squared(v) return v*v end
 for _,p in removed do
  if p.Massless then continue end
  local m=p.Mass
  local arm=frame:PointToObjectSpace(p.CFrame*p.CenterOfMass)
  local basis=frame:ToObjectSpace(p.CFrame)
  local ext=p.ExtentsSize
  local spread=squared(basis.XVector*ext.X)+squared(basis.YVector*ext.Y)+squared(basis.ZVector*ext.Z)
  local nextMass=mass+m
  if m>0 then
   local d=arm-center
   center+=d*(m/nextMass)
   m2+=spread*m+squared(d)*(12*m*mass/nextMass)
   mass=nextMass
  end
 end
 if mass<.0000000001 then return nil end
 local q=m2/mass
 local size=Vector3.new(math.sqrt(q.X),math.sqrt(q.Y),math.sqrt(q.Z)):Max(Vector3.one*.004)
 local volume=size.X*size.Y*size.Z
 local density=mass/volume
 if density<.0101 or density>99.9 then
  local scale=(density/math.clamp(density,.011,99.5))^(1/3)
  size=(size*scale):Max(Vector3.one*.001)
 end
 local p=Instance.new("Part")
 p.Size=size
 p.Name="DetailMass"
 p.CFrame=frame*CFrame.new(center)
 p.Anchored=true p.Transparency=1 p.RootPriority=-127
 p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
 p.TopSurface=Enum.SurfaceType.Smooth p.BottomSurface=Enum.SurfaceType.Smooth
 local d=mass/(p.Size.X*p.Size.Y*p.Size.Z)
 if d<.01 or d>100 then
  p.Size=Vector3.one*math.max(.001,mass^(1/3))
  d=mass/(p.Size.X*p.Size.Y*p.Size.Z)
 end
 p.CustomPhysicalProperties=PhysicalProperties.new(math.clamp(d,.01,100),0,0,0,0)
 assert(math.abs(p.Mass-mass)<=.00002*mass+.000008,"Mass drift "..mass.."/"..p.Mass)
 return p,math.abs(p.Mass-mass),mass
end
-- Prepare the replacements away from Workspace. Original roots, controller
-- names, interaction targets, track contacts and external references survive.
local function prepareSwap(e)
 local ops={entry=e,add={},take={},hide={},joints={},mass=0,delta=0,tris=0,old=0,solids=0}
 local covered={}
 local function queue(p,parent)
  table.insert(ops.add,{p,parent})
 end
 local function protected(p)
  return e.secure[p] or p.Parent==nil or not p:IsDescendantOf(e.model)
 end
 for _,j in e.jobs do
  local ready=assert(session.verified[j.key],"Unverified asset "..j.name)
  assert(ready.mesh.MeshId:match("%d+")==ready.id and ready.faces==j.triangles)
  local mesh=ready.mesh:Clone()
  mesh.Name=string.sub(j.name,20)
  mesh.Material=j.material
  mesh.Reflectance=j.reflectance
  mesh.Color=j.tint or Color3.new(1,1,1)
  mesh.Size=ready.size
  -- MeshPart keeps the uploaded, potentially off-center vertex coordinates.
  mesh.CFrame=j.frame
  mesh.Anchored=true mesh.CanCollide=false mesh.CanTouch=false mesh.CanQuery=false
  mesh.Massless=true mesh.RootPriority=-127
  mesh.CastShadow=false
  assert((mesh.Size-ready.size).Magnitude<.001 and (mesh.ExtentsCFrame.Position-j.frame*ready.offset).Magnitude<.009)
  mesh:SetAttribute("RailMeshParts",#j.list)
  mesh:SetAttribute("RailMeshFaces",ready.faces)
  if j.detail then
   mesh:SetAttribute("DetailSize",math.max(j.detail,if ready.size.Magnitude>18 then 1 else .42))
   mesh:AddTag("RailFineDetail")
  end
  local removed={}
  for _,item in j.list do
   local p=item.p
   assert(not covered[p] and p.Parent==j.g.group and ((item.rigid and j.rigid and item.keep and p:IsDescendantOf(e.model)) or not protected(p)) and p~=j.g.h,"Protected "..p:GetFullName())
   assert((p.Anchored or item.rigid) and p.Transparency==0 and p.Material==j.material,"Source changed "..p:GetFullName())
   if item.kind~="Rivet" then
    for _,child in p:GetChildren() do assert(child:IsA("DataModelMesh") or (item.rigid and (child:IsA("Weld") or child:IsA("WeldConstraint") or child:IsA("ManualWeld"))),"New child under "..p:GetFullName()) end
   end
   if p.CastShadow and not j.small then mesh.CastShadow=true end
   covered[p]=true
   if item.keep then
    assert((p.CanCollide and p:IsA("UnionOperation")) or item.rigid)
    table.insert(ops.hide,{p,p.Transparency,p.CastShadow})
   else
    assert(not p.CanCollide or (j.key=="hopper-rivets" and p.Size.Magnitude<.3))
    table.insert(removed,p)
    table.insert(ops.take,{p,p.Parent})
    if p:IsA("UnionOperation") then ops.solids+=1 end
   end
  end
  if j.g.h then
   assert(j.g.h.Parent and j.g.h:IsDescendantOf(e.model))
   local proxy,delta,mass=parkMass(j,removed,j.frame)
   if proxy then
    queue(proxy,j.g.group)
    ops.mass+=mass ops.delta+=delta
   end
  end
  if j.rigid then
   mesh.Anchored=j.rigid.Anchored
   if not mesh.Anchored then
    local tie=Instance.new("WeldConstraint")
    tie.Name="RailVisualWeld" tie.Part0=j.rigid tie.Part1=mesh tie.Parent=mesh
   end
  end
  queue(mesh,j.g.group)
  ops.tris+=j.triangles ops.old+=j.before
 end
 assert(ops.delta<=ops.mass*.00002+.0001)
 return ops
end
local function commitSwap(ops)
 local e=ops.entry
 assert(not e.model:GetAttribute("RailMeshVersion") and #e.jobs>0)
 for _,r in ops.add do r[1].Parent=r[2] end
 for _,r in ops.hide do r[1].Transparency=1 r[1].CastShadow=false end
 for _,r in ops.take do r[1].Parent=nil end
 e.model:SetAttribute("RailMeshVersion",1)
 if e.meta then e.model:SetAttribute("StaticDisplayId",e.id) end
end
local function undoSwap(ops)
 local e=ops.entry
 for _,r in ops.take do r[1].Parent=r[2] end
 for _,r in ops.hide do r[1].Transparency=r[2] r[1].CastShadow=r[3] end
 for _,r in ops.add do r[1].Parent=nil end
 e.model:SetAttribute("RailMeshVersion",nil)
 if e.meta then e.model:SetAttribute("StaticDisplayId",nil) end
end
local function auditSwap(ops)
 local e=ops.entry
 local refs={hinges=0,seats=0,welds=0,visualWelds=0,parts=0,mass=0,trim=0,unions=0,meshes=0,proxy=0}
 local seen={}
 for _,p in e.model:GetDescendants() do
  if p:IsA("BasePart") then
   refs.parts+=1
   if not p.Massless then refs.mass+=p.Mass end
   if p.Name=="DetailMass" then refs.proxy+=1 end
   if p:IsA("UnionOperation") then refs.unions+=1 end
   if p:IsA("MeshPart") then refs.meshes+=1 end
   if p:HasTag("RailFineDetail") then refs.trim+=1 end
   if p:IsA("Seat") or p:IsA("VehicleSeat") then refs.seats+=1 end
   if p:GetAttribute("RailMeshFaces") then assert(not (p.CanCollide or p.CanTouch or p.CanQuery) and p.Massless and (p.Anchored or p:FindFirstChild("RailVisualWeld"))) end
  elseif p:IsA("HingeConstraint") then refs.hinges+=1
  elseif p:IsA("WeldConstraint") and p.Name=="RailVisualWeld" then refs.visualWelds+=1
  elseif p:IsA("JointInstance") or p:IsA("WeldConstraint") then refs.welds+=1 end
  seen[p]=true
 end
 for _,group in e.groups do
  if group.h then assert(seen[group.h],"Missing handle") end
 end
 return refs
end
local function applySeries(ids,apply)
 session.applied=session.applied or {}
 local todo,log={},{}
 for _,id in ids do
  local e=assert(session.byId[id])
  assert(not session.applied[id] and #e.jobs>0,id.." already installed or no meshes")
  local ops=prepareSwap(e)
  ops.pre=auditSwap(ops)
  table.insert(todo,ops)
  if #todo%3==0 then task.wait() end
 end
 local changed={}
 local ok,err=pcall(function()
  for i,ops in todo do
   local e=ops.entry local id=e.id
   local after=nil
   if apply then
    table.insert(changed,ops)
    commitSwap(ops)
    after=auditSwap(ops)
    assert(after.parts==ops.pre.parts+#ops.add-#ops.take,"Part count mismatch "..id)
    for _,k in {"hinges","seats","welds"} do assert(after[k]==ops.pre[k],"Rig mismatch "..id.." "..k) end
    if not e.stat and ops.mass>0 and not e.meta then
     local delta=math.abs(ops.pre.mass-after.mass)
     assert(delta<math.max(ops.pre.mass*.00003,.05),"Mass "..id.." "..delta)
    end
   end
   local row={id=id,take=#ops.take,add=#ops.add,visual=#e.jobs,hidden=#ops.hide,faces=ops.tris,sourceSolidFaces=ops.old,solids=ops.solids,ballast=ops.mass,drift=ops.delta,before=ops.pre,after=after}
   table.insert(log,row)
   if i%4==0 then task.wait() end
  end
 end)
 if not ok then
  for i=#changed,1,-1 do undoSwap(changed[i]) end
  error(err)
 end
 if apply then
  for _,ops in todo do session.applied[ops.entry.id]=ops end
 else
  for _,ops in todo do for _,r in ops.add do r[1]:Destroy() end end
 end
 return json:JSONEncode(log)
end
