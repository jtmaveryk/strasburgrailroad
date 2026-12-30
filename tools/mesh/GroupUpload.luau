local function vec(v) return {v.X,v.Y,v.Z} end
local function upload(job)
 assert(game.CreatorType==Enum.CreatorType.Group and game.CreatorId==445190 and game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
 local index=w:FindFirstChild("UploadRecords")
 if not index then index=Instance.new("Folder") index.Name="UploadRecords" index.Parent=w end
 local receipt=index:FindFirstChild(job.key)
 if receipt then return json:JSONDecode(receipt.Value) end
 local mesh,lo,hi=generate(job)
 local record={key=job.key,name=job.name,group=445190,triangles=job.triangles,vertices=#mesh:GetVertices(),parts=#job.list,size=vec(hi-lo),offset=vec((lo+hi)*.5)}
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
local function uploadSet(indices)
 local receipts={}
 for _,i in indices do
  local j=session.plan.unique[i]
  local row=upload(j)
  table.insert(receipts,row)
  if not row.id then break end
  assert(row.group==445190 and row.parts==#j.list and row.triangles==j.triangles and row.name==j.name)
  task.wait(1.5)
 end
 return json:JSONEncode(receipts)
end
local function startBatch(indices)
 local state=session.delivery
 assert(not state or not state.running,"Upload batch already active")
 local plan=session.plan
 local status={running=true,since=os.time(),items=indices,complete=0,throttle=0}
 session.delivery=status
 task.spawn(function()
  local ok,err=pcall(function()
   for k,i in indices do
    if status.stop then break end
    assert(plan==session.plan,"Plan changed")
    local j=plan.unique[i]
    status.current=i status.name=j.name
    local attempt=0
    while true do
     local r=upload(j)
     if r.id then
      assert(r.name==j.name and r.group==445190 and r.triangles==j.triangles and r.parts==#j.list)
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
