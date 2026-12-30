assert(game.PlaceId==5690559708 and game.GameId==2011016935 and game.CreatorType==Enum.CreatorType.Group and game.CreatorId==445190 and not game:GetService("RunService"):IsRunning())
local market=game:GetService("MarketplaceService")
local ids={"431446104","7132769403"}
local found={}
for _,id in ids do
 local ok,data=pcall(function() return market:GetProductInfoAsync(tonumber(id),Enum.InfoType.Asset) end)
 local r={id=id,info=ok,parts={}}
 if ok then r.title=data.Name r.type=data.AssetTypeId end
 for _,m in game.ServerStorage.RailroadStock:GetChildren() do
  for _,o in m:GetDescendants() do
   if o:IsA("MeshPart") and o.MeshId:find(id,1,true) then
    table.insert(r.parts,{id=m:GetAttribute("StockId"),name=o.Name,parent=o.Parent.Name,hit=o.CanCollide,query=o.CanQuery,
     size=tostring(o.Size),transparent=o.Transparency,visible=o.Transparency<1,massless=o.Massless,children=#o:GetChildren()})
   end
  end
 end
 table.insert(found,r)
end
return game.HttpService:JSONEncode(found)
