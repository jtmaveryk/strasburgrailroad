-- Run only in the owning place and after approval for this batch.
assert(game.CreatorType==Enum.CreatorType.Group and game.CreatorId==445190)
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local A=game:GetService("AssetService")
local w=assert(_G.Casing765)
w.uris=w.uris or {}
local result={meshes={},maps={}}
local function send(n,obj,kind)
 if w.uris[n] then return w.uris[n] end
 local ok,asset=pcall(function() return A:CreatePlatformContentAsync(obj,kind,{Name="Strasburg Railroad 765 "..n,Description="Nickel Plate Road Berkshire, casing and fittings for Strasburg Railroad.",CreatorType=Enum.AssetCreatorType.Group,CreatorId=445190}) end)
 if not ok then error(n.." "..(if type(asset)=="table" then tostring(asset.Code).." "..tostring(asset.Message) else tostring(asset))) end
 w.uris[n]=asset.Uri
 task.wait(.65)
 return asset.Uri
end
for n,v in w.items do
 local uri=send(n,v.mesh,Enum.AssetType.Mesh)
 result.meshes[n]={uri=uri,old=v.old,faces=v.faces,cf={v.cf:GetComponents()},size={v.size.X,v.size.Y,v.size.Z}}
end
for n,v in w.paint do result.maps[n]=send(n.." enamel",v,Enum.AssetType.Image) end
return game.HttpService:JSONEncode(result)
