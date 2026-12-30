-- One-time edit for Strasburg Railroad. Run BackupRailTies first.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local backup=game:GetService("ServerStorage").RailTieBackup
assert(backup:GetAttribute("Verified") and not workspace:FindFirstChild("RailTies"))
local rows={}
local stats={sections=0,standard=0,cagney=0,shared=0,extended=0,solids=0,underlay=0,visualBeds=0,templates=0}
local rails={}
for _,p in workspace:GetDescendants() do
 if p.Name=="MeshRail" and p:IsA("MeshPart") then rails[p]=p.CFrame end
end
for _,link in backup:GetDescendants() do
 if link.Name~="OriginalBed" then continue end
 local saved,bed=link.Parent,link.Value
 assert(bed:IsDescendantOf(workspace) and bed.CFrame==saved.CFrame and bed.Size==saved.Size)
 assert(bed:FindFirstChildOfClass("Texture").Texture=="rbxassetid://5458809728")
 local narrow=bed:IsDescendantOf(workspace["Cagney Track"])
 local length=bed.Size.Z
 local count=math.max(1,math.round(length/(narrow and 1.25 or 2.125)))
 local cf=saved.CFrame*CFrame.new(0,saved.Size.Y*.5,0)
 local lines={}
 for _,r in workspace:GetPartBoundsInBox(cf,Vector3.new(narrow and 5 or 13,4,length+1)) do
  if not rails[r] or (r.Size.X<.55)~=narrow then continue end
  local c=cf:ToObjectSpace(r.CFrame*CFrame.new(0,-r.Size.Y*.5,0))
  if math.abs(c.ZVector.Z)<.96 then continue end
  table.insert(lines,{a=c.Position,d=c.ZVector/c.ZVector.Z,span=r.Size.Z*.5*math.abs(c.ZVector.Z)})
 end
 local root=bed
 while root.Parent~=workspace do root=root.Parent end
 table.insert(rows,{bed=bed,saved=saved,cf=cf,narrow=narrow,length=length,count=count,pitch=length/count,
  lines=lines,list={},area=root.Name=="Ties" and "Other" or root.Name})
