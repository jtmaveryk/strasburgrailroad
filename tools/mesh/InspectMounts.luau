local function survey(lib)
 local result={}
 for _,m in lib:GetChildren() do
  if m:GetAttribute("StockBuild")~=1 then continue end
  local id=m:GetAttribute("StockId")
  local flat={}
  for _,v in m:GetDescendants() do if v:IsA("BasePart") and v:GetAttribute("StockCoupler") then
   local p=v.Parent
   while p.Parent and p.Parent~=m do p=p.Parent end
   local t=flat[p] or {}
   table.insert(t,v) flat[p]=t
  end end
  for car,ends in flat do
   local avg=m:GetPivot().Position
   if #ends==2 then avg=(ends[1].Position+ends[2].Position)*.5
   elseif car:IsA("Model") then avg=car:GetPivot().Position end
   for _,v in ends do
    local a=v.Attachment
    local r=v.RopeConstraint
    local diff=v.Position-avg
    local forward=if diff.Magnitude>.1 then diff.Unit else Vector3.zero
    local d=a.WorldPosition-v.Position
    local cf=v.CFrame
    local width=math.abs(cf.RightVector:Dot(forward))*v.Size.X+math.abs(cf.UpVector:Dot(forward))*v.Size.Y+math.abs(cf.LookVector:Dot(forward))*v.Size.Z
    table.insert(result,{id=id,name=m.Name,car=car.Name,x=v.Position.X,part=v:GetFullName():sub(#m:GetFullName()+2),distance=(v.Position-avg).Magnitude,dx=forward.X,offset=d:Dot(forward),length=r.Length,world={d.X,d.Y,d.Z},localPos=tostring(a.Position),siblings=#ends,solid=v.CanCollide,group=v.CollisionGroup,width=width})
   end
  end
 end return result
end
