-- Edit after a successful trial. Match visible geometry exactly. Retain the
-- original full CFrame on each hidden contact for individual reversal.
local function installCentres(ids, commit)
 local planned={}
 local adjusted={}
 for _,id in ids do
  assert((id=="stock-004" or id=="stock-061") and not adjusted[id])
  local found
  for _,m in lib:GetChildren() do
   if m:GetAttribute("StockId")==id then assert(not found) found=m end
  end
  assert(found and found:GetAttribute("RailMeshVersion")==1 and found:GetAttribute("StockBuild")==1)
  local copy=found:Clone()
  local test=centerBoxcars(copy)
  local ref,now=found:GetDescendants(),copy:GetDescendants()
  local rows={}
  local shifting={}
  for i,p in ref do
   local clone=now[i]
   assert(p.Name==clone.Name and p.ClassName==clone.ClassName)
   if not p:IsA("BasePart") or p.CFrame==clone.CFrame then continue end
   local delta=clone.Position-p.Position
   assert(p.Name=="Collider" and p.Shape==Enum.PartType.Cylinder and p.Anchored and p.Transparency==1)
   assert(not p:GetAttribute("OriginalAxleContact") and p.CanCollide and p.CanTouch and not p.Massless)
   assert(p.Size==clone.Size and p.CFrame.Rotation==clone.CFrame.Rotation)
   assert(delta.X==0 and delta.Y==0 and delta.Z>.415 and delta.Z<.421)
   local function v(x) return {x.X,x.Y,x.Z} end
   table.insert(rows,{index=i,old=v(p.Position),new=v(clone.Position),mass=p.Mass})
   table.insert(planned,{part=p,old=p.CFrame,new=clone.CFrame})
   shifting[p]=true
  end
  for _,j in ref do
   if j:IsA("JointInstance") or j:IsA("WeldConstraint") then
    assert(not shifting[j.Part0] and not shifting[j.Part1])
   end
  end
  assert(#rows==test.changed)
  adjusted[id]={count=#rows,average=test.average,contacts=rows}
  copy:Destroy()
 end
 if commit then
  local ok,err=pcall(function()
   for _,r in planned do
    r.part:SetAttribute("OriginalAxleContact",r.old)
    r.part.CFrame=r.new
    assert((r.new.Position-r.part.Position).Magnitude<.00001)
   end
  end)
  if not ok then
   for _,r in planned do r.part.CFrame=r.old r.part:SetAttribute("OriginalAxleContact",nil) end
   error(err)
  end
 end
 return json:JSONEncode(adjusted)
end
