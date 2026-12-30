assert(game.PlaceId==5690559708 and game.GameId==2011016935 and game.CreatorType==Enum.CreatorType.Group and game.CreatorId==445190 and not game:GetService("RunService"):IsRunning())
local root=game.ServerStorage.RailroadStock
local before="rbxassetid://rbxassetid://8607056688"
local after="rbxassetid://8607056688"
local fixes,seen={},{}
for _,model in root:GetChildren() do
 local id=model:GetAttribute("StockId")
 if id~="stock-059" and id~="stock-066" then continue end
 for _,d in model:GetDescendants() do
  if d:IsA("Decal") and d.Name=="CLW1" and d.Texture==before then
   assert(not seen[id] and not d:GetAttribute("OriginalTrainTexture"))
   seen[id]=true
   table.insert(fixes,d)
  end
 end
end
assert(#fixes==2)
for _,d in fixes do
 d:SetAttribute("OriginalTrainTexture",d.Texture)
 d.Texture=after
 assert(d.Texture==after)
end
return "2 corrected"
