local function measure(lib)
 local result={}
 for _,m in lib:GetChildren() do
  local id=m:GetAttribute("StockId") local i=tonumber(id:sub(7))
  if not table.find({4,18,19,20,26,28,29,32,33,56,58,61,90,98},i) then continue end
  local data={id=id,cars={}}
  table.insert(result,data)
  for _,car in m:GetChildren() do if car:IsA("Model") then
   local ride={name=car.Name,ends={},hinges={},parts={},lowest=math.huge,body=0}
   table.insert(data.cars,ride)
   local function title(p) return p:GetFullName():sub(#car:GetFullName()+2) end
   for _,p in car:GetDescendants() do
    if p:IsA("BasePart") then
     if p:GetAttribute("StockCoupler") then table.insert(ride.ends,{p.Position.X,p.Position.Y,p.Position.Z,p.RopeConstraint.Length}) end
     if not p.Massless and p.Size.Magnitude>25 and p.Name~="DetailMass" then ride.body+=1 end
     if not (p:IsA("Part") and p.CanCollide and p.Shape==Enum.PartType.Cylinder and (p.Name=="Wheel Collide" or p.Name=="Collider" or p.Name=="N5bGlider") and p.Size.Y<5) then continue end
     ride.lowest=math.min(ride.lowest,p.Position.Y-p.Size.Y/2)
     table.insert(ride.parts,{p.Name,p.Position.X,p.Position.Y,p.Position.Z,p.Size.X,p.Size.Y,p.Size.Z,p.Massless,p.Mass,p.CurrentPhysicalProperties.Density,p.Parent.Name,p.CFrame.RightVector.Z})
    elseif p:IsA("HingeConstraint") and p.Attachment0 and p.Attachment1 and i==90 then
     local a,b=p.Attachment0.Parent,p.Attachment1.Parent
     table.insert(ride.hinges,{title(a),title(b),a.Parent==b.Parent,a.Parent.Parent==b.Parent,p.ActuatorType.Name,a.Mass,b.Mass,a.Massless,b.Massless,p.Enabled})
    end
   end
   table.sort(ride.parts,function(a,b) return a[2]<b[2] end)
   if ride.lowest==math.huge then ride.lowest=-999 end
   ride.unpaired={}
   for j,p in ride.parts do
    if j%2==1 and ride.parts[j+1] then local z=ride.parts[j+1]
     if math.abs(z[2]-p[2])>.5 or math.abs(z[4]-p[4])<4 then table.insert(ride.unpaired,j) end
    end
   end
   ride.centerX=(ride.ends[1][1]+ride.ends[2][1])*.5
  end end
  table.sort(data.cars,function(a,b) return a.centerX>b.centerX end)
 end
return result
end
