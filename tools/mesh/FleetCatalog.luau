local function prepareFleet()
 local s=session.csg
 local roots,metadata=session.roots,session.meta
 local catalog,byId={},{}
 local function enter(root,id,meta)
  local entry={model=root,id=id,meta=meta,groups={},welded={},secure={},stat=meta and (meta.mode=='display' or meta.mode=='buried' or meta.mode=='stored') or false}
  table.insert(catalog,entry) byId[id]=entry
  local function protect(p)
   if p and p:IsA("BasePart") then entry.secure[p]=true end
  end
  local function visit(m,recipe,previous)
   local h=m:FindFirstChild("AHandle") or m:FindFirstChildWhichIsA("BasePart")
   if not h and (recipe==118 or recipe==187) then h=previous end
   if h then protect(h) entry.welded[m]=h end
   for _,child in m:GetChildren() do
    if child:IsA("Model") and not ((recipe==118 and child.Name=="Coupler") or (recipe==187 and child.Name==" ")) then visit(child,recipe,h) end
   end
  end
  local objects=root:GetDescendants()
  table.insert(objects,1,root)
  for _,o in objects do
   if o:IsA("ObjectValue") then protect(o.Value)
   elseif o:IsA("Model") then
    protect(o.PrimaryPart)
    local recipe=o:GetAttribute("StockWeldRecipe")
    if recipe then visit(o,recipe) end
    local h=o:FindFirstChild("AHandle") or o:FindFirstChildWhichIsA("BasePart")
    if h and not entry.welded[o] and not entry.stat then protect(h) end
   elseif o:IsA("JointInstance") or o:IsA("WeldConstraint") or o:IsA("NoCollisionConstraint") then
    protect(o.Part0) protect(o.Part1)
   elseif o:IsA("LuaSourceContainer") and not o:IsA("ModuleScript") and o.Enabled and o.Parent:IsA("Model") and not entry.welded[o.Parent] and (o.Name:lower():find("weld") or o.Source:find("WeldToRoot",1,true)) then
    local function legacy(g)
     local h=g:FindFirstChild("AHandle") or g:FindFirstChildWhichIsA("BasePart")
     if h and not entry.welded[g] then protect(h) entry.welded[g]=h end
     for _,child in g:GetChildren() do if child:IsA("Model") then legacy(child) end end
    end
    legacy(o.Parent)
   end
  end
  local seen={}
  for _,o in objects do
   if o:IsA("BasePart") then
    local g=o.Parent
    if not seen[g] then seen[g]={group=g,h=entry.welded[g],parts={}} table.insert(entry.groups,seen[g]) end
    table.insert(seen[g].parts,o)
   end
  end
 end
 local stock=lib:GetChildren()
 table.sort(stock,function(a,b)return a:GetAttribute("StockId")<b:GetAttribute("StockId") end)
 for i,m in stock do enter(m,m:GetAttribute("StockId")) if i%4==0 then task.wait() end end
 for i,m in roots do
  if metadata[i].mode~="meshed" and metadata[i].mode~="original" then enter(m,metadata[i].id,metadata[i]) end
 end
 local protected={}
 for _,entry in catalog do
  for _,g in entry.groups do for _,p in g.parts do protected[p]=entry end end
 end
 -- Check connections crossing model boundaries, including external references to display pieces.
 for _,root in {workspace,game.ServerStorage,game.ReplicatedStorage,game.ServerScriptService} do
  for i,o in root:GetDescendants() do
   local function block(p)
    if p and protected[p] then protected[p].secure[p]=true end
   end
   if o:IsA("ObjectValue") then block(o.Value)
   elseif o:IsA("JointInstance") or o:IsA("WeldConstraint") or o:IsA("NoCollisionConstraint") then block(o.Part0) block(o.Part1)
   elseif o:IsA("Model") then block(o.PrimaryPart)
   elseif o:IsA("Highlight") or o:IsA("SurfaceGui") or o:IsA("BillboardGui") then block(o.Adornee) end
   if i%5000==0 then task.wait() end
  end
 end
 session.catalog=catalog session.byId=byId
end