end
assert(#rows==backup:GetAttribute("Count"))
table.sort(rows,function(a,b)
 if math.abs(a.length-b.length)>0 then return a.length>b.length end
 if a.cf.Y~=b.cf.Y then return a.cf.Y>b.cf.Y end
 if a.cf.X~=b.cf.X then return a.cf.X<b.cf.X end
 return a.cf.Z<b.cf.Z
end)
-- Project the two running rails onto each sleeper. Bed meshes are offset
-- from the track center and sometimes have a different grade from the rails.
local function fit(row,z)
 local narrow=row.narrow
 local offset=narrow and .13 or .41
 local gauge=narrow and 1.12 or 3.328
 local y=narrow and -.022 or -.183
 local sum,hits,height=0,0,0
 for _,sign in {-1,1} do
  local best,dx,dy=math.huge,0,0
  for _,line in row.lines do
   local gap=math.max(0,math.abs(z-line.a.Z)-line.span)
   if gap>1.4 then continue end
   local point=line.a+line.d*(z-line.a.Z)
   local diff=point.X-sign*gauge-offset
   if math.abs(diff)>(narrow and .34 or .85) or math.abs(point.Y-y)> .84 then continue end
   local score=math.abs(diff)+math.abs(point.Y-y)*.6+gap+math.abs(line.d.X)*4
   if score<best then best,dx,dy=score,diff,point.Y end
  end
  if best<math.huge then hits+=1 sum+=dx height+=dy end
 end
 if hits>0 then offset+=sum/hits y=height/hits end
 return offset,y+(narrow and .115 or .148),hits
end
-- The longer continuous route owns the wood through a junction. Extend its
-- timbers under the diverging route until there is room for separate ties.
local buckets={}
local function key(x,z) return math.floor(x/14)*100000+math.floor(z/14) end
local function merge(t)
 local p=t.pos
 local nearest,score,reach=nil,math.huge,0
 for i=-1,1 do for j=-1,1 do
  local bucket=buckets[key(p.X,p.Z)+i*100000+j]
  if not bucket then continue end
  for _,other in bucket do
   if other.row==t.row or other.row.narrow~=t.row.narrow then continue end
   local diff=p-other.pos
   local across=diff:Dot(other.row.cf.RightVector)
   if math.abs(across)>2*t.half+.06 then continue end
   local along=math.abs(diff:Dot(other.row.cf.ZVector))
   if along>(t.row.narrow and .74 or 1.28) or math.abs(diff:Dot(other.row.cf.UpVector))>1.05 then continue end
   local cost=along+math.abs(across)*.06
   if cost<score then score,nearest,reach=cost,other,across end
  end
 end end
 if nearest then
  if math.abs(reach)>.6 then
   nearest.left=math.min(nearest.left,reach-t.half)
   nearest.right=math.max(nearest.right,reach+t.half)
  end
  stats.shared+=1
  return true
 end
 local k=key(p.X,p.Z)
 buckets[k]=buckets[k] or {}
 table.insert(buckets[k],t)
 return false
end
for index,row in rows do
 if index%60==0 then task.wait() end
 stats.sections+=1
 local narrow=row.narrow
 local half=narrow and 1.975 or 5.75
 local low,matched=math.huge,0
 for i=1,row.count do
  local z=(i-(row.count+1)*.5)*row.pitch
  local x,y,hits=fit(row,z)
  if hits>0 then matched+=1 end
  local cf=row.cf*CFrame.new(x,y,z)
  local t={pos=cf.Position,row=row,x=x,y=y,z=z,half=half,left=-half,right=half}
  low=math.min(low,y)
  row.list[i]=t
 end
 -- Some old embankment filler meshes sit several studs under the real line.
 if matched==0 and (#row.lines==0 or row.length>1000) then
  stats.underlay+=1
  row.list={}
  row.drop=0
 else
  if row.length>80 then low=row.list[math.ceil(row.count*.5)].y end
  row.drop=math.clamp((narrow and .145 or .25)-low,0,narrow and .32 or .66)
  for _,t in row.list do
   t.skip=merge(t)
   if not t.skip then
    if narrow then stats.cagney+=1 else stats.standard+=1 end
   end
  end
 end
end

-- Leave gravel above the existing terrain on shallow beds. Where depth
-- permits, seat the rail foot directly on the raised tie plate.
local terrain=RaycastParams.new()
terrain.FilterType=Enum.RaycastFilterType.Include
terrain.FilterDescendantsInstances={workspace.Terrain}
for index,row in rows do
 if index%60==0 then task.wait() end
 if #row.list==0 then continue end
 local narrow=row.narrow
 local heights={}
 local floor=math.huge
 for i,t in row.list do
  local a,b=row.list[i-1],row.list[i+1]
  if a and b and not t.skip and not a.skip and not b.skip then
   if a.left<-t.half and b.left<-t.half then t.left=math.min(t.left,(a.left+b.left)*.5) end
   if a.right>t.half and b.right>t.half then t.right=math.max(t.right,(a.right+b.right)*.5) end
  end
  if i%4==1 then
   local hit=workspace:Raycast(t.pos+Vector3.yAxis*3,-Vector3.yAxis*6,terrain)
   table.insert(heights,hit and t.pos.Y-hit.Position.Y or 3)
  end
 end
 table.sort(heights)
 local clearance=heights[math.ceil(#heights*.25)]
 local lower=math.clamp(clearance-(narrow and .16 or .23),0,narrow and .098 or .202)
 if row.length>80 and clearance<.23 then lower=0 end
 for _,t in row.list do
  local extended=t.left<-t.half or t.right>t.half
  t.y-=extended and math.min(lower,.132) or lower
  floor=math.min(floor,t.y)
 end
 if row.length>80 then floor=row.list[math.ceil(row.count*.5)].y end
 row.drop=math.clamp((narrow and .145 or .222)-floor,0,narrow and .36 or .85)
end

local function block(size,at,color,material)
 local p=Instance.new("Part")
 p.Anchored=true
 p.CanCollide=false
 p.CanTouch=false
 p.CanQuery=false
 p.CastShadow=false
 p.Material=material
 p.Color=color
 p.Size=size
 p.CFrame=CFrame.new(at)
 return p
end
local wood={Color3.fromRGB(83,66,54),Color3.fromRGB(70,55,48),Color3.fromRGB(79,62,53),Color3.fromRGB(88,73,61),Color3.fromRGB(74,59,50)}
local function panel(n,narrow,variant)
 local pieces={}
 local pitch=narrow and 1.25 or 2.125
 local h=narrow and .28 or .58
 local w=narrow and .52 or .94
 local length=narrow and 3.95 or 11.5
 local base=narrow and 1.12 or 3.328
 local rng=Random.new(175*n+variant)
 for i=1,n do
  local z=(i-(n+1)/2)*pitch
  local color=wood[rng:NextInteger(1,#wood)]
  table.insert(pieces,block(Vector3.new(length,h,w),Vector3.new(0,-h*.5,z),color,Enum.Material.Wood))
  if not narrow then
   for _,s in {-base,base} do
    table.insert(pieces,block(Vector3.new(1.5,.088,.81),Vector3.new(s,.034,z),Color3.fromRGB(53,46,42),Enum.Material.Metal))
    for _,side in {-1,1} do
     table.insert(pieces,block(Vector3.new(.16,.122,.17),Vector3.new(s+.54*side,.123,z+.18*side),Color3.fromRGB(65,57,49),Enum.Material.Metal))
    end
   end
  end
 end
 local first=table.remove(pieces,1)
 if #pieces==0 then return first end
 local result=game:GetService("GeometryService"):UnionAsync(first,pieces,{SplitApart=false,RenderFidelity=Enum.RenderFidelity.Automatic,CollisionFidelity=Enum.CollisionFidelity.Box})
 assert(#result==1)
 local p=result[1]
 p.UsePartColor=false
 p.Anchored=true
 p.CanCollide=false
 p.CanTouch=false
 p.CanQuery=false
 p.CastShadow=false
 first:Destroy()
 for _,item in pieces do item:Destroy() end
 return p
end

local templates={}
local rng=Random.new(569055)
local function getPanel(n,narrow)
 local variant=rng:NextInteger(1,3)
 local key=(narrow and "C" or "S")..n.."-"..variant
 if not templates[key] then
  templates[key]=panel(n,narrow,variant)
  stats.templates+=1
 end
 return templates[key]:Clone()
end
local root=Instance.new("Folder")
root.Name="RailTies"
local groups={}
local function place(row,p)
 local area=row.area
 local cell=area.." "..math.floor(p.Position.X/512).." "..math.floor(p.Position.Z/512)
 if not groups[cell] then
  local m=Instance.new("Model")
  m.Name=cell
  groups[cell]=m
 end
 p.Parent=groups[cell]
end
local function regular(t)
 return t and not t.skip and t.left==-t.half and t.right==t.half
end
for index,row in rows do
 if index%60==0 then task.wait() end
 local i=1
 while i<=#row.list do
  local t=row.list[i]
  if t.skip then i+=1 continue end
  local n=1
  local p
  if regular(t) then
   local max=row.narrow and 4 or 8
   while n<max do
    local b=row.list[i+n]
    if not regular(b) or math.abs(b.x-t.x)>.055 or math.abs(b.y-t.y)>.025 then break end
    n+=1
   end
   local last=row.list[i+n-1]
   local pose=row.cf*CFrame.new((t.x+last.x)*.5,(t.y+last.y)*.5,(t.z+last.z)*.5)
   p=getPanel(n,row.narrow)
   local scale=row.pitch/(row.narrow and 1.25 or 2.125)
   p.Size=Vector3.new(p.Size.X,p.Size.Y,p.Size.Z*scale)
   local center=pose*CFrame.new(0,row.narrow and -.14 or -.198,0)
   if rng:NextInteger(0,1)==1 then center*=CFrame.Angles(0,math.pi,0) end
   -- Studio CSG uses the first operand as its origin, even after scaling.
   p.PivotOffset=p.CFrame:ToObjectSpace(p.ExtentsCFrame)
   p:PivotTo(center)
   assert((p.ExtentsCFrame.Position-center.Position).Magnitude<.018)
   p.Name=row.narrow and "Cagney ties" or "Timber ties"
  else
   local h=row.narrow and .28 or .58
   p=block(Vector3.new(t.right-t.left,h,row.narrow and .52 or .94),Vector3.zero,wood[rng:NextInteger(1,#wood)],Enum.Material.Wood)
   p.CFrame=row.cf*CFrame.new(t.x+(t.left+t.right)*.5,t.y-h*.5,t.z)
   p.Name="Switch timber"
   stats.extended+=1
  end
  p:SetAttribute("TieCount",n)
  stats.solids+=1
  place(row,p)
  i+=n
 end
 -- Keep welded and walkable surfaces at their authored positions.
 if row.drop>0 and (row.bed.CanCollide or row.bed:FindFirstChildOfClass("Weld")) then
  local copy=row.saved:Clone()
  copy:ClearAllChildren()
  copy.Name="Ballast"
  copy.CanCollide=false
  copy.CanTouch=false
  copy.CanQuery=false
  copy.CFrame=row.saved.CFrame*CFrame.new(0,-row.drop,0)
  place(row,copy)
  row.visualCopy=true
  stats.visualBeds+=1
 end
end
for _,v in templates do v:Destroy() end
for rail,c in rails do assert(rail.CFrame==c) end
for _,row in rows do assert(row.bed.CFrame==row.saved.CFrame) end

root.Parent=workspace
local chunk=0
for _,m in groups do
 m.Parent=root
 chunk+=#m:GetChildren()
 if chunk>=400 then task.wait() chunk=0 end
end
for i,row in rows do
 local bed=row.bed
 if row.visualCopy then
  bed.Transparency=1
 elseif row.drop>0 and bed.Transparency<1 then
  bed.CFrame=row.saved.CFrame*CFrame.new(0,-row.drop,0)
 end
 bed:FindFirstChildOfClass("Texture"):Destroy()
 if i%250==0 then task.wait() end
end
for rail,c in rails do assert(rail.CFrame==c,rail:GetFullName()) end
for k,v in stats do root:SetAttribute(k,v) end
return game:GetService("HttpService"):JSONEncode(stats)
