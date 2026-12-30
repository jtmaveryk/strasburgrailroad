local function archive(which)
 local ser,enc=game:GetService("SerializationService"),game:GetService("EncodingService")
 local target=lib
 local map={}
 if which=="static" then
  target=Instance.new("Folder")
  target.Name="StaticStock6105"
  for i,root in session.roots do
   local f=Instance.new('Folder') f.Name=session.meta[i].id
   f:SetAttribute("OriginalParent",root.Parent:GetFullName())
   f:SetAttribute("Mode",session.meta[i].mode)
   f.Parent=target
   local copy=root:Clone() copy.Parent=f
   assert(#root:GetDescendants()==#copy:GetDescendants())
   table.insert(map,{id=f.Name,parent=f:GetAttribute("OriginalParent"),mode=f:GetAttribute("Mode"),name=root.Name,descendants=#copy:GetDescendants()})
  end
 else
  assert(which=="lib" and #target:GetChildren()==101)
  for _,m in target:GetChildren() do table.insert(map,{id=m:GetAttribute("StockId"),name=m.Name,descendants=#m:GetDescendants()}) end
 end
 local expected=#target:GetDescendants()
 local b=ser:SerializeInstancesAsync({target})
 if target~=lib then target:Destroy() end
 local parts=ser:DeserializeInstancesAsync(b)
 assert(#parts==1 and #parts[1]:GetDescendants()==expected)
 assert(#parts[1]:GetChildren()==#map)
 for _,item in parts do item:Destroy() end
 local key="archive"..which
 session[key]=buffer.tostring(enc:Base64Encode(b))
 return json:JSONEncode({key=key,bytes=buffer.len(b),len=#session[key],n=expected,map=map})
end
