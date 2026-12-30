local r={}
assert(game.PlaceId==5690559708 and game:GetService("RunService"):IsClient() and game:GetService("RunService"):IsStudio())
for _,m in workspace:GetChildren() do
 local id=m:GetAttribute("StockId")
 if id and m:GetAttribute("RailArrivalTrial")=="RailroadStock" then
  local parts,t=0,0
  for _,v in m:GetDescendants() do
   if v:IsA("BasePart") then parts+=1 elseif v:IsA("Texture") then t+=1 end
  end
  r[id]={parts=parts,textures=t,n=#m:GetDescendants(),name=m.Name}
 end
end
return game.HttpService:JSONEncode(r)
