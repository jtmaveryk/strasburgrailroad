local function hopper(model)
 local list={}
 local lo=Vector3.one*math.huge local hi=-lo
 for _,p in model:GetDescendants() do
  if p:IsA("Part") and p.Shape==Enum.PartType.Ball and p.Name=="Part" and p.Parent.Name=="N&W Heavy Coal Hopper" and p.Size.Magnitude<.30 then
   assert(p.Anchored and p.Transparency==0 and #p:GetChildren()==0 and p.Size:FuzzyEq(Vector3.one*.15,.0001))
   table.insert(list,{p=p,cf=p.CFrame,kind="Rivet",size=p.Size})
   lo=lo:Min(p.Position) hi=hi:Max(p.Position)
  end
 end
 assert(#list==393)
 local frame=CFrame.new((lo+hi)*.5)
 return {list=list,frame=frame,triangles=#list*20,name="Strasburg Railroad Coal Hopper Rivets",key="hopper-rivets",tint=list[1].p.Color}
end
local function fitRivets(job,base)
 local function center(items)
  local c=items[1].p.Position
  local d=Vector3.zero
  for _,x in items do d+=(x.p.Position-c) end
  return c+d/#items
 end
 local function rotation(list)
  local v=list[1].p.CFrame.XVector
  local axis=Vector3.new(v.X,0,v.Z).Unit
  return CFrame.fromMatrix(Vector3.zero,axis,Vector3.yAxis)
 end
 local origin=center(base.list)
 local target=center(job.list)
 local rot=rotation(job.list)*rotation(base.list):Inverse()
 for _,angle in {0,math.pi} do
  local tf=CFrame.new(target)*CFrame.Angles(0,angle,0)*rot*CFrame.new(-origin)
  local used,delta={},0
  for _,item in base.list do
   local q=tf*item.p.Position
   local score,index=.03,nil
   for j,candidate in job.list do
    local d=(q-candidate.p.Position).Magnitude
    if d<score and not used[j] then index=j score=d end
   end
   if not index then delta=math.huge break end
   used[index]=true delta=math.max(delta,score)
  end
  if delta<.03 then job.frame=tf*base.frame return delta end
 end
 return false
end
local equipment={
 [1]="475 Excursion",[2]="Santa Fe 576",[3]="89 Black",[4]="Boxcar",[5]="Cagney 3",[6]="Coach 59",[7]="Coach 62",[8]="Coach 65",[9]="Coach 70",
 [10]="Coach 72",[11]="Coach 72",[12]="Coach 96",[13]="Coach 96",[14]="Passenger Cars",[15]="Combine 60",[16]="Combine 60",[17]="Display Engine",
 [18]="Empty Flatcar",[19]="Flatcar",[20]="Paradise Flatcar",[21]="Green Mountain 1",[22]="Green Mountain 2",[23]="Green Mountain 3",
 [24]="Green Mountain 4",[25]="Green Mountain 5",[26]="Half Hourly",[27]="Dolly Train",[28]="Hopper",[29]="Hourly",[30]="475 1999",[31]="Tank Engine",
 [32]="Mixed Freight",[33]="Paradise Freight",[34]="382 2010",[35]="382 2019",[36]="475 2017",[37]="475 2019",[38]="475 2020",[39]="475 Holiday",
 [40]="475 Winter",[41]="Class J 611",[42]="611 Winter",[43]="Class M 475",[44]="Open Car 73",[45]="Open Car 99",[46]="Open Car 99",
 [47]="PRR 1223",[48]="Penn Special",[49]="PRR 3730",[50]="7002 1902",[51]="7002 1939",[52]="PRR 8063",[53]="PRR 9331",[54]="PRR 94",
 [55]="Business Car",[56]="Penn Coaches",[57]="Yard Engine",[58]="Powhatan",[59]="Reading 1887",[60]="90 Classic",[61]="Lounge Car",
 [62]="31 2000",[63]="31 1960s",[64]="31 1980s",[65]="Diesel 33",[66]="Engine 4",[67]="475 1993",[68]="475 1996",[69]="475 2005",
 [70]="475 2013",[71]="475 2014 A",[72]="475 2014 B",[73]="7312",[74]="7312 Holiday",[75]="7312 Winter",[76]="8618",[77]="89",
 [78]="89 Holiday",[79]="89 Winter",[80]="90 1980s",[81]="90 Holiday",[82]="90 Spring",[83]="90",[84]="90 Winter",[85]="911",[86]="89 Spring",
 [87]="GW 90",[88]="GW 90 2013",[89]="Rutland 9194",[90]="Santa Fe Cars",[91]="Silver Star",[92]="Slopeback 90",[93]="Diesel Shunter",
 [94]="Blue Tank",[95]="Blue Tank",[96]="475 Display",[97]="Military 89",[98]="Vintage Freight",[99]="89 Yellow 1",[100]="89 Yellow 2",[101]="89 Yellow 3",
 ["rutland-9194"]="Yard Boxcar",["unnamed-coach"]="Yard Coach",["walnut-hollow"]="Walnut Hollow",["src-7312-tender"]="7312 Tender",["cranky-car"]="Yard Car",
 ["nw-hopper"]="Coal Hopper",["yard-locomotive"]="Yard Locomotive",["yard-tender"]="Yard Tender",["dead-sw9"]="Yard SW9",
 ["museum-srr-89"]="Museum 89",["museum-srr-31"]="Museum 31",["museum-prr-car-1"]="Museum Coach 1",["museum-prr-car-2"]="Museum Coach 2",
 ["museum-steam-1"]="Museum Steam 1",["museum-steam-2"]="Museum Steam 2",["museum-prr-7002"]="Museum 7002",["museum-prr-1223"]="Museum 1223",
 ["museum-strasburg-20"]="Museum Car 20",["museum-strasburg-62"]="Museum Car 62",["museum-los-10"]="Museum Car 10",["museum-adler"]="Museum Adler",
 ["museum-speeders"]="Speeders",["museum-src-33"]="Museum 33",["museum-porta"]="Speeder",["museum-coach"]="Museum Coach",["museum-srr-90"]="Museum 90",
 ["museum-parlor-88"]="Parlor 88",["museum-luxury-of-paradise"]="Parlor Car",["template-3"]="Steam Engine",["template-aem7"]="AEM 7",["template-amtrak"]="Amtrak Coach",["detached-cab"]="Engine Cab"
}
local function equipmentName(id)
 local stock=tonumber(id:match("^stock%-(%d+)$"))
 if equipment[stock or id] then return equipment[stock or id] end
 for key,label in {hopper="Coal Hopper",wagon="Freight Wagon",caboose="Caboose",brickman="Display Car",["yard%-truck"]="Yard Truck",["scrap%-truck"]="Spare Truck"} do
  if id:match("^"..key.."%-") then return label end
 end
 error("Unmapped stock "..id)
end
local function sectionName(g,small)
 local n=g.group.Name:lower()
 if n:find("truck") or n:find("bogie") or n=="bogorb" or n=="trucc" then return small and "Truck Trim" or "Truck" end
 if n:find("wheel") or n:find("axle") or n:find("driver") then return "Wheels" end
 if n:find("piston") or n:find("rod") or n:find("link") then return "Linkage" end
 if n:find("tender") then return small and "Tender Trim" or "Tender" end
 if n:find("cab ") or n=="cab" then return "Cab" end
 if n:find("door") then return "Door" end
 if n:find("coupl") then return "Coupler" end
 if n:find("%f[%a]hopper") and not n:find("coal") then return small and "Hopper Trim" or "Hopper Body" end
 return small and "Trim" or "Body"
end
local function assetName(job,taken)
 local base="Strasburg Railroad "..equipmentName(job.entry.id).." "..sectionName(job.g,job.small)
 if job.entry.id=="stock-004" then
  local name=job.g.group.Name:lower()
  if name:find("n5b") then base="Strasburg Railroad N5B Caboose Body"
  elseif name:find("rbox") then base="Strasburg Railroad 50 Foot Boxcar Body" end
 end
 local index=(taken[base] or 0)+1
 taken[base]=index
 local name=base..(index==1 and "" or " "..index)
 assert(#name<=50 and name:match("^[A-Za-z0-9 ]+$"),name)
 return name
end
-- The effective size of a bare Part can be smaller than Size on a legacy
-- cylinder or ball. A SpecialMesh still uses its own scale and offset.
local function effectiveSize(p)
 if p.ClassName=="Part" and (p.Shape==Enum.PartType.Cylinder or p.Shape==Enum.PartType.Ball) and not p:FindFirstChildWhichIsA("DataModelMesh") then
  return p.ExtentsSize
 end
 return p.Size
end
-- Only rigid, opaque surface details. Never take an anchor, controller, effect,
-- click target, external reference, seat, wheel contact or scripted component.
local shapeNames={Part=true,Union=true,Wedge=true,LineSegment=true,Knob=true,Whitewall=true,Counterweight=true,Journalboxes=true,["Wheel Inside"]=true,Rim=true,Paint=true,CastleNut=true}
local function isCandidate(p,entry,rigid)
 local named=(entry.trimNames and entry.trimNames[p.Name] and p.ClassName=="UnionOperation") or false
 if (not named and not shapeNames[p.Name]) or p.Transparency~=0 or (not rigid and entry.secure[p]) or p.MaterialVariant~="" or (not rigid and not p.Anchored) then return end
 local c=p.ClassName
 if c~="Part" and c~="WedgePart" and c~="UnionOperation" then return end
 if p.Material==Enum.Material.Neon or p.Material==Enum.Material.Glass then return end
 if p.CanCollide and (c~="UnionOperation" or (p.Name~="Union" and not named)) then return end
 for _,tag in p:GetTags() do if tag~="RailFineDetail" then return end end
 for k in p:GetAttributes() do if k~="DetailSize" then return end end
 local mesh
 for _,child in p:GetChildren() do
  if rigid and (child:IsA("Weld") or child:IsA("WeldConstraint") or child:IsA("ManualWeld")) then continue end
  if mesh or not child:IsA("DataModelMesh") then return end
  if child.ClassName=="BlockMesh" then
   mesh="Block"
  elseif child:IsA("SpecialMesh") then
   local a=child.MeshType.Name
   mesh=if a=="Brick" then "Block" elseif a=="Sphere" then "Ball" elseif a=="Wedge" then "Wedge" else nil
  end
  if not mesh or child.VertexColor~=Vector3.one then return end
 end
 local cf,size=p.CFrame,effectiveSize(p)
 local kind=mesh or (if c=="UnionOperation" then "Solid" elseif c=="WedgePart" then "Wedge" else p.Shape.Name)
 if mesh then
  local m=p:FindFirstChildWhichIsA("DataModelMesh")
  if m.Scale:Min(Vector3.zero)~=Vector3.zero then return end
  size=size*m.Scale cf=cf*CFrame.new(m.Offset)
 end
 if kind=="CornerWedge" or math.min(size.X,size.Y,size.Z)<.0008 then return end
 if kind=="Ball" and size.Magnitude<.32 then kind="Rivet" end
 local tiny=if p:HasTag("RailFineDetail") then (p:GetAttribute("DetailSize") or p.Size.Magnitude) else nil
 local color=Vector3.new(p.Color.R,p.Color.G,p.Color.B)
 local record,id,n,orig
 if kind=="Solid" then
  id=session.csg.ids[p]
  record=id and session.csg.cache[id]
  if not record or not record.tris then return end
  n=record.tris or record.n
  if n>15800 or n<4 then return end
  orig=record.n
  if not p.UsePartColor then
   if record.monochrome==nil then
    local data=parse(record.b)
    local one=data.col[data.colors[1]]
    for _,index in data.colors do if (data.col[index]-one).Magnitude>.001 then one=false break end end
    record.monochrome=one
   end
   color=record.monochrome or nil
  end
 elseif kind=="Block" then n=12
 elseif kind=="Wedge" then n=8
 elseif kind=="Rivet" then n=20
 else n=#primitive(kind,size).faces/3 end
 return {p=p,cf=cf,size=size,kind=kind,color=color,record=record,id=id,n=n,original=orig,tiny=tiny,keep=p.CanCollide or rigid==true}
end
-- A mesh represents a single rigid subassembly and one material. Livery
-- variants can share it only after matching every source transform.
local function colorCode(v)
 if not v then return "source" end
 return Color3.new(v.X,v.Y,v.Z):ToHex()
end
local function describe(item,tinted)
 local s=item.size
 local key=(item.id or item.kind).."/"..item.n
 if not tinted then key..="/"..colorCode(item.color) end
 return key
end
local function volume(a)
 local v=a.size
 return v.X*v.Y*v.Z
end
local function anchorOrder(a,b)
 local ma,mb=volume(a),volume(b)
 if ma~=mb then return ma>mb end
 if a.size.Magnitude~=b.size.Magnitude then return a.size.Magnitude>b.size.Magnitude end
 return a.order<b.order
end
local function partition(list,frame,result,limit)
 local n=0
 local lo=Vector3.one*math.huge local hi=-lo
 for _,item in list do
  n+=item.n
  local p=frame:PointToObjectSpace(item.cf.Position)
  lo=lo:Min(p) hi=hi:Max(p)
 end
 if n<=limit or #list==1 then
  table.insert(result,list)
  return
 end
 local s=hi-lo
 local axis=if s.X>=s.Z and s.X>=s.Y then "X" elseif s.Z>=s.Y then "Z" else "Y"
 for _,item in list do item.index=math.round(frame:PointToObjectSpace(item.cf.Position)[axis]*64) end
 table.sort(list,function(a,b)
  if a.index~=b.index then return a.index<b.index end
  return anchorOrder(a,b)
 end)
 local sum,k,best=0,1,math.huge
 for i=1,#list-1 do
  sum+=list[i].n
  local score=math.abs(sum-n*.5)
  if score<best then k=i best=score end
 end
 partition(table.move(list,1,k,1,{}),frame,result,limit)
 partition(table.move(list,k+1,#list,1,{}),frame,result,limit)
end

local function makeJob(e,g,list,small)
 local tint,uniform=list[1].color,true
 local n,remove,solids,before,maxDetail=0,0,0,0,0
 for _,item in list do
  if tint~=item.color then uniform=false end
  n+=item.n
  if item.record then solids+=1 before+=item.original end
  if not item.keep then remove+=1 end
  maxDetail=math.max(maxDetail,item.tiny or 0)
 end
 if not uniform then tint=nil end
 if tint then tint=Color3.new(tint.X,tint.Y,tint.Z) end
 local counts,keys={},{}
 for _,item in list do
  local key=describe(item,tint)
  if not counts[key] then table.insert(keys,key) counts[key]=0 end
  item.signature=key counts[key]+=1
 end
 table.sort(keys)
 local rare,anchor=math.huge,nil
 for _,item in list do
  local f=counts[item.signature]
  if f<rare or (f==rare and anchorOrder(item,anchor)) then rare=f anchor=item end
 end
 for i,k in keys do keys[i]=k.."*"..counts[k] end
 local frame=if #list==1 then anchor.cf else CFrame.new(list[1].cf.Position)*anchor.cf.Rotation
 local center=Vector3.zero
 for _,item in list do center+=(item.cf.Position-frame.Position) end
 frame+=center/#list
 return {g=g,entry=e,list=list,triangles=n,remove=remove,small=small,frame=frame,
    solids=solids,before=before,tint=tint,anchor=anchor,fingerprint=table.concat(keys,";"),
    material=list[1].p.Material,reflectance=list[1].p.Reflectance,detail=small and maxDetail or nil}
end
local function fit(job,source)
 if #job.list~=#source.list or job.triangles~=source.triangles then return false end
 local sample=source.anchor
 local checks=0
 local byKey={}
 for _,item in job.list do
  local group=byKey[item.signature] or {}
  byKey[item.signature]=group group[#group+1]=item
 end
 for _,candidate in byKey[sample.signature] do
  if (candidate.size-sample.size).Magnitude>.004 then continue end
  checks+=1
  if checks>32 then break end
  local rel=candidate.cf*sample.cf:Inverse()
  local frame=rel*source.frame
  local used,delta={},0
  for _,item in source.list do
   local cf=rel*item.cf
   local best,bestError=nil,.016
   for _,other in byKey[item.signature] do
    if used[other] then continue end
    local distance=(cf.Position-other.cf.Position).Magnitude
    if distance>bestError then continue end
    local dsize=(other.size-item.size).Magnitude
    if dsize>.004 then continue end
    local da=math.max((cf.XVector-other.cf.XVector).Magnitude,(cf.YVector-other.cf.YVector).Magnitude)
    local err=distance+dsize*.5+da*item.size.Magnitude*.5
    if err<bestError then best=other bestError=err end
   end
   if not best then delta=math.huge break end
   used[best]=true delta=math.max(delta,bestError)
  end
  if delta<.016 then
   job.frame=frame job.fitError=delta
   return true
  end
 end
 return false
end
-- Some legacy museum assets are already welded. Keep their actual joint
-- endpoints, group only within a connected rigid component, and attach one
-- massless render mesh to that component. No wheels merged across pivots.
local function rigidGroups(entry,limit,consider)
 local edges={}
 local function find(p)
  local q=edges[p]
  if not q then edges[p]=p return p end
  if q~=p then edges[p]=find(q) end
  return edges[p]
 end
 for _,obj in entry.model:GetDescendants() do
  if (obj:IsA("Weld") or obj:IsA("WeldConstraint") or obj:IsA("ManualWeld")) and obj.Enabled then
   local a,b=obj.Part0,obj.Part1
   if a and b and a:IsDescendantOf(entry.model) and b:IsDescendantOf(entry.model) then
    local fa,fb=find(a),find(b)
    if fa~=fb then edges[fb]=fa end
   end
  end
 end
 for _,g in entry.groups do
  local buckets,ordered={},{}
  for i,p in g.parts do
   if p==g.h or not edges[p] then continue end
   local item=isCandidate(p,entry,true)
   if not item then continue end
   local root=find(p)
   local node=buckets[root] or {}
   buckets[root]=node
   local key=p.Material.Name.."/"..math.round(p.Reflectance*100)..tostring(p.Anchored)
   if not node[key] then node[key]={} table.insert(ordered,node[key]) end
   item.order=i item.rigid=true
   table.insert(node[key],item)
  end
  for _,collection in ordered do
   local batches={}
   partition(collection,collection[1].cf,batches,limit)
   for _,list in batches do
    local j=makeJob(entry,g,list,false)
    j.rigid=list[1].p
    if j.solids>0 or #list>3 then consider(j) end
   end
  end
 end
end
local function plan(limit,minimum)
 local result={jobs={},sets={},unique={},skipped={},keys={},names={}}
 local hash=game:GetService("EncodingService")
 local pilot=hopper(session.visuals and session.visuals["stock-032"] and session.visuals["stock-032"].before or session.byId["stock-032"].model)
 local function register(j)
  local key=j.key
  if not key then
   local refs=result.sets[j.fingerprint] or {}
   result.sets[j.fingerprint]=refs
   for _,base in refs do
    if fit(j,base) then key=base.key j.name=base.name break end
   end
   if not key then
    j.name=assetName(j,result.names)
    local lines={j.fingerprint,j.name}
    for _,item in j.list do
     local cf=j.frame:ToObjectSpace(item.cf)
     local f={cf:GetComponents()}
     for i=1,12 do f[i]=math.round(f[i]*2000) end
     table.insert(lines,table.concat(f,",").."/"..tostring(item.size).."/"..item.signature)
    end
    key=hx(buffer.fromstring(hash:ComputeStringHash(table.concat(lines,"|"),Enum.HashAlgorithm.Sha256)),0,12)
    assert(not result.keys[key])
    table.insert(refs,j)
   end
  end
  j.key=key
  local idx=result.keys[key]
  if not idx then
   if j.fingerprint then
    local entries=result.sets[j.fingerprint] or {}
    result.sets[j.fingerprint]=entries
    if not table.find(entries,j) then table.insert(entries,j) end
   end
   table.insert(result.unique,j)
   idx=#result.unique result.keys[key]=idx
   j.uses=0
  end
  j.asset=idx
  result.unique[idx].uses+=1
  table.insert(result.jobs,j)
  table.insert(j.entry.jobs,j)
 end
 -- Lock installed assets first. Match new placements against the actual
 -- upload coordinates, even when a variant precedes the original in the list.
 local bases=session.bases or {}
 session.bases=bases
 if session.plan then
  for _,j in session.plan.unique do
   if session.verified[j.key] and not bases[j.key] then bases[j.key]=j end
  end
 end
 for _,e in session.catalog do
  if not session.locked or not session.locked[e.id] then continue end
  e.jobs={}
  for _,j in session.locked[e.id] do
   assert(session.verified[j.key] and bases[j.key])
   register(table.clone(j))
  end
 end
 for _,set in result.sets do
  for k,j in set do
   local canon=bases[j.key]
   if canon and canon.fingerprint==j.fingerprint then set[k]=canon end
  end
 end
 for m,e in session.catalog do
  if session.locked and session.locked[e.id] then continue end
  e.jobs={}
  local best=nil
  local function consider(j)
   local score=(j.rigid and #j.list or j.remove)+math.max(0,j.before-j.triangles)/310
   if not best or best.score<score then best=j j.score=score end
   if (j.rigid and (#j.list>=4 or j.before-j.triangles>=600)) or j.remove>=minimum or (j.remove>=3 and j.solids>=2 and j.before-j.triangles>600) or j.before-j.triangles>=2000 then
    register(j)
   end
  end
  local hasHopper=e.id:find("hopper") or e.id=="stock-032"
  local reserved={}
  for _,saved in session.tenderJobs or {} do
   if saved.entry==e then
    for _,r in saved.list do reserved[r.p]=true end
    register(table.clone(saved))
   end
  end
  if hasHopper then
   local j=hopper(e.model)
   j.entry=e j.detail=1 j.small=true j.material=j.list[1].p.Material j.reflectance=0
   j.solids=0 j.before=0 j.remove=#j.list
   j.fitError=assert(fitRivets(j,pilot))
   for _,r in j.list do reserved[r.p]=true assert(not e.secure[r.p]) end
   for _,g in e.groups do if g.group==j.list[1].p.Parent then j.g=g break end end
   assert(j.g) register(j)
  end
  if e.id=="museum-srr-90" or e.id=="template-3" or e.id=="museum-porta" then
   rigidGroups(e,limit,consider)
  else
  for _,g in e.groups do
   local bins,order={},{}
   local allAnchored=true
   for _,p in g.parts do if not p.Anchored then allAnchored=false break end end
   if not g.h and not allAnchored then continue end
   local primary
   for i,p in g.parts do
    if reserved[p] then continue end
    local item=isCandidate(p,e)
    if not item then continue end
    item.order=i
    if not primary or anchorOrder(item,primary) then primary=item end
    local k=p.Material.Name.."/"..math.round(p.Reflectance*100)
    if not bins[k] then table.insert(order,k) bins[k]={all={},small={},regular={}} end
    local bin=bins[k]
    table.insert(bin.all,item)
    if item.tiny and item.tiny<=1.5 then table.insert(bin.small,item) else table.insert(bin.regular,item) end
   end
   if not primary then continue end
   table.sort(order)
   local groupFrame=primary.cf
   for _,k in order do
    local bin=bins[k]
    local function dispatch(items,small)
     local batches={}
     partition(items,groupFrame,batches,limit)
     for _,list in batches do
      local j=makeJob(e,g,list,small)
      consider(j)
     end
    end
    if #bin.small>=14 and #bin.regular>=5 then
     dispatch(bin.regular,false) dispatch(bin.small,true)
    else dispatch(bin.all,#bin.regular==0) end
   end
  end
  end
  if #e.jobs==0 then
   if best and (#best.list>=2 or best.solids>=1) then register(best)
   else table.insert(result.skipped,e.id) end
  end
  if m%2==0 then task.wait() end
 end
 session.plan=result
 return result
end
local function summarize(result)
 local n,j,u,drop,old,now,unique,uc,removed,hidden=0,0,#result.unique,0,0,0,0,0,0,0
 local maxFit=0 local dist={}
 local small={}
 for _,job in result.jobs do
  n+=#job.list j+=1 drop+=job.remove old+=job.before now+=job.triangles
  maxFit=math.max(maxFit,job.fitError or 0)
  for _,item in job.list do
   if item.record then if item.keep then hidden+=1 else removed+=1 end end
  end
 end
 for _,job in result.unique do
  unique+=job.triangles uc+=#job.list
  local b=math.floor(job.triangles/1000)
  dist[tostring(b)]=(dist[tostring(b)] or 0)+1
  if job.triangles<300 and #small<7 then table.insert(small,{job.name,#job.list,job.uses}) end
 end
 return {assets=u,instances=j,parts=n,drop=drop,oldSolidTris=old,allTris=now,uniqueTris=unique,uniqueParts=uc,solidRemoved=removed,solidCollision=hidden,maxFit=maxFit,dist=dist,small=small,missing=result.skipped}
end
local function labelParts(indices)
 local known={}
 local alias=session.titleOverrides or {}
 session.titleOverrides=alias
 for _,v in w.UploadRecords:GetChildren() do local info=json:JSONDecode(v.Value) known[info.name]=v.Name end
 local function assign(j,base)
  local label=base local i=1
  while known[label] and known[label]~=j.key do
   i+=1 label=base.." "..i
  end
  assert(#label<=50 and label:match("^Strasburg Railroad [A-Za-z0-9 ]+$"),label)
  known[label]=j.key alias[j.key]=label
 end
 local carNames={["Cagney Coach"]="Cagney Coach",["ATSF Business Coach 1102"]="Santa Fe 1102",["ATSF Passenger Coach 3701"]="Santa Fe 3701",["ATSF Passenger Coach 3703"]="Santa Fe 3703",["ATSF Baggage Car 8303"]="Santa Fe 8303",["Walnut Hollow"]="Walnut Hollow",["William McFarlan"]="McFarlan",["Pleasant View"]="Pleasant View",["Valley View"]="Valley View",["Henry K Long"]="Henry Long",
  ["Susquehanna"]="Susquehanna",["PRR Passenger Coach 3701"]="PRR 3701",["PRR Passenger Coach 3702"]="PRR 3702",["PRR Passenger Coach 3703"]="PRR 3703",
  ["PRR Baggage Car 8303"]="PRR 8303",["PRR Business Coach 1102"]="PRR 1102",["RBOX"]="50 Foot Boxcar",["Cherry Crest"]="Cherry Crest",["CEFX 3 bay"]="CEFX Hopper"}
 local componentNames={["Crosshead E"]="Crosshead E",["Crosshead F"]="Crosshead F",["Reverse Yoke L"]="Reverse Yoke",["Leading"]="Leading Truck",["Eccentric"]="Eccentric",["GUI Drive"]="Cab Trim",["Coupling Rod"]="Coupling Rod",["Connecting Rod"]="Connecting Rod"}
 for _,i in indices do
  local j=session.plan.unique[i]
  if w.UploadRecords:FindFirstChild(j.key) or alias[j.key] then continue end
  local name=j.g.group.Name
  local equipment=equipmentName(j.entry.id):gsub("Green Mountain","GMR")
  local label=j.name:gsub("Green Mountain","GMR")
  for orig,friendly in carNames do
   if name:find(orig,1,true) then label="Strasburg Railroad "..friendly..(j.small and " Trim" or " Body") break end
  end
  if componentNames[name] then label="Strasburg Railroad "..equipment.." "..componentNames[name] end
  if name:find("MainAxle",1,true) then label="Strasburg Railroad "..equipment.." Drive Axle" end
  label=label:gsub("Tender Tender","Tender"):gsub("Truck Truck","Truck")
  assign(j,label)
 end
 for _,j in session.plan.jobs do
  if alias[j.key] then j.name=alias[j.key] end
 end
 local names={}
 for _,i in indices do
  local j=session.plan.unique[i] names[tostring(i)]=j.name
  local region=if j.small then "fine details" else "exterior and structural details"
  j.description="Railway model component for The Last Spike. "..j.name:sub(20).." includes "..region.." from the Strasburg Railroad fleet."
 end
 return json:JSONEncode(names)
end
-- Only named, unattached visual unions reviewed in the original fleet.
-- Allowlist is scoped by vehicle. Keep named collision surfaces as physics.
local function includeTrim()
 local list=json:JSONDecode([==[{"stock-018":["Brakewheels","Ladders/Grab Irons"],"stock-019":["Ladders/Grab Irons","Bulkheads","Brakewheels"],"stock-020":["Ladders/Grab Irons","Bulkheads","Brakewheels"],"stock-051":["Wire","Yellow Stripe","Wheel Insides","Yellow Rings","White Ring","Yellow Stripes"],"stock-052":["Wire","Yellow Stripe","Wheel Insides","Yellow Rings","White Ring","Yellow Stripes"],"stock-053":["Undercarrige","Brakes"],"stock-058":["Undercarriage (Outside Paint)","Wide Door Window Frame","Cushions","Window Frames","Luggage Rack","Handicapped Room Inside Wall","Side Door Frames (Outside Paint)","Doorway (Inside Paint)","Inside Roof (Inside Paint)","End Doors","Light Frames","Steps","Sheath (Outside Paint)","Coupler Frame (Outside Paint)","Small Door 2 Window Frame","Small Door Glides","Electrical Cabinet","Diaphram Frames (Outside Paint)","Undercarriage Detail (Outside Paint)","Step Frames (Outside Paint)","End Door","Step Irons (Outside Paint)","Locker","Small Doors Frame","Small Door 1 Window Frame","Coupler Lever (Outside Paint)","End Door Window Frame","Lockers","Inside Wall (Inside Paint)","Bathroom Inside Walls (Inside Paint)","In-Between Wall (Outside Paint)","Steps (Outside Paint)","Cabinet","End Door Window Frames","Int Wall (Inside Paint)","Inside  Roof (Inside Paint)","End Frame (Outside Paint)","Inside Handicapped Walls (Inside Paint)","Diaphram","Grab Irons (Outside Paint)","End Door Frame","Bathroom Room Inside Walls","Corridor Walls (Inside Paint)","Narrower Doorway (Inside Paint)","Window Frame"],"stock-059":["Diamond Plungus","cylindorb","valvey walvey","tankius maximus","Freight Comes First, Safety Comes Last","Plate For Feet","big box of fire and things","SAND CASTLE BUT WITH CONCRETE","This broke when I unioned it","brake machine broke","shoes of the brakage","Skippy Sized Hooter","Flaming door","Flat as saskatchewan","idk what to name this ngl","gauge gettysburg like forgot to put back on 1278","the hothouse","yo why the sand castle built like that","Zipper","No Power Reverse On The Mainline","I SAW YOU VENT IN ELECTRICAL","Cab Controls I spent no time on"],"stock-060":["pipe orbs","reading6lever","Steps","Brakes","mother cylindrical","thingumajig 3","thingumajig 1","thingumajig 2"],"stock-062":["Wire"],"stock-063":["Wire"],"stock-064":["Wire"],"stock-065":["Undercarrige","Brakes"],"stock-066":["Diamond Plungus","cylindorb","valvey walvey","tankius maximus","Freight Comes First, Safety Comes Last","Plate For Feet","big box of fire and things","SAND CASTLE BUT WITH CONCRETE","This broke when I unioned it","gauge gettysburg like forgot to put back on 1278","shoes of the brakage","Skippy Sized Hooter","brake machine broke","Flaming door","idk what to name this ngl","Flat as saskatchewan","the hothouse","yo why the sand castle built like that","Zipper","No Power Reverse On The Mainline","I SAW YOU VENT IN ELECTRICAL","Cab Controls I spent no time on"],"stock-072":["Eccentric Prop","Inside color","Wire"],"stock-073":["Wire"],"stock-074":["Wire"],"stock-075":["Wire"],"stock-076":["Wire"],"stock-080":["pipe orbs","Steps","Brakes","mother cylindrical","thingumajig 3","Brass","thingumajig 1","thingumajig 2"],"stock-081":["pipe orbs","reading6lever","Steps","Brakes","mother cylindrical","thingumajig 3","thingumajig 1","thingumajig 2"],"stock-082":["pipe orbs","Steps","Brakes","mother cylindrical","thingumajig 3","Brass","thingumajig 1","thingumajig 2"],"stock-083":["pipe orbs","Steps","Brakes","thingumajig 2","thingumajig 3","Brass","thingumajig 1","mother cylindrical"],"stock-084":["pipe orbs","reading6lever","Steps","Brakes","mother cylindrical","thingumajig 3","thingumajig 1","thingumajig 2"],"stock-087":["pipe orbs","Steps","Brakes","mother cylindrical","thingumajig 3","Brass","thingumajig 1","thingumajig 2"],"stock-088":["pipe orbs","Steps","Brakes","mother cylindrical","thingumajig 3","thingumajig 1","thingumajig 2"],"stock-089":["Coupler Frame (Undercarriage)","Wheel Box (Brake Wheel Parts)","Frame (Outside Paint)","Brake Pipe","Deck Frames (Outside Paint)","Ends (Outside Paint)","Lock (Outside Paint)","Ladder (Outside Paint)","Lower Steps (Outside Paint)","Brake Wheel (Brake Wheel Parts)","Pipes (Undercarriage)","Spring Parts","Outer Frame (Outside Paint) ","Steps (Outside Paint)","Truck Parts","Main Door 1 (Outside Paint)","Slides (Outside Paint)","Door Parts 2 (Outside Paint)","Roof Groves (Outside Paint)","Deck (Outside Paint)","Step (Outside Paint)","Frame Sheathes (Outside Paint)","Lock (Outside Paint","Door Parts 1 (Outside Paint)","Main Door 2 (Outside Paint)","Groves (Outside Paint)","Sign (Outside Paint)","Pole Holder (Undercarriage)"],"stock-092":["pipe orbs","Steps","Brakes","mother cylindrical","thingumajig 3","Brass","thingumajig 1","thingumajig 2"],"stock-093":["Wire"],"stock-096":["Eccentric Prop","Inside color","8 Inch Hooter","Wire"],"stock-098":["Piping Tank Small","Wheel Box (Brake Wheel Parts)","Frames","Brake Pipe","Hose Holder (Outside Paint)","Wedges (Undercarriage)","Lock (Outside Paint)","Brake Wheel (Brake Wheel Parts)","Footsteps","Truck Frame","Slides (Outside Paint)","Pole Holders","Lock (Outside Paint","Ladder (Outside Paint)","Pole Holder (Undercarriage)","Main Door 1 (Outside Paint)","Ladder Holder (Outside Paint)","Draft Box","Coupler Frame (Undercarriage)","Frame (Outside Paint)","Main Door 2 (Outside Paint)","Ends (Outside Paint)","Deck Lower","Brake Tanks (Undercarriage)","Lower Steps (Outside Paint)","Pipes (Undercarriage)","Pipe Brakes (Undercarriage)","Spring Parts","Steps (Outside Paint)","Outer Frame (Outside Paint) ","Truck Parts","Roof Groves (Outside Paint)","Door Parts 2 (Outside Paint)","Deck (Outside Paint)","Deck Frames (Outside Paint)","Step (Outside Paint)","Frame Sheathes (Outside Paint)","Body (Outside Paint)","Door Parts 1 (Outside Paint)","Sign (Outside Paint)","Groves (Outside Paint)","Truck Frames","Steps"],"wagon-1":["Hopper Doors"],"wagon-2":["Hopper Doors"],"rutland-9194":["Brake Pipe","Ends (Outside Paint)","Deck Frames (Outside Paint)","Outer Frame (Outside Paint) ","Frame (Outside Paint)","Brake Wheel (Brake Wheel Parts)","Lock (Outside Paint)","Lock (Outside Paint","Lower Steps (Outside Paint)","Roof Groves (Outside Paint)","Wheel Box (Brake Wheel Parts)","Spring Parts","Pipes (Undercarriage)","Steps (Outside Paint)","Truck Parts","Ladder (Outside Paint)","Slides (Outside Paint)","Main Door 1 (Outside Paint)","Sign (Outside Paint)","Main Door 2 (Outside Paint)","Step (Outside Paint)","Frame Sheathes (Outside Paint)","Deck (Outside Paint)","Door Parts 1 (Outside Paint)","Door Parts 2 (Outside Paint)","Groves (Outside Paint)","Coupler Frame (Undercarriage)","Pole Holder (Undercarriage)"],"cranky-car":["Inner","Rims","Bumper"],"yard-locomotive":["Wire"],"dead-sw9":["Wire"],"brickman-1":["Truck Parts","Draft Box","Doors","UnderCarriage","Grab Iron","Wall","Brake Pipes","Truck Frames"],"brickman-2":["Truck Parts","Draft Box","Doors","Wall","Brake Pipes","UnderCarriage","Grab Iron","Truck Frames"],"brickman-3":["Truck Parts","Draft Box","Doors","Grab Iron","UnderCarriage","Wall","Brake Pipes","Truck Frames"],"brickman-4":["Truck Parts","Draft Box","Doors","UnderCarriage","Brake Pipes","Wall","Grab Iron","Truck Frames"],"brickman-5":["Truck Parts","Draft Box","Doors","UnderCarriage","Brake Pipes","Wall","Grab Iron","Truck Frames"],"caboose-09":["Ladder","Chain Bars","Brakes","Leaf Spring","Journal Box Holders","Chimney","Main Frame","Suspension Block"],"caboose-14":["Ladder","Chain Bars","Brakes","Leaf Spring","Journal Box Holders","Chimney","Main Frame","Suspension Block"],"caboose-16":["Draft Box"],"caboose-23":["Ladder","Chain Bars","Brakes","Leaf Spring","Journal Box Holders","Chimney","Suspension Block","Main Frame"],"caboose-24":["Draft Box"],"museum-srr-89":["Hill By UndoneBuilder"],"museum-srr-31":["Locks Part 2","Hill By UndoneBuilder"],"museum-steam-1":["Locks Part 1","Hill By UndoneBuilder","Locks Part 2","Bolt"],"museum-steam-2":["Hill By UndoneBuilder","Locks Part 1","Bolts","Locks Part 2","Bolt"],"museum-prr-7002":["Locks Part 1","Hill By UndoneBuilder","Locks Part 2","Bolt"],"museum-prr-1223":["Locks Part 1","Locks Part 2","Hill By UndoneBuilder","Bolt"],"museum-coach":["Duckbill","Deck Side Sloped","Apron"],"museum-luxury-of-paradise":["Apron","Fancy Railing","Duckbill","Deck Side Sloped","Tablecloth"],"template-amtrak":["windowroundel","windowblack","glass window"]}]==])
 local n=0
 for id,names in list do
  local e=assert(session.byId[id])
  if not session.applied[id] then
   e.trimNames={}
   for _,label in names do e.trimNames[label]=true n+=1 end
  end
 end
 return n
end
