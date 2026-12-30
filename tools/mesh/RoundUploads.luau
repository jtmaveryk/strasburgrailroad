local function vec(v) return {v.X,v.Y,v.Z} end
local function upload(job)
 assert(game.CreatorType==Enum.CreatorType.Group and game.CreatorId==445190 and game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
 local index=w:FindFirstChild("UploadRecords")
 if not index then index=Instance.new("Folder") index.Name="UploadRecords" index.Parent=w end
 local receipt=index:FindFirstChild(job.key)
 if receipt then return json:JSONDecode(receipt.Value) end
 assert(job.preflight and job.preflight.faces==job.triangles and job.triangles<=15800)
 assert(job.receipt and job.receipt.group==445190 and job.name~=job.receipt.name)
 local mesh,lo,hi=generate(job)
 assert(#mesh:GetVertices()==job.preflight.vertices and #mesh:GetFaces()==job.preflight.faces and (lo-job.preflight.lo).Magnitude<.003 and (hi-job.preflight.hi).Magnitude<.003)
 local record={key=job.key,name=job.name,group=445190,triangles=job.triangles,vertices=#mesh:GetVertices(),parts=(job.sourceParts or #job.list),size=vec(hi-lo),offset=vec((lo+hi)*.5)}
 assert(job.name:match("^Strasburg Railroad ") and #job.name<=50)
 local ref=Instance.new("StringValue") ref.Name=job.key ref.Value=json:JSONEncode(record) ref.Parent=index
 local ok,asset=pcall(function()
  return assets:CreatePlatformContentAsync(mesh,Enum.AssetType.Mesh,{
   Name=job.name,Description=job.description or "Railway rolling stock detail for Strasburg Railroad, The Last Spike.",
   CreatorType=Enum.AssetCreatorType.Group,CreatorId=445190})
 end)
 mesh:Destroy()
 if ok then record.uri=asset.Uri record.id=asset.Uri:match("^rbxassetid://(%d+)")
 else
  record.error=if type(asset)=="table" then asset.Code else "Studio"
  record.message=if type(asset)=="table" then asset.Message else tostring(asset)
  if type(asset)=="table" then record.retry=asset.RetryAfter record.retryable=asset.Retryable end
 end
 ref.Value=json:JSONEncode(record)
 return record
end
local function startBatch(indices)
 assert(not session.delivery.running and not session.delivery.error and session.delivery.complete==#session.delivery.items,"Wait for earlier batch")
 assert(not session.roundPlan.test.active and #session.roundPlan.test.errors==0)
 local state=session.roundDelivery
 assert(not state or not state.running,"Upload batch already active")
 local plan=session.roundPlan
 local status={running=true,since=os.time(),items=indices,complete=0,throttle=0}
 session.roundDelivery=status
 task.spawn(function()
  local ok,err=pcall(function()
   for k,i in indices do
    if status.stop then break end
    assert(plan==session.roundPlan,"Plan changed")
    local j=plan.unique[i]
    status.current=i status.name=j.name
    local attempt=0
    while true do
     local r=upload(j)
     if r.id then
      assert(r.name==j.name and r.group==445190 and r.triangles==j.triangles and r.parts==(j.sourceParts or #j.list))
      status.complete=k
      break
     end
     if r.error=="RateLimited" or (r.error=="UploadFailed" and r.retryable==true) then
      attempt+=1 assert(attempt<=5,"Temporary upload failure "..j.name)
      local delayTime=if r.error=="RateLimited" then (tonumber(r.retry) or 65)+2 else 6*attempt
      status.throttle+=1 status.waiting=os.time()+delayTime
      task.wait(delayTime) status.waiting=nil
      local receipt=w.UploadRecords:FindFirstChild(j.key)
      if receipt then
       local check=json:JSONDecode(receipt.Value)
       assert(not check.id and check.error==r.error and (check.error=="RateLimited" or check.retryable==true))
       receipt:Destroy()
      end
     else
      error("Upload paused "..tostring(r.error).." "..tostring(r.message).." for "..j.name)
     end
    end
    if k%12==0 then game:GetService("ChangeHistoryService"):SetWaypoint("Track railroad mesh asset IDs") end
    task.wait(1.55)
   end
  end)
  if not ok then status.error=tostring(err) end
  status.running=false status.finished=os.time()
  game:GetService("ChangeHistoryService"):SetWaypoint("Track railroad mesh asset IDs")
 end)
 return #indices
end
local function array3(arr) return Vector3.new(arr[1],arr[2],arr[3]) end
local service=game:GetService('AssetService')
local function fetchMesh(j,skipOwner)
 local ref=assert(w.UploadRecords:FindFirstChild(j.key),"Missing receipt "..j.name)
 local record=json:JSONDecode(ref.Value)
 assert(record.id and record.group==445190 and record.name==j.name and record.key==j.key and record.parts==(j.sourceParts or #j.list) and record.triangles==j.triangles)
 assert(game.CreatorType==Enum.CreatorType.Group and game.CreatorId==445190 and game.PlaceId==5690559708)
 session.verified=session.verified or {}
 local ready=session.verified[j.key]
 if ready then return ready end
 if not skipOwner then
  local info=game:GetService("MarketplaceService"):GetProductInfoAsync(tonumber(record.id))
  assert(info.AssetTypeId==4 and info.Creator.CreatorType=="Group" and info.Creator.CreatorTargetId==445190 and info.Name==j.name,"Invalid asset "..record.id)
 end
 local content=Content.fromUri("rbxassetid://"..record.id)
 local mesh=service:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Automatic})
 local size=array3(record.size)
 local offset=array3(record.offset)
 assert((mesh.MeshSize-size).Magnitude<.018 and mesh.MeshId:match("%d+")==record.id,"Mesh size or id mismatch for "..record.id)
 local raw=service:CreateEditableMeshAsync(content)
 local num=#raw:GetFaces()
 local errorSize=(raw:GetSize()-size).Magnitude
 local errorCenter=(raw:GetCenter()-offset).Magnitude
 local palette={}
 for _,id in raw:GetColors() do
  local k=raw:GetColor(id):ToHex()
  palette[k]=(palette[k] or 0)+1
 end
 raw:Destroy()
 assert(num==j.triangles and errorSize<.018 and errorCenter<.02,"Bad surface "..j.name.." "..num.."/"..j.triangles.." "..errorSize.." "..errorCenter)
 local expected=j.expected or {}
 for _,part in (j.list or {}) do
  if j.tint then break end
  if part.color then expected[colorCode(part.color)]=true
  else
   local surface=getSurface(part.record)
   for _,ci in surface.colors do expected[colorCode(surface.col[ci])]=true end
  end
 end
 if j.direct then for k in palette do assert(expected[k],"Unexpected color "..k) end end
 local colors,missing=0,{}
 for hex in expected do
  colors+=1
  if not palette[hex] then table.insert(missing,hex) end
 end
 assert(#missing==0,"Missing colors "..j.name.." "..table.concat(missing,","))
 mesh.Anchored=true mesh.CanCollide=false mesh.CanTouch=false mesh.CanQuery=false mesh.Massless=true
 if mesh.CollisionFidelity~=Enum.CollisionFidelity.Box then mesh.CollisionFidelity=Enum.CollisionFidelity.Box end
 assert(mesh.CollisionFidelity==Enum.CollisionFidelity.Box or mesh.CollisionFidelity==Enum.CollisionFidelity.Hull,"Unexpected collision hull type "..mesh.CollisionFidelity.Name)
 ready={mesh=mesh,size=size,offset=offset,id=record.id,colors=colors,faces=num,errorSize=errorSize,errorCenter=errorCenter}
 session.verified[j.key]=ready
 return ready
end
local function checkUploaded(indices,verifiedIds)
 local answers={}
 for _,idx in indices do
  local j=session.roundPlan.unique[idx]
  local receipt=json:JSONDecode(w.UploadRecords[j.key].Value)
  local ok,z=pcall(fetchMesh,j,verifiedIds and verifiedIds[receipt.id]==true)
  if ok then
   table.insert(answers,{idx=idx,id=z.id,collision=z.mesh.CollisionFidelity.Name,faces=z.faces,colors=z.colors,sizeError=z.errorSize,offsetError=z.errorCenter})
  else table.insert(answers,{idx=idx,id=receipt.id,error=tostring(z)}) end
  task.wait(.1)
 end
 return json:JSONEncode(answers)
end
