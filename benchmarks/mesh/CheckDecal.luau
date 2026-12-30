local run=game:GetService("RunService")
assert(run:IsClient() and run:IsRunning() and run:IsStudio() and game.PlaceId==5690559708)
local d=Instance.new("Decal")
d.Texture="rbxassetid://8607056688"
local test={}
local ok,err=pcall(function()
 game:GetService("ContentProvider"):PreloadAsync({d},function(id,status)
  table.insert(test,{id=id,status=status.Name})
 end)
end)
d:Destroy()
local ok2,raw=pcall(function() return game:GetService("MarketplaceService"):GetProductInfoAsync(8607056688,Enum.InfoType.Asset) end)
local data={trial=ok,reason=if ok then nil else tostring(err):sub(1,120),results=test,product=ok2}
if ok2 then data.name=raw.Name data.typeId=raw.AssetTypeId data.creator=raw.Creator.Name end
return game:GetService("HttpService"):JSONEncode(data)
