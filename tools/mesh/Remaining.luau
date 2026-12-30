local function remaining()
 local per,all,source={},{},{}
 local function increment(t,k,n) t[k]=(t[k] or 0)+(n or 1) end
 local top={}
 for _,e in session.catalog do
  if not e.model:GetAttribute("RailMeshVersion") then continue end
  local protected={}
  for _,g in e.groups do if g.h then protected[g.h]=true end end
  local r={id=e.id}
  for _,p in e.model:GetDescendants() do
   if not p:IsA("UnionOperation") then continue end
   local function mark(k) increment(r,k) increment(all,k) end
   mark("total")
   if p.CanCollide then mark("collisions") end
   if p.Transparency>=.99 then mark("invisible") continue end
   if not p.Anchored or e.secure[p] or protected[p] then mark("structure") continue end
   if #p:GetChildren()>0 then mark("attachments") continue end
   if p.Transparency>0 or p.Material==Enum.Material.Neon or p.Material==Enum.Material.Glass or p.MaterialVariant~="" then mark("finish") continue end
   local tag=false for _,t in p:GetTags() do if t~="RailFineDetail" then tag=true end end
   for k in p:GetAttributes() do if k~="DetailSize" then tag=true end end
   if tag then mark("tags") continue end
   if p.Name~="Union" and not (e.trimNames and e.trimNames[p.Name]) then mark("otherName") increment(top,p.Name) continue end
   local id=session.csg.ids[p]
   local rec=id and session.csg.cache[id]
   if not rec or not rec.tris then mark(if id then "noSurface" else "noReference") increment(source,id or "unspecified") continue end
   if rec.tris>15800 then mark("overBudget") continue end
   mark("smallGroups") mark("itemsInspectable")
   increment(r,"inspectFaces",rec.tris) increment(all,"inspectFaces",rec.tris)
  end
  table.insert(per,r)
  if #per%6==0 then task.wait() end
 end
 return json:JSONEncode({models=per,counts=all,names=top,unused=source})
end
return remaining()
