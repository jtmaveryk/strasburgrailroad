local root=game.ServerStorage.RailroadStock
local preview=require(game.ServerScriptService.StockPreview)
local out={}
for _,m in root:GetChildren() do
 if not m:GetAttribute("StockBuild") then continue end
 local t=os.clock()
 local p=preview.get(m)
 local n=(os.clock()-t)*1000
 local parts,bad=0,0
 for _,o in p:GetDescendants() do
  if o:IsA("BasePart") then parts+=1 if o.CanCollide or o.CanTouch or not o.Anchored then bad+=1 end
  elseif not (o:IsA("DataModelMesh") or o:IsA("Decal") or o:IsA("SurfaceAppearance")) then bad+=1 end
  if #o:GetTags()>0 then bad+=1 end
 end
 local size=p:GetAttribute("Bounds")
 local x,z=size.X,size.Z
 table.insert(out,{m.Name,parts,bad,n,math.round(x),math.round(z),p:GetAttribute("StockId"),#p:GetDescendants()})
 p:Destroy()
 task.wait()
end
return game.HttpService:JSONEncode(out)
