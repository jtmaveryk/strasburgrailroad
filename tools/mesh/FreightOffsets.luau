-- Return a reversible change list. Move only the lengthwise offset of the attachment.
-- Never change a contact shape, rope length, existing weld, script or signal.
local function orientMounts(m,commit,inset)
 local id=m:GetAttribute("StockId")
 local expected={["stock-032"]=8,["stock-033"]=10,["stock-098"]=4}
 local changes,log={},{}
 assert(expected[id])
 for _,car in m:GetChildren() do
  if not car:IsA("Model") then continue end
  local ends={}
  for _,v in car:GetDescendants() do
   if v:IsA("BasePart") and v:GetAttribute("StockCoupler") then table.insert(ends,v) end
  end
  assert(#ends==2)
  for i,v in ends do
   local a=v.Attachment local r=v.RopeConstraint
   local away=(v.Position-ends[3-i].Position).Unit
   local before=(a.WorldPosition-v.Position):Dot(away)
   if before>0 then continue end
   local orig=a.Position
   local new=Vector3.new(orig.X,orig.Y,if inset then inset else -orig.Z)
   local correct=v.CFrame:VectorToWorldSpace(new):Dot(away)
   assert(v.Name=="Connect" and v.CanTouch and not v.CanCollide and r.Enabled
      and a==r.Attachment0 and a==r.Attachment1 and math.abs(r.Length-.996)<.001)
   assert(before<-.32 and before>-.33 and math.abs(orig.Z-.325)<.001 and math.abs(correct+(inset or -.325))<.003 and math.abs(orig.Y)<.01)
   table.insert(changes,{a,new})
   table.insert(log,{id=id,car=car.Name,position={v.Position.X,v.Position.Y,v.Position.Z},before=before,
     after=correct,targetZ=new.Z,offset={orig.X,orig.Y,orig.Z},length=r.Length})
  end
 end
 assert(expected[id]==#changes)
 if commit then for _,pair in changes do pair[1].Position=pair[2] end end
 return log
end
-- Run on the matching converted library only. Preserve the original attachment in an attribute.
local function updateOffsets(selected,commit)
 local planned,reports,rows={},{},0
 for _,m in lib:GetChildren() do
  local id=m:GetAttribute("StockId")
  local setting=selected[id]
  if setting==nil then continue end
  assert(setting==true or (type(setting)=="number" and setting>=0 and setting<.25))
  assert(m:GetAttribute("StockBuild")==1 and m:GetAttribute("RailMeshVersion")==1)
  local report=orientMounts(m,false,if setting==true then nil else setting)
  rows+=1
  for _,item in report do
   local hit
   for _,p in m:GetDescendants() do
    if p:IsA("BasePart") and p:GetAttribute("StockCoupler") and (p.Position-Vector3.new(table.unpack(item.position))).Magnitude<.01 then
     assert(not hit) hit=p
    end
   end
   assert(hit and not hit.Attachment:GetAttribute("OriginalCouplerPosition"))
   local a=hit.Attachment
   local old=Vector3.new(table.unpack(item.offset))
   assert(a.Position==old and a==hit.RopeConstraint.Attachment1 and a==hit.RopeConstraint.Attachment0)
   table.insert(planned,{a,old,Vector3.new(old.X,old.Y,item.targetZ)})
   table.insert(reports,item)
  end
 end
 local count=0 for _ in selected do count+=1 end assert(count==rows and rows>=1)
 if commit then
  local ok,why=pcall(function()
   for _,change in planned do
    local a,original,destination=table.unpack(change)
    a:SetAttribute("OriginalCouplerPosition",original)
    a.Position=destination
    assert((a.Position-destination).Magnitude<.0001)
   end
  end)
  if not ok then
   for _,change in planned do change[1].Position=change[2] change[1]:SetAttribute("OriginalCouplerPosition",nil) end
   error(why)
  end
 end
 return json:JSONEncode(reports)
end
