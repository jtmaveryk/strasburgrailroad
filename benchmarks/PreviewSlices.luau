assert(game.PlaceId==5690559708 and game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsServer())
-- Append longest active slice, total active time, yield count and cache-hit time in ms to each row.
local run=game:GetService("RunService")
local root=game.ServerStorage.RailroadStock
local preview=require(game.ServerScriptService.StockPreview)
local out={}
for _,m in root:GetChildren() do
 if not m:GetAttribute("StockBuild") then continue end
 local t=os.clock()
 local active, peak, pauses, begin=0,0,0,t
 local function slice()
  local elapsed=(os.clock()-begin)*1000
  active+=elapsed
  peak=math.max(peak,elapsed)
 end
 local p=preview.get(m,function()
  slice()
  pauses+=1
  run.Heartbeat:Wait()
  begin=os.clock()
 end)
 slice()
 local n=(os.clock()-t)*1000
 local start=os.clock()
 local again=preview.get(m)
 local hot=(os.clock()-start)*1000
 assert(again~=p and again:GetAttribute("StockId")==p:GetAttribute("StockId"))
 again:Destroy()
 local parts,bad=0,0
 for _,o in p:GetDescendants() do
  if o:IsA("BasePart") then parts+=1 if o.CanCollide or o.CanTouch or not o.Anchored then bad+=1 end
  elseif not (o:IsA("DataModelMesh") or o:IsA("Decal") or o:IsA("SurfaceAppearance")) then bad+=1 end
  if #o:GetTags()>0 then bad+=1 end
 end
 local size=p:GetAttribute("Bounds")
 local x,z=size.X,size.Z
 table.insert(out,{m.Name,parts,bad,n,math.round(x),math.round(z),p:GetAttribute("StockId"),#p:GetDescendants(),peak,active,pauses,hot})
 p:Destroy()
 task.wait()
end
return game.HttpService:JSONEncode(out)
