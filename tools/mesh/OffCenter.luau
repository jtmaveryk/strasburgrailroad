local function inspect(p)
 local c=p:Clone()
 c:ClearAllChildren()
 c.CFrame=CFrame.identity c.UsePartColor=false
 local q=rebuild(c) c:Destroy()
 local b=meshBuffer(q) assert(b,"Missing surface")
 local r=parse(b)
 local lo,hi=Vector3.one*math.huge,-Vector3.one*math.huge
 for _,v in r.pos do lo=lo:Min(v) hi=hi:Max(v) end
 assert(#r.faces==q.TriangleCount*3 and #r.faces>0)
 local function vec(x) return {math.round(x.X*10000),math.round(x.Y*10000),math.round(x.Z*10000)} end
 local h={size=vec(p.Size),ext=vec(p.ExtentsSize),e=vec(p.CFrame:PointToObjectSpace(p.ExtentsCFrame.Position)),off=vec(q.Position),mid=vec((lo+hi)*.5),raw=vec(hi-lo),new=vec(q.Size),mo=vec(p.MeshSize),dims=vec(q.MeshSize),n=q.TriangleCount}
 local rec={b=b,n=q.TriangleCount,cols=#r.col,size=q.MeshSize}
 q:Destroy()
 return {row=h,rec=rec}
end
local function analyze(wanted)
 local s=session.csg
 local state={i=0,total=#wanted,info={},err={}}
 session.bounds=state
 task.spawn(function()
  for _,i in wanted do
   local id=s.labels[i]
   if not s.source[id] then continue end
   local ok,t=pcall(inspect,s.source[id])
   if ok then state.info[id]=t else state.err[id]=tostring(t) end
   state.i+=1
  end
  state.done=true
 end)
 return #wanted
end
local t=session.bounds local s=session.csg local accepted={}
for id,k in t.info do
 local source=s.source[id] local v=k.row
 local delta=0
 for j=1,3 do
  local a=math.abs(v.ext[j]-v.raw[j])*.5+math.abs(v.mid[j]-v.e[j])
  delta=math.max(delta,a)
 end
 if delta<=155 and math.max(math.abs(v.off[1]),math.abs(v.off[2]),math.abs(v.off[3]))<25 then
  k.rec.size=source.Size
  s.cache[id]=k.rec s.failed[id]=nil table.insert(accepted,tonumber(id))
 end
end
table.sort(accepted)
return json:JSONEncode(accepted)
