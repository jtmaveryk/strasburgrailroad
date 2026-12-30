-- Studio Play Server, clear track. Inspect actual rigid assemblies for each car.
local run=game:GetService("RunService")
assert(run:IsRunning() and run:IsStudio() and run:IsServer() and game.PlaceId==5690559708)
local folder=game.ServerStorage.RailroadStock
local factory=require(game.ServerScriptService.StockFactory)
local report={}
local function inspect(m)
 local summary={id=m:GetAttribute("StockId"),cars={}}
 for _,c in m:GetChildren() do if c:IsA("Model") then
  local roots={}
  local info={groups={},contacts={},seats={},fx={},name=c.Name}
  local max=-math.huge local ref
  for _,p in c:GetDescendants() do if p:IsA("BasePart") then
   local u=assert(p.AssemblyRootPart)
   if not roots[u] then
    local n={key=#info.groups+1,mass=math.floor(u.AssemblyMass+.5),root=u:GetFullName():sub(#c:GetFullName()+2),parts=0}
    roots[u]=n table.insert(info.groups,n)
   end
   local n=roots[u] n.parts+=1
   if p:GetAttribute("StockCoupler") then table.insert(info.contacts,n.key) max=math.max(max,p.Position.X) end
   if p:IsA("Seat") then
    local list=if p.Name=="Sounds" then info.fx else info.seats
    if not table.find(list,n.key) then table.insert(list,n.key) end
   end
   if not p.Massless and p.Name~="DetailMass" and p.Size.Magnitude>25 and (not ref or p.Mass>ref.Mass) then ref=p end
  end end
  info.x=math.round(max)
  if ref then info.chosen=roots[ref.AssemblyRootPart].key info.ref=ref.Name end
  table.sort(info.groups,function(a,b)return a.mass>b.mass end)
  table.insert(summary.cars,info)
 end end
 table.sort(summary.cars,function(a,b)return a.x>b.x end)
 return summary
end
local instances={}
for _,src in folder:GetChildren() do instances[src:GetAttribute("StockId")]=src end
for _,id in {98,58,56,28,90,4,18,19,20,32,33,61,26,29} do
 for _,v in workspace:GetChildren() do assert(not v:GetAttribute("StockId")) end
 local train
 local ok,out=pcall(function()
  local model=instances[string.format("stock-%03d",id)]
  train=assert(factory.spawn(model,nil))
  task.wait(1)
  return inspect(train)
 end)
 if train then train:Destroy() end
 assert(ok,tostring(out))
 table.insert(report,out) task.wait()
end
return game.HttpService:JSONEncode(report)
