local a=game.ServerStorage.FleetWork.Baseline["PRR 3730 K4"]
local b=game.ServerStorage.RailroadStock["PRR 3730 K4"]
local check={}
for _,m in {a,b} do
 local result={}
 for _,o in m:GetDescendants() do
  if o:IsA("BasePart") and math.abs(o:GetMass()-10400)<0.3 then
   table.insert(result,{path=o:GetFullName(),anchored=o.Anchored,mass=o:GetMass(),position=tostring(o.Position),canCollide=o.CanCollide,transparency=o.Transparency})
  end
 end
 table.insert(check,result)
end
return game.HttpService:JSONEncode(check)
