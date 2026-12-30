local function array3(arr) return Vector3.new(arr[1],arr[2],arr[3]) end
local service=game:GetService('AssetService')
local function fetchMesh(j,skipOwner)
 local ref=assert(w.UploadRecords:FindFirstChild(j.key),"Missing receipt "..j.name)
 local record=json:JSONDecode(ref.Value)
 assert(record.id and record.group==445190 and record.name==j.name and record.key==j.key and record.parts==#j.list and record.triangles==j.triangles)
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
 local expected={}
 for _,part in j.list do
  if j.tint then break end
  if part.color then expected[colorCode(part.color)]=true
  else
   local surface=getSurface(part.record)
   for _,ci in surface.colors do expected[colorCode(surface.col[ci])]=true end
  end
 end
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
  local j=session.plan.unique[idx]
  local receipt=json:JSONDecode(w.UploadRecords[j.key].Value)
  local ok,z=pcall(fetchMesh,j,verifiedIds and verifiedIds[receipt.id]==true)
  if ok then
   table.insert(answers,{idx=idx,id=z.id,collision=z.mesh.CollisionFidelity.Name,faces=z.faces,colors=z.colors,sizeError=z.errorSize,offsetError=z.errorCenter})
  else table.insert(answers,{idx=idx,id=receipt.id,error=tostring(z)}) end
  task.wait(.1)
 end
 return json:JSONEncode(answers)
end
