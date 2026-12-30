-- Preserve actual switch contact surfaces in the R group while rendering
-- the lighter linkage mesh. Keep armature weights inaccessible to clicks.
local function repairSwitches(apply)
 local changes,targets,log={},{},{}
 local visualRule=[=[	if p:GetAttribute("RailMeshParts") then
		p.CanCollide = false
		p.Transparency = t
		return
	end
	if p:GetAttribute("RailSwitchContact") then
		p.CanCollide = c
		p.Transparency = 1
		return
	end
	if p.Name == "DetailMass" then return end
	p.CanCollide = c
	p.Transparency = t]=]
 for _,root in {workspace,lib} do
  for _,s in root:GetDescendants() do 
   if not s:IsA("Script") or not s.Source:find("187120161",1,true) then continue end
   local original=s.Source
   assert(s.Enabled and s.Name=="Switch" and not s:GetAttribute("SoundFailure"))
   local source,n=original:gsub("local enableSound = true","local enableSound = false")
   assert(n==1 and source:find("if enableSound ~= true then return 0 end",1,true))
   local box=s.Parent
   local id=nil
   if box.Name=="Switch Box" then
    local m=s
    while m and m.Parent~=lib do m=m.Parent end
    id=m and m:GetAttribute("StockId")
    assert(id=="stock-094" or id=="stock-095")
    local key="\tp.CanCollide = c\n\tp.Transparency = t"
    local i,j=source:find(key,1,true) assert(i)
    source=source:sub(1,i-1)..visualRule..source:sub(j+1)
    local ops=session.applied[id] local group=box.R
    local found,proxy,mesh
    for _,job in ops.entry.jobs do
     if job.g.group==group then
      assert(not found and job.key=="74a9d77af75ffa511fc1c80f" and #job.list==2)
      found=job
     end
    end
    local revised=table.clone(ops)
    revised.take={} revised.add={} revised.hide=table.clone(ops.hide)
    local returning={}
    for _,v in found.list do
     assert(not v.keep and not v.p.Parent and not v.p.CanCollide and v.p.Anchored and not v.p:GetAttribute("RailSwitchContact"))
     returning[v.p]=true 
     table.insert(revised.hide,{v.p,v.p.Transparency,v.p.CastShadow})
    end
    for _,entry in ops.take do
     if returning[entry[1]] then assert(entry[2]==group)
     else table.insert(revised.take,entry) end
    end
    for _,entry in ops.add do
     local p=entry[1]
     if entry[2]==group and p.Name=="DetailMass" then assert(not proxy) proxy=p
     else
      if entry[2]==group then assert(not mesh and p:IsA("MeshPart") and p:GetAttribute("RailMeshParts")==2) mesh=p end
      table.insert(revised.add,entry)
     end
    end
    assert(mesh and proxy and #ops.take-#revised.take==2 and #ops.add-#revised.add==1)
    revised.solids-=1 
    assert(ops.mass>0 and math.abs(found.list[1].p.Mass+found.list[2].p.Mass-proxy.Mass)<.002)
    revised.mass-=found.list[1].p.Mass+found.list[2].p.Mass
    table.insert(targets,{group=group,ops=ops,revised=revised,proxy=proxy,job=found,id=id})
   end
   table.insert(changes,{s=s,prior=original,new=source})
   table.insert(log,{path=s:GetFullName(),stock=id or "-",oldId="rbxassetid://187120161",contactRepair=id~=nil})
  end
 end
 assert(#changes==13 and #targets==2)
 if not apply then return json:JSONEncode(log) end
 local ok,err=pcall(function()
  for _,c in changes do
   c.s.Source=c.new
   c.s:SetAttribute("OriginalSoundId","rbxassetid://187120161")
   c.s:SetAttribute("SoundFailure","Requester does not have permission for Asset.")
   c.s:SetAttribute("OriginalEnableSound",true)
   assert(c.s.Source==c.new)
  end
  for _,t in targets do
   t.proxy.Parent=nil
   for _,item in t.job.list do
    local p=item.p
    p:SetAttribute("RailSwitchContact",true)
    p.Transparency=1 p.CastShadow=false p.Parent=t.group
   end
   local a=auditSwap(t.revised)
   assert(a.parts==t.ops.pre.parts+#t.revised.add-#t.revised.take)
   assert(math.abs(a.mass-t.ops.pre.mass)<.1 and a.unions==t.ops.pre.unions-t.revised.solids)
  end
 end)
 if not ok then
  for _,t in targets do
   for _,item in t.job.list do
    local p=item.p p.Parent=nil p:SetAttribute("RailSwitchContact",nil)
    for _,v in t.revised.hide do if v[1]==p then p.Transparency=v[2] p.CastShadow=v[3] end end
   end
   t.proxy.Parent=t.group
  end
  for _,c in changes do
   c.s.Source=c.prior
   c.s:SetAttribute("OriginalSoundId",nil)
   c.s:SetAttribute("SoundFailure",nil)
   c.s:SetAttribute("OriginalEnableSound",nil)
  end
  error(err)
 end
 for _,t in targets do
  session.applied[t.id]=t.revised t.job.remove=0
  for _,item in t.job.list do item.keep=true end
 end
 return json:JSONEncode(log)
end
