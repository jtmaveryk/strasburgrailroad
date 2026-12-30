-- In Edit, with the archived 83 choices and the 18 extra catalog models staged.
-- Keep both collision fields in the comparison. Legacy IDs in ServerStorage can differ
-- from the name until a model is parented under Workspace.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId==5690559708)
local store=game.ServerStorage
local json=game:GetService("HttpService")

local function byStock(folder)
 local t={}
 for _,m in folder:GetChildren() do
  local key=m:GetAttribute("StockId")
  assert(key and not t[key],"Bad StockId in "..folder.Name)
  t[key]=m
 end
 return t
end
local function survey(m)
 local layout={count=0,query=0,touch=0,train=0,sensors=0,byID={},legacy=0,running=0,names={},contacts={}}
 for _,p in m:GetDescendants() do
  if not p:IsA("BasePart") then continue end
  if p.CanTouch then layout.touch+=1 end
  if not p.CanCollide then
   if p.CanTouch then layout.sensors+=1 end
   continue
  end
  layout.count+=1
  if p.CanQuery then layout.query+=1 end
  local cg=p.CollisionGroupId
  local target=p.Name=="Glider" or p.Name=="Gliders" or p.Name=="N5bGlider" or p.Name=="Collider" or p.Name=="Wheel Collide" or p.Name=="Wheel"
  if target then layout.running+=1 end
  if cg==1 then layout.train+=1 end
  if p.CollisionGroup=="Default" and cg~=0 then layout.legacy+=1 end
  local key=tostring(cg).." "..p.CollisionGroup
  layout.byID[key]=(layout.byID[key] or 0)+1
  if cg~=0 then layout.names[p.Name]=(layout.names[p.Name] or 0)+1 end
  if target or p.CollisionGroup=="train" then
   local f=p.CurrentPhysicalProperties
   local function q(v) return tostring(math.round(v*10000)) end
   local k=table.concat({p.Name,p.ClassName,p:IsA("Part") and p.Shape.Name or p.ClassName,key,tostring(p.CanTouch),tostring(p.Massless),q(p.Size.X),q(p.Size.Y),q(p.Size.Z),q(f.Friction),q(f.FrictionWeight)},"/")
   layout.contacts[k]=(layout.contacts[k] or 0)+1
  end
 end
 return layout
end
local current=byStock(store.RailroadStock)
local old=byStock(store.RideOriginals)
for k,m in byStock(store.RenderOriginals) do assert(not old[k]) old[k]=m end
local function identical(a,b)
 for k,v in a do if v~=b[k] then return false end end
 for k,v in b do if v~=a[k] then return false end end
 return true
end
local output={rows={},mismatch={},running=0}
for k,m in current do
 assert(old[k],"No original for "..k)
 local pre,post=survey(old[k]),survey(m)
 output.running+=post.running
 if not identical(pre.contacts,post.contacts) then
  table.insert(output.mismatch,{id=k,a=pre.contacts,b=post.contacts})
 end
 pre.contacts=nil post.contacts=nil
 table.insert(output.rows,{id=k,before=pre,after=post})
 if #output.rows%5==0 then task.wait() end
end
table.sort(output.rows,function(a,b)return a.id<b.id end)
return json:JSONEncode(output)
