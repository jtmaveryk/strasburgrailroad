-- Approximate the complete joint graph made by StockRig in Play.
-- Return small disconnected components for inspection, with no model edits.
local function disconnected(m,proposed)
 local roots,parts,groups={}, {},{}
 local function root(p)
  local u=roots[p] 
  if u==nil then return end
  if u~=p then roots[p]=root(u) end
  return roots[p]
 end
 local function join(a,b)
  local x,y=root(a),root(b)
  if x and y and x~=y then roots[y]=x end
 end
 local function title(p) return p:GetFullName():sub(#m:GetFullName()+2) end
 local all=m:GetDescendants()
 table.insert(all,1,m)
 for _,v in all do
  if v:IsA("BasePart") then roots[v]=v table.insert(parts,v)
  elseif v:IsA("Model") and v:GetAttribute("StockWeldRecipe") then table.insert(groups,v) end
 end
 local function connect(group,recipe,previous)
  local main=group:FindFirstChild("AHandle")
  local handle=main or group:FindFirstChildWhichIsA("BasePart")
  if not handle and (recipe==118 or recipe==187) then handle=previous end
  if main and previous and main:FindFirstChild("WeldToRoot") then join(main,previous) end
  if proposed and group:GetAttribute("StockWeldToParent") then join(handle,previous) end
  for _,child in group:GetChildren() do
   if child:IsA("BasePart") then join(handle,child)
   elseif child:IsA("Model") and not ((recipe==118 and child.Name=="Coupler") or (recipe==187 and child.Name==" ")) then
    connect(child,recipe,handle)
   end
  end
 end
 for _,g in groups do connect(g,g:GetAttribute("StockWeldRecipe")) end
 for _,v in all do
  if v:IsA("ObjectValue") and v.Name=="StockRigSupport" then join(v.Parent,v.Value)
  elseif (v:IsA('JointInstance') or v:IsA('WeldConstraint')) and v.Enabled then join(v.Part0,v.Part1)
  elseif v:IsA("Constraint") and v.Enabled and v.Attachment0 and v.Attachment1 then join(v.Attachment0.Parent,v.Attachment1.Parent) end
 end
 local map={}
 for _,p in parts do
  local k=root(p)
  local r=map[k] or {parts=0,names={},hit=0,mass=0,detail=0,root=title(k)}
  map[k]=r
  r.parts+=1
  if #r.names<5 then table.insert(r.names,title(p)) end
  if p.CanCollide then r.hit+=1 end
  if not p.Massless then r.mass+=p.Mass end
  if p.Name=="DetailMass" or p:GetAttribute("RailMeshParts") then r.detail+=1 end
 end
 local small={} local total=0
 for _,v in map do total+=1 if v.parts<=25 then table.insert(small,v) end end
 return {id=m:GetAttribute("StockId"),components=total,small=small}
end
local function inspectAssemblies(library,candidate)
 local payload={}
 for _,m in library:GetChildren() do
  if m:GetAttribute("StockBuild") then
   table.insert(payload,disconnected(m,candidate))
   if #payload%5==0 then task.wait() end
  end
 end
 table.sort(payload,function(a,b) return a.id<b.id end)
 return payload
end
