-- Change only tested density and rebound values. Compute on unparented copies,
-- then check the correspondence before writing any actual physical property.
local function installRide(ids,commit,settings)
 session.rideEdits=session.rideEdits or {}
 local changes,rows={},{}
 local function properties(p)
  local q=p.CurrentPhysicalProperties
  return {q.Density,q.Friction,q.Elasticity,q.FrictionWeight,q.ElasticityWeight,q.AcousticAbsorption}
 end
 local function different(a,b)
  for k,v in a do if b[k]~=v then return true end end
  return false
 end
 for _,id in ids do
  local m
  for _,obj in lib:GetChildren() do
   if obj:GetAttribute("StockId")==id then assert(not m) m=obj end
  end
  local setting=settings and assert(settings[id])
  assert(m and not changes[id] and m:GetAttribute("StockBuild")==1)
  assert(m:GetAttribute("StockId")==id and not m:GetAttribute("RideBalance") and not session.rideEdits[id])
  if commit then assert(m:GetAttribute("RailMeshVersion")==1) end
  local clone=m:Clone()
  local result=if setting then adjustTrial(clone,setting) else assert(balance(clone))
  local orig,adjusted=m:GetDescendants(),clone:GetDescendants()
  assert(#orig==#adjusted)
  local edit={m=m,list={}}
  changes[id]=edit
  local mass1,mass2=0,0
  for i,p in orig do
   local q=adjusted[i]
   assert(q.Name==p.Name and q.ClassName==p.ClassName,"Clone order changed")
   if not p:IsA("BasePart") then continue end
   assert((p.Position-q.Position).Magnitude<.001 and p.Size==q.Size)
   if not p.Massless then mass1+=p.Mass mass2+=q.Mass end
   local pre,after=properties(p),properties(q)
   if different(pre,after) then
    assert(not p.Massless and not p:GetAttribute("RailMeshFaces"))
    local wheel=p.Name=="Wheel Collide" or p.Name=="Collider" or p.Name=="N5bGlider"
    if setting and setting:find("^coach") then
     assert(id=="stock-090" and (p.Name=="Wheel Holder" or p.Name=="Wheel Collide"))
    elseif setting=="rboxCab" then
     assert(id=="stock-004" and p.Name=="N5bGlider" and p.CanCollide and p.Transparency==1)
     assert(p:IsA("Part") and p.Shape==Enum.PartType.Cylinder and pre[1]==after[1] and pre[2]==after[2])
     assert(p.CollisionGroup=="train" and after[3]==0 and after[5]==100)
    elseif setting=="rebound" then
     assert(wheel and p.CanCollide and p.Shape==Enum.PartType.Cylinder and pre[1]==after[1])
    elseif setting and (setting:find("^truck%d%d$") or setting:find("^boxes%d%d$") or setting:find("^allbox%d%d$")) then
     local allowed={["Truck Holder"]=true,["Truck Frames"]=true,["Swivel Part"]=true,Body=true,DetailMass=true,
      ["Body (Outside Paint)"]=true,Part=true,Accents=true,Union=true}
     assert(allowed[p.Name] and pre[3]==after[3] and pre[5]==after[5])
    else
     assert(not setting and (wheel or p.Name=="AHandle" or p.Name=="Truck Holder"))
    end
    assert(pre[2]==after[2] and pre[4]==after[4] and pre[6]==after[6] and after[1]>0)
    if not wheel then assert(pre[3]==after[3] and pre[5]==after[5]) end
    if pre[3]~=after[3] or pre[5]~=after[5] then assert(wheel and after[3]==0 and after[5]==100) end
    table.insert(edit.list,{part=p,old=p.CustomPhysicalProperties,new=q.CustomPhysicalProperties,target=after})
   end
  end
  clone:Destroy()
  result.changed=#edit.list result.beforeMass=mass1 result.afterMass=mass2
  result.id=id
  assert(#edit.list>0 and math.abs(mass1-mass2)<.25)
  if setting=="rboxCab" then assert(#edit.list==4 and result.wheels==4) end
  table.insert(rows,result)
 end
 if commit then
  local ok,err=pcall(function()
   for _,entry in changes do
    for _,edit in entry.list do
     edit.part.CustomPhysicalProperties=edit.new
     assert(not different(properties(edit.part),edit.target))
    end
    entry.m:SetAttribute("RideBalance",1)
   end
  end)
  if not ok then
   for _,entry in changes do
    for _,edit in entry.list do edit.part.CustomPhysicalProperties=edit.old end
    entry.m:SetAttribute("RideBalance",nil)
   end
   error(err)
  end
  for id,entry in changes do session.rideEdits[id]=entry end
 end
 return json:JSONEncode(rows)
end
