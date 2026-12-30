-- Stock-765 only. The long rigid driver wheelbase needs more chord clearance
-- than the pivoting trucks. Leave wheel treads and all track parts intact.
local m=game.ServerStorage.RailroadStock["765"]
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local n=0
for _,o in m:GetDescendants() do
 if o:IsA("Part") and o.Name=="Glider" then
  assert(o.CollisionGroup=="train" and o.Shape==Enum.PartType.Cylinder)
  n+=1
 end
end
assert(n==8)
for _,o in m:GetDescendants() do
 if o:IsA("Part") and o.Name=="Glider" then
  local diameter=if o.Parent==m then 5.20 elseif o.Parent.Name:find("Tender truck") then 5.40 else 5.38
  o.Size=Vector3.new(.32,diameter,diameter)
  o.CustomPhysicalProperties=PhysicalProperties.new(1,.018,0,80,10)
 end
end
return n
