-- Physics candidates are only tested on a detached copy of the indicated rolling stock.
-- Centering trials move only invisible RBOX or lounge car wheel contacts. Friction trials
-- affect the N5b. Neither trial touches visible geometry, motors or network ownership.
local function centerBoxcars(copy)
 local lounge=copy:GetAttribute("StockId")=="stock-061"
 local wheels=0
 local total=0
 local seen=0
 for _,car in copy:GetChildren() do
  if car.Name~=(if lounge then 'SRC "Cinder Catcher" Lounge Car' else "RBOX 50FT w/ regen") or not car:IsA("Model") then continue end
  local contacts={}
  local gliders={}
  local center,axle=0,0
  for _,p in car:GetDescendants() do
   if not p:IsA("Part") or not p.CanCollide then continue end
   if p.Name=="Glider" then
    table.insert(gliders,p)
    center+=p.Position.Z
   elseif p.Name=="Collider" then
    assert(p.Anchored and p.Transparency==1 and p.Shape==Enum.PartType.Cylinder
       and p.Size:FuzzyEq(Vector3.new(1.9,3.7,3.7),.001) and not p.Massless and #p:GetChildren()==0)
    table.insert(contacts,p)
    axle+=p.Position.Z
   end
  end
  assert(#gliders==2 and #contacts==8)
  local shift=center/2-axle/8
  assert(shift>.415 and shift<.421 and math.abs(gliders[1].Position.Z-gliders[2].Position.Z)<.003)
  for _,p in contacts do
   assert(math.abs(math.abs(p.Position.Z-axle/8)-3.2)<.002)
   p.CFrame+=Vector3.new(0,0,shift)
   total+=shift
   wheels+=1
  end
  seen+=1
 end
 assert(seen==(if lounge then 1 else 3) and wheels==8*seen)
 return {changed=wheels,average=total/wheels}
end
local function adjustTrial(copy,setting)
 local id=copy:GetAttribute("StockId")
 assert(copy and not copy.Parent and not copy:FindFirstChildWhichIsA("VehicleSeat",true))
 local trucks,wheels,total,delta=0,0,0,0
 local requested=setting
 local aligned
 if setting=="rboxAlign" or setting=="rboxCenter" or setting=="rboxAlignedSoft" then
  assert((id=="stock-004" or (id=="stock-061" and setting=="rboxCenter")) and not copy:GetAttribute("RideBalance"))
  aligned=centerBoxcars(copy)
  if setting=="rboxCenter" then return {id=id,setting=setting,trucks=0,wheels=0,moved=0,massError=0,aligned=aligned} end
  setting=if setting=="rboxAlignedSoft" then "rboxSoft" else "rboxCab"
 end
 local function soft(p,value,friction)
  local f=p.CurrentPhysicalProperties
  local old=p.Mass
  p.CustomPhysicalProperties=PhysicalProperties.new(value or f.Density,friction or f.Friction,0,f.FrictionWeight,100,f.AcousticAbsorption)
  wheels+=1
  return p.Mass-old
 end
 if setting=="coach" or setting=="coach05" or setting=="coach08" then
  local share=if setting=="coach05" then .05 elseif setting=="coach08" then .08 else .03
  assert(id=="stock-090" and not copy:GetAttribute("RideBalance"))
  for _,holder in copy:GetDescendants() do
   if holder.Name~="Wheel Holder" or not holder:IsA("BasePart") then continue end
   assert(not holder.Massless and holder.Mass>25000 and holder.Transparency==1)
   local hits,mass={},0
   for _,o in holder.Parent:GetDescendants() do
    if o.Name=="Wheel Collide" and o:IsA("Part") then
     assert(o.Shape==Enum.PartType.Cylinder and o.CanCollide and not o.Massless)
     table.insert(hits,o)
     mass+=o.Mass
    end
   end
   assert(#hits==4 or #hits==6)
   local base=holder.Mass
   local scale=1+base*share/mass
   local extra=0
   for _,p in hits do
    extra+=soft(p,math.min(100,p.CurrentPhysicalProperties.Density*scale))
   end
   local f=holder.CurrentPhysicalProperties
   holder.CustomPhysicalProperties=PhysicalProperties.new(f.Density*(1-extra/base),f.Friction,
      f.Elasticity,f.FrictionWeight,f.ElasticityWeight,f.AcousticAbsorption)
   delta+=math.abs(holder.Mass-base+extra)
   total+=extra
   trucks+=1
  end
  assert(trucks==8 and wheels==40 and delta<.05)
 elseif setting=="truck12" or setting=="truck25" or setting=="truck05" or setting=="boxes12" or setting=="boxes08" or setting=="allbox08" or setting=="allbox12" then
  local expected={["stock-098"]=5,["stock-032"]=4,["stock-033"]=5}
  local cv=setting:sub(1,6)=="allbox"
  local boxOnly=setting:sub(1,5)=="boxes" or cv
  if boxOnly then assert(id=="stock-098") expected[id]=if cv then 3 else 2 end
  assert(expected[id] and not copy:GetAttribute("RideBalance"))
  local fraction=assert(tonumber(setting:sub(-2)))/100
  local function add(part,surplus)
   assert(not part.Massless)
   local f,old=part.CurrentPhysicalProperties,part.Mass
   local density=math.min(100,f.Density*(1+surplus/old))
   assert(density>0)
   part.CustomPhysicalProperties=PhysicalProperties.new(density,f.Friction,f.Elasticity,f.FrictionWeight,f.ElasticityWeight,f.AcousticAbsorption)
   return part.Mass-old
  end
  for _,car in copy:GetChildren() do
   if not car:IsA("Model") then continue end
   local holders,body={},nil
   for _,p in car:GetDescendants() do
    if not p:IsA("BasePart") then continue end
    if p.Name=="Swivel Part" or p.Name=="Truck Holder" then
     table.insert(holders,p)
    elseif not p.Massless and not p:FindFirstAncestor("Truck") and not p:FindFirstAncestor("Truck ")
        and not p:FindFirstAncestor("Axle") and (not body or p.Mass>body.Mass) then
     body=p
    end
   end
   assert(#holders==2 and body)
   if cv and holders[1].Name=="Swivel Part" and holders[1].Massless then
    assert(holders[2].Massless and body.Name=="Union" and body.Parent.Name=='SRC Vintage Set "CV" Boxcar')
    local applied=0
    local amount=body.Mass*fraction/4
    for _,pivot in holders do
     local count=0
     for _,p in pivot.Parent:GetDescendants() do
      if p.Name~="Truck Frames" then continue end
      assert(p:IsA("UnionOperation") and not p.Massless and p.Mass>60 and p.Mass<70 and p.CanCollide)
      applied+=add(p,amount)
      count+=1
     end
     assert(count==2)
    end
    local removed=add(body,-applied)
    trucks+=2
    total+=applied
    delta+=math.abs(removed+applied)
    continue
   end
   if boxOnly and (holders[1].Name~="Swivel Part" or holders[1].Massless) then continue end
   -- Leave the light flat and the legacy massless swivels as authored.
   if id=="stock-098" and (holders[1].Massless or body.Mass<2000) then
    assert((holders[1].Massless and holders[2].Massless) or body.Name=="Deck")
    continue
   end
   assert(not holders[1].Massless and not holders[2].Massless and not holders[1].CanCollide and not holders[2].CanCollide)
   assert(math.abs(holders[1].Mass-holders[2].Mass)<.1)
   assert(body.Position.Y>holders[1].Position.Y and body.Position.Y>holders[2].Position.Y)
   local amount=body.Mass*fraction/2
   local applied=add(holders[1],amount)+add(holders[2],amount)
   local removed=add(body,-applied)
   trucks+=2
   total+=applied
   delta+=math.abs(removed+applied)
  end
  assert(trucks==expected[id]*2 and delta<.1)
 elseif setting=="rboxCab" or setting=="rboxBase" or setting=="rboxAll" or setting=="rboxGuide" or setting=="rboxWheel" or setting=="rboxSoft" or setting=="rboxTread" then
  assert(id=="stock-004" and not copy:GetAttribute("RideBalance"))
  local counts={N5bGlider=0,Glider=0,Collider=0}
  for _,p in copy:GetDescendants() do
   if not p:IsA("Part") or not p.CanCollide or counts[p.Name]==nil then continue end
   assert(p.Shape==Enum.PartType.Cylinder and not p.Massless and p.Transparency==1)
   counts[p.Name]+=1
   if (setting=="rboxCab" or setting=="rboxSoft" or setting=="rboxTread") and p.Name~="N5bGlider" then continue end
   if setting=="rboxBase" and p.Name=="N5bGlider" then continue end
   if setting=="rboxGuide" and p.Size.Y<5 then continue end
   if setting=="rboxWheel" and p.Size.Y>=5 then continue end
   local lowFriction=setting=="rboxTread" or (setting=="rboxSoft" and p.Size.Y>=5)
   delta+=math.abs(soft(p,nil,if lowFriction then .02 else nil))
  end
  assert(counts.N5bGlider==4 and counts.Glider==6 and counts.Collider==24 and delta<.001)
 elseif setting=="rebound" then
  local whitelist={["stock-058"]=32,["stock-090"]=40,["stock-028"]=24,["stock-032"]=32,
     ["stock-033"]=40,["stock-098"]=40,["stock-018"]=24,["stock-019"]=40,["stock-020"]=32}
  assert(whitelist[id])
  for _,p in copy:GetDescendants() do
   if p:IsA("Part") and p.CanCollide and p.Shape==Enum.PartType.Cylinder and p.Size.Y<5 and
     (p.Name=="Wheel Collide" or p.Name=="Collider") then
    delta+=math.abs(soft(p))
   end
  end
  assert(wheels==whitelist[id] and delta<.05)
 else
  error("Unknown candidate")
 end
 return {id=id,setting=requested,aligned=aligned,trucks=trucks,wheels=wheels,moved=total,massError=delta}
end
