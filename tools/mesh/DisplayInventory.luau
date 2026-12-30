local payload={}
local done={}
for _,e in session.catalog do done[e.id]=true end
for i,root in session.roots do
 local d=session.meta[i]
 local record={id=d.id,name=root.Name,mode=d.mode,category=d.category,workspace=root:IsDescendantOf(workspace),converted=done[d.id]==true}
 local function measure(m)
  local a={parts=0,mesh=0,solid=0,visible=0,visibleMesh=0,anchored=0,collisions=0,seats=0,hinges=0,scripts=0}
  local objects=m:GetDescendants() table.insert(objects,m)
  for _,p in objects do 
   if p:IsA("BasePart") then 
    a.parts+=1
    if p.Transparency<.99 then a.visible+=1 end
    if p:IsA("MeshPart") or p:FindFirstChildOfClass("SpecialMesh") then a.mesh+=1 if p.Transparency<.99 then a.visibleMesh+=1 end end
    if p:IsA("UnionOperation") then a.solid+=1 end
    if p.Anchored then a.anchored+=1 end
    if p.CanCollide then a.collisions+=1 end
    if p:IsA("Seat") or p:IsA("VehicleSeat") then a.seats+=1 end
   elseif p:IsA("LuaSourceContainer") then a.scripts+=1
   elseif p:IsA("HingeConstraint") then a.hinges+=1 end
  end
  return a
 end
 local ref=assert(session.referenceById[d.id])
 local a,b=measure(ref),measure(root)
 assert(root.Name==ref.Name and root.Parent)
 if record.converted then
  assert(root:GetAttribute("StaticDisplayId")==d.id and root:GetAttribute("RailMeshVersion")==1)
 else
  for k,value in a do assert(b[k]==value,d.id.." changed "..k) end
 end
 for _,k in {"hinges","seats","scripts"} do assert(a[k]==b[k]) end
 record.before=a record.after=b
 record.deltaContacts=b.collisions-a.collisions
 table.insert(payload,record)
end
assert(#payload==91)
return json:JSONEncode(payload)
