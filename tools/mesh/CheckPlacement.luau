-- Match real, installed centers to the original target frames. Include
-- split refinements by tracking the source frame once per rendered section.
local function captureFrames()
 if session.renderTargets then return session.renderTargets end
 assert(not session.roundInstalled)
 local results,consumed={},{}
 for _,prior in session.offsetsFixed do
  local p,cf,id=prior[1],prior[3],prior[5]
  local asset=p.MeshId:match("%d+")
  if p.Parent then
   assert(p:IsDescendantOf(session.byId[id].model) and not consumed[p])
   table.insert(results,{p,cf,id,asset}) consumed[p]=true
  else
   local newIds=assert(session.replacements[asset],"Missing original section "..id)
   for _,newId in newIds do
    local best,dist=nil,.005
    for _,q in session.byId[id].model:GetDescendants() do
     if not q:IsA("MeshPart") or consumed[q] or not q:GetAttribute("RailMeshParts") or q.MeshId:match("%d+")~=newId then continue end
     local score=(q.Position-cf.Position).Magnitude+(q.CFrame.XVector-cf.XVector).Magnitude+(q.CFrame.YVector-cf.YVector).Magnitude
     if score<dist then best=q dist=score end
    end
    assert(best,"Cannot locate "..newId.." on "..id)
    table.insert(results,{best,cf,id,newId}) consumed[best]=true
   end
  end
 end
 assert(#results==1182)
 session.renderTargets=results
 return results
end
local function checkCenters()
 local cache={}
 for _,v in w.UploadRecords:GetChildren() do
  local r=json:JSONDecode(v.Value)
  if r.id then cache[r.id]=r end
 end
 local seen={}
 local stats={initial=0,recent=0,wheelsets=0,tagged=0,maxCenter=0,maxFrame=0,maxAngle=0,maxSize=0,total=0,meanCenter=0,maxFit=0}
 local function check(p,cf,id,expected)
  assert(p.Parent and not seen[p] and p:IsA("MeshPart") and p.MeshId:match("%d+")==expected and p.Transparency==0,"Lost or duplicate visual "..id)
  seen[p]=true
  local r=assert(cache[expected])
  local offset=Vector3.new(table.unpack(r.offset))
  local size=Vector3.new(table.unpack(r.size))
  local frame=(p.Position-cf.Position).Magnitude
  local angle=math.max((p.CFrame.XVector-cf.XVector).Magnitude,(p.CFrame.YVector-cf.YVector).Magnitude,(p.CFrame.ZVector-cf.ZVector).Magnitude)
  local center=(p.ExtentsCFrame.Position-cf*offset).Magnitude
  local dimension=(p.Size-size).Magnitude
  assert(frame<.005 and angle<.0005 and center<.009 and dimension<.006,id.." geometry check failed "..frame.."/"..angle.."/"..center.."/"..dimension)
  assert(r.group==445190 and p:GetAttribute("RailMeshFaces")==r.triangles and p:GetAttribute("RailMeshParts")==r.parts)
  stats.total+=1 stats.meanCenter+=center
  stats.maxCenter=math.max(stats.maxCenter,center) stats.maxAngle=math.max(stats.maxAngle,angle)
  stats.maxFrame=math.max(stats.maxFrame,frame) stats.maxSize=math.max(stats.maxSize,dimension)
 end
 for _,target in captureFrames() do
  local p,cf,id,original=table.unpack(target)
  assert(p:IsDescendantOf(session.byId[id].model))
  local updated=session.roundInstalled and session.roundInstalled[original]
  check(p,cf,id,if updated then updated.newId else original)
  stats.initial+=1
 end
 for id,ops in session.applied do
  local index=0
  for _,pair in ops.add do
   local p=pair[1]
   if p:IsA("MeshPart") then
    index+=1 local j=ops.entry.jobs[index]
    check(p,j.frame,id,session.verified[j.key].id)
    stats.maxFit=math.max(stats.maxFit,j.fitError or 0)
    stats.recent+=1
   end
  end
  assert(index==#ops.entry.jobs)
 end
 for _,p in workspace["Man Made Objects"]["Yard scrap"]:GetDescendants() do
  if not p:IsA("MeshPart") or p.MeshId:match("%d+")~="118423058516550" then continue end
  assert(p.Anchored and p.Massless and not p.CanCollide and p.Name=="Axle")
  if p:HasTag("_BrushtoolBrushed") then stats.tagged+=1 end
  check(p,p.CFrame,"scrap-axles","118423058516550")
  stats.wheelsets+=1
 end
 assert(stats.wheelsets==61 and stats.tagged==60)
 stats.meanCenter/=stats.total
 return json:JSONEncode(stats)
end
