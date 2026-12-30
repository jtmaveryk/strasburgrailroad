local m=workspace["SRC 90 Present Day"]
local seen,out={},{}
for _,o in m:GetDescendants() do if o:IsA("BasePart") then local r=o.AssemblyRootPart or o
 if not seen[r] then seen[r]={path=r:GetFullName(),p=r.Position,peak=0,spin=0,d=0,n=0,bad=0,exterior=0,mass=r.AssemblyMass} end
 seen[r].n+=1 if not o:FindFirstAncestor("Valve Gear") then seen[r].exterior+=1 end
end end
local total,passes=0,0
for i=1,100 do
 local hold=false
 for r,row in seen do
  local speed=r.AssemblyLinearVelocity.Magnitude local spin=r.AssemblyAngularVelocity.Magnitude
  row.d=math.max(row.d,(r.Position-row.p).Magnitude)
  row.peak=math.max(row.peak,speed) row.spin=math.max(row.spin,spin)
  if speed>.5 or spin>.25 then row.bad+=1 hold=true end
 end
 if hold then passes+=1 end
 total+=1 task.wait(.075)
end
for r,row in seen do row.p=nil if row.bad>0 then table.insert(out,row) end end
return game.HttpService:JSONEncode({total=total,protected=passes,roots=out})
