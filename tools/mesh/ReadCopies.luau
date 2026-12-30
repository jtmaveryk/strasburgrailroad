local function transfer(from,to)
 local s=session.csg
 local list={}
 for i=from,to do
  local id=s.labels[i]
  if s.cache[id] then continue end
  local c=s.source[id]:Clone() c:ClearAllChildren() c.Name=tostring(i)
  c.CFrame=CFrame.identity
  table.insert(list,c)
 end
 if #list==0 then session.toHelper="" return 0 end
 local b=game:GetService("SerializationService"):SerializeInstancesAsync(list)
 for _,p in list do p:Destroy() end
 session.toHelper=buffer.tostring(game:GetService("EncodingService"):Base64Encode(b))
 return #session.toHelper
end
local function receive()
 local b=game:GetService("EncodingService"):Base64Decode(buffer.fromstring(session.receive))
 session.receive=nil
 local list=game:GetService("SerializationService"):DeserializeInstancesAsync(b)
 local s=session.csg or {labels={},source={},cache={},failed={},count={}}
 session.csg=s
 for _,p in list do
  assert(p:IsA("UnionOperation") and #p:GetChildren()==0)
  local i=tonumber(p.Name)
  assert(i and i>=1 and i<=4188)
  s.labels[i]=p.Name s.source[p.Name]=p s.count[p.Name]=1
 end
 return #list
end
local function packCache(a,b)
 local s=session.csg
 local enc=game:GetService('EncodingService')
 local records={}
 local function xyz(v) return {v.X,v.Y,v.Z} end
 local function base64(b) return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b,Enum.CompressionAlgorithm.Zstd,3))) end
 for i=a,b do
  local id=s.labels[i]
  local z=s.cache[id]
  if z then 
   table.insert(records,{id=id,labels=i,size=xyz(z.size),n=z.n,cols=z.cols,b=base64(z.b),len=buffer.len(z.b)})
   if #records%30==0 then task.wait() end
  end
 end
 return json:JSONEncode(records)
end
local function restoreCache(records)
 local c=session.csg
 c.cache=c.cache or {} c.failed=c.failed or {}
 local enc=game:GetService('EncodingService')
 local count=0
 for _,r in records do
  r.id=assert(c.labels[r.labels],"Unknown source index")
  if not c.source[r.id] or c.cache[r.id] then continue end
  local b=enc:DecompressBuffer(enc:Base64Decode(buffer.fromstring(r.b)),Enum.CompressionAlgorithm.Zstd,r.len)
  assert(buffer.len(b)==r.len)
  c.cache[r.id]={b=b,cols=r.cols,n=r.n,size=Vector3.new(table.unpack(r.size))}
  count+=1
  if count%24==0 then task.wait() end
 end
 return count
end
