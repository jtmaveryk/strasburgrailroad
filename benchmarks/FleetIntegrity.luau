local names={"N&W Class J #611","SRC 90 Present Day","Hourly Coaches","Half Hourly Coaches","Santa Fe Coaches","BoxCar Freight Set","Mixed Freight Set","Empty FlatCar Freight Set Paradise","Mixed Freight Set Paradise","FlatCar Freight Set Paradise"}
local data={}
for _,n in names do
 local v=workspace:FindFirstChild(n)
 if not v then continue end
 local t={parts=0,roots=0,mass=0,loose=0,anchored=0,hinges=0,wheels=0,motors=0,driver={},max=0,height={}}
 local seen={}
 for i,p in v:GetDescendants() do
 if p:IsA("BasePart") then
  t.parts+=1
  if p.Anchored then t.anchored+=1 end
  if p:IsA("VehicleSeat") then table.insert(t.driver,{p.Name,p.MaxSpeed,p.Torque,tostring(p.AssemblyRootPart),p.Position.Y}) end
  if p.Name=="Glider" or p.Name=="Wheel Collide" then t.wheels+=1 table.insert(t.height,p.Position.Y) end
  local root=p.AssemblyRootPart
  if root and not seen[root] then
    seen[root]=true t.roots+=1
    if root.AssemblyMass~=math.huge then t.mass+=root.AssemblyMass t.max=math.max(t.max,root.AssemblyMass) end
    if #root:GetConnectedParts(true)==0 then t.loose+=1 end
  end
 elseif p:IsA("HingeConstraint") then t.hinges+=1 if p.ActuatorType==Enum.ActuatorType.Motor then t.motors+=1 end
 end
 if i%3500==0 then task.wait() end end
 table.sort(t.height)
 t.height={t.height[1],t.height[#t.height]}
 data[n]=t
end
return game.HttpService:JSONEncode(data)
