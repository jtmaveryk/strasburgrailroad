local function capture(p)
 local c=p:Clone()
 c:ClearAllChildren()
 c.CFrame=CFrame.identity
 c.UsePartColor=false
 local q=rebuild(c) c:Destroy()
 local b=meshBuffer(q)
 local n,size,cf=q.TriangleCount,q.Size,q.CFrame
 q:Destroy()
 assert(b,"no stored surface")
 local raw=parse(b)
 assert(n==#raw.faces/3 and n>0,"wrong triangles")
 assert(cf.Position.Magnitude<.005 and cf.XVector.X>.9999 and cf.YVector.Y>.9999,"surface moved")
 local lo,hi=Vector3.one*math.huge,-Vector3.one*math.huge
 for _,v in raw.pos do lo=lo:Min(v) hi=hi:Max(v) end
 assert(((hi-lo-size).Magnitude<.008 and ((hi+lo)*.5-p.CFrame:PointToObjectSpace(p.ExtentsCFrame.Position)).Magnitude<.041 or ((hi+lo).Magnitude<.032 and (hi-lo-size).Magnitude<.008) ) and (p.Size-size).Magnitude<.045,"bounds changed")
 return {size=p.Size,b=b,n=n,cols=#raw.col}
end
local function cacheSet(start,stop)
 local s=session.csg
 local out={done=0,error=0,faces=0,all=0,bytes=0,failed={}}
 s.cache=s.cache or {}
 s.failed=s.failed or {}
 for i=start,math.min(stop,#s.labels) do
  local id=s.labels[i]
  if not s.cache[id] and not s.failed[id] then
   local ok,item=pcall(capture,s.source[id])
   if ok then s.cache[id]=item else s.failed[id]=tostring(item) end
  end
  local a=s.cache[id]
  if a then
   out.done+=1 out.faces+=a.n out.all+=a.n*s.count[id] out.bytes+=buffer.len(a.b)
  else
   out.error+=1 if #out.failed<5 then table.insert(out.failed,{id,s.failed[id]}) end
  end
  if i%30==0 then task.wait() end
 end
 return out
end
local function localSurfaces()
 local s=session.csg
 local n,f,err=0,0,{}
 for _,id in s.labels do
  if s.cache[id] or not id:match("^local_") then continue end
  local part=s.source[id]
  local ok,msg=pcall(function()
   local c=part:Clone() c:ClearAllChildren()
   local b=meshBuffer(c)
   local size=c.MeshSize c:Destroy()
   assert(b,"old format")
   local raw=parse(b)
   local lo,hi=Vector3.one*math.huge,Vector3.one*-math.huge
   for _,v in raw.pos do lo=lo:Min(v) hi=hi:Max(v) end
   assert((hi-lo-size).Magnitude<.008 and ((hi+lo)*.5*part.Size/size-part.CFrame:PointToObjectSpace(part.ExtentsCFrame.Position)).Magnitude<.026,"offcenter")
   assert(#raw.faces/3==part.TriangleCount,"triangles")
   s.failed[id]=nil s.cache[id]={size=size,b=b,n=#raw.faces/3,cols=#raw.col}
  end)
  if ok then n+=1 else f+=1 err[tostring(msg)]=(err[tostring(msg)] or 0)+1 end
  if (n+f)%12==0 then task.wait() end
 end
 return json:JSONEncode({n,f,err})
end
local function advance(a,b,n,timeLimit)
 local s=session.csg 
 s.queue=s.queue or {}
 local t=os.clock()
 local done,err,pending,started,created=0,0,0,0,{}
 local function fetch(i,id)
  started+=1 pending+=1 table.insert(created,i) s.queue[id]=os.clock()
  local p=s.source[id]
  local ok,r=pcall(capture,p)
  if ok then s.cache[id]=r done+=1 else s.failed[id]=tostring(r) err+=1 end
  s.queue[id]=nil pending-=1
 end
 for i=a,b do 
  local id=s.labels[i]
  if not id then break end
  if not s.cache[id] and not s.failed[id] and not s.queue[id] then
    while pending>=n and os.clock()-t<timeLimit do task.wait(.04) end
    if pending>=n or os.clock()-t>=timeLimit then break end
    task.spawn(fetch,i,id)
    if started%7==0 then task.wait() end
  end
 end
 while pending>0 and os.clock()-t<timeLimit do task.wait(.1) end
 return {a=a,b=b,done=done,err=err,pending=pending,started=started,last=created[#created],elapsed=os.clock()-t}
end
local function beginWork(a,b)
 local s=session.csg
 assert(not session.iterator or not session.iterator.active,"Already reading geometry")
 local state={a=a,b=b,loaded=a-1,done=0,errors=0,active=true,start=os.clock(),i=a-1}
 session.iterator=state
 task.spawn(function()
  local ok,problem=pcall(function()
   for i=a,b do
    while state.active and state.loaded<i do task.wait(.1) end
    if not state.active then break end
    local id=s.labels[i]
    if id and not s.cache[id] and not s.failed[id] and not s.queue[id] then
     state.now=i state.began=os.clock()
     s.queue[id]=state.began
     local good,item=pcall(capture,s.source[id])
     if good then s.cache[id]=item state.done+=1 else s.failed[id]=tostring(item) state.errors+=1 end
     s.queue[id]=nil state.now=nil state.began=nil
    end
    state.i=i
   end
  end)
  state.active=false state.finished=os.clock()
  if not ok then state.issue=tostring(problem) end
 end)
 return "reading copies"
end
local function prequeue(a,b)
 local s=session.csg
 local q={total=0,fail=0,ready=0,active=true}
 session.prequeue=q
 task.spawn(function()
  local n=0
  local list={}
  local function preload()
   if #list==0 then return end
   local ok,err=pcall(function()
    game:GetService("ContentProvider"):PreloadAsync(list,function(id,status)
     if status==Enum.AssetFetchStatus.Success then q.ready+=1 else q.fail+=1 end
    end)
   end)
   if not ok then q.err=tostring(err) end
   table.clear(list)
  end
  for i=a,b do
   local id=s.labels[i]
   if id and not s.cache[id] and not s.failed[id] and not s.queue[id] then
    table.insert(list,s.source[id]) q.total+=1
    if #list==12 then preload() task.wait(.4) end
   end
  end
  preload()
  q.active=false
 end)
 return "preloading"
end
