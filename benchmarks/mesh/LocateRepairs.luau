-- Read-only Edit survey. If the comparison archive is present, check each part against it.
assert(game.PlaceId==5690559708 and game.GameId==2011016935 and game.CreatorType==Enum.CreatorType.Group and game.CreatorId==445190 and not game:GetService("RunService"):IsRunning())

local storage=game:GetService("ServerStorage")
local live=storage.RailroadStock
local archived=storage:FindFirstChild("RideOriginals")
local unlisted=storage:FindFirstChild("RenderOriginals")
assert((archived~=nil)==(unlisted~=nil),"Compare both original folders together")
local target={["431446104"]=true,["7132769403"]=true}
local keys={["stock-005"]=true,["stock-059"]=true,["stock-066"]=true}
local function vec(p)
 return {p.X,p.Y,p.Z}
end
local function scan(folder)
 local found={}
 for _,m in folder:GetChildren() do
  local key=m:GetAttribute("StockId")
  if not keys[key] then continue end
  for _,p in m:GetDescendants() do
   if not p:IsA("MeshPart") then continue end
   local source=p.MeshId
   local id=source:match("rbxassetid://(%d+)") or source:match("id=(%d+)") or source:match("^(%d+)$")
   if target[id] then
    local relative=m:GetPivot():ToObjectSpace(p.CFrame)
    table.insert(found,{key=key,train=m.Name,name=p.Name,parent=p.Parent.Name,path=p:GetFullName(),
     source=source,id=id,size=vec(p.Size),world=vec(p.Position),offset=vec(relative.Position),
     cframe={p.CFrame:GetComponents()},relative={relative:GetComponents()},collision=p.CanCollide,
     massless=p.Massless,query=p.CanQuery,children=#p:GetChildren(),touch=p.CanTouch,
     transparency=p.Transparency,instance=p})
   end
  end
 end
 table.sort(found,function(a,b)
  if a.key~=b.key then return a.key<b.key end
  for i=1,3 do
   if a.offset[i]~=b.offset[i] then return a.offset[i]<b.offset[i] end
  end
  return false
 end)
 return found
end
local rows=scan(live)
local source=if archived then scan(archived) else {}
if unlisted then
 for _,p in scan(unlisted) do table.insert(source,p) end
end
for i,row in rows do
 if archived then
  local nearest,gap=nil,math.huge
  for j,other in source do
   if row.key==other.key and row.id==other.id and row.name==other.name then
    local d=(other.instance.Position-row.instance.Position).Magnitude
    if d<gap then nearest,gap=j,d end
   end
  end
  if nearest then
   local prior=table.remove(source,nearest)
   row.original=prior.source
   row.positionChange=gap
   row.originalPath=prior.path
   row.sizeChange=(prior.instance.Size-row.instance.Size).Magnitude
   local _,angle=prior.instance.CFrame:ToObjectSpace(row.instance.CFrame):ToAxisAngle()
   row.angleChange=math.abs(angle)
   row.sameProperties=prior.collision==row.collision and prior.massless==row.massless
    and prior.query==row.query and prior.touch==row.touch and prior.transparency==row.transparency
  end
 end
 row.number=i
 row.instance=nil
end
return game.HttpService:JSONEncode({parts=rows,archive=archived~=nil,unmatched=#source})
