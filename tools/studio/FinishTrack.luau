-- One-time Studio Edit migration, starting with the physical ties from version 6286.
local function finishTrack()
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
local wood={Color3.fromRGB(62,55,49),Color3.fromRGB(47,43,41),Color3.fromRGB(56,51,47),Color3.fromRGB(70,64,57),Color3.fromRGB(53,46,41)}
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
    table.insert(pieces,block(Vector3.new(1.5,.088,.81),Vector3.new(s,.034,z),Color3.fromRGB(46,41,38),Enum.Material.Metal))
    for _,side in {-1,1} do
     table.insert(pieces,block(Vector3.new(.16,.122,.17),Vector3.new(s+.54*side,.123,z+.18*side),Color3.fromRGB(64,58,52),Enum.Material.Metal))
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

-- Strasburg, Edit only. Apply to the 6286 timber build once.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local ss=game:GetService("ServerStorage")
local original=workspace.RailTies
assert(original:GetAttribute("solids")==6627 and ss.RailTieBackup:GetAttribute("Verified"))
assert(not ss:FindFirstChild("TrackFinishBackup") and not workspace:FindFirstChild("RailFinish"))
local backup=Instance.new("Folder")
backup.Name="TrackFinishBackup"
local finish=Instance.new("Folder")
finish.Name="RailFinish"
local new=Instance.new("Folder")
new.Name="RailTies"
local counts={standard=0,cagney=0,extended=0,solids=0,templates=0,visualBeds=0,standTies=0,removed=0,rails=0,heads=0,stone=0,iron=0}
local rng=Random.new(6286)
local cache={}
local function timber(n,narrow,pose,size)
 local key=(narrow and "n" or "s")..n.."-"..rng:NextInteger(1,3)
 if not cache[key] then
  cache[key]=panel(n,narrow,tonumber(key:sub(-1)))
  counts.templates+=1
 end
 local p=cache[key]:Clone()
 p.Size=size
 p.PivotOffset=p.CFrame:ToObjectSpace(p.ExtentsCFrame)
 p:PivotTo(pose)
 assert((p.ExtentsCFrame.Position-pose.Position).Magnitude<.015)
 return p
end
local function addTie(p,m,n,narrow,name)
 p.Name=name
 p:SetAttribute("TieCount",n)
 p.Parent=m
 counts.solids+=1
 if narrow then counts.cagney+=n else counts.standard+=n end
end
local function stone(p)
 -- Slightly dustier throughout the station and shed approaches.
 local q=p.Position
 local yard=math.clamp((q.X+2600)/700,0,1)*math.clamp((1250-q.X)/650,0,1)
 local shade=math.noise(q.X/590,q.Z/590,.42)*5
 return Color3.fromRGB(144+shade,144+shade,143+shade):Lerp(Color3.fromRGB(126+shade,124+shade,120+shade),yard)
end
local stands={}
for _,p in workspace:GetDescendants() do if p:IsA("UnionOperation") and p.Material==Enum.Material.WoodPlanks and p.Color:ToHex()=="594e49" and math.abs(p.Size.Z-17.5)<.01 then table.insert(stands,p) end end
assert(#stands==32)

local function atStand(pos,axis)
 for _,s in stands do
  if (s.Position-pos).Magnitude>9 then continue end
  local q=s.CFrame:PointToObjectSpace(pos)
  if math.abs(q.Y)<1.2 and math.abs(q.Z+3)<4.5 and math.abs(q.X)<2.32 and math.abs(s.CFrame.ZVector:Dot(axis))>.92 then
   return true
  end
 end
 return false
end
-- Split only those panels where the long switch stand timbers take the
-- place of ordinary ties, retaining the exact centers of all other ties.
for index,model in original:GetChildren() do
 local m=Instance.new("Model")
 m.Name=model.Name
 for _,p in model:GetChildren() do
  local n=p:GetAttribute("TieCount")
  if not n then
   assert(p.Name=="Ballast")
   local copy=p:Clone()
   copy.Color=stone(copy)
   copy.Parent=m
   counts.visualBeds+=1
   continue
  end
  local narrow=p.Name=="Cagney ties" or p.Name=="Switch timber" and p.Size.Y<.4
  local cf=p.ExtentsCFrame
  local pitch=p.Size.Z/(n-1+(narrow and .52/1.25 or .94/2.125))
  local first=1
  for i=1,n+1 do
   local q=cf*Vector3.new(0,0,(i-(n+1)/2)*pitch)
   if i<=n and (narrow or not atStand(q,cf.RightVector)) then continue end
   if i<=n then counts.removed+=1 end
   local span=i-first
   if span>0 then
    local part
    if p.Name=="Switch timber" then
     part=p:Clone()
     part.Color=wood[rng:NextInteger(1,#wood)]
     counts.extended+=1
    else
     local center=cf*CFrame.new(0,0,(first+i-n-2)*pitch*.5)
     part=timber(span,narrow,center,Vector3.new(p.Size.X,p.Size.Y,p.Size.Z-(n-span)*pitch))
    end
    addTie(part,m,span,narrow,p.Name)
   end
   first=i+1
  end
 end
 m.Parent=new
 if index%6==0 then task.wait() end
end
for _,p in cache do p:Destroy() end
-- Stand shoe spans two timbers on 2.45 stud centers in the old model.
local supports=Instance.new("Model")
supports.Name="Switch stand timbers"
for _,s in stands do
 for _,x in {-1.225,1.225} do
  local p=block(Vector3.new(17.5,.72,1),Vector3.zero,wood[rng:NextInteger(1,#wood)],Enum.Material.Wood)
  p.CFrame=s.CFrame*CFrame.new(x,.14,0)*CFrame.Angles(0,math.pi/2,0)
  addTie(p,supports,1,false,"Stand timber")
  counts.standTies+=1
 end
end
supports.Parent=new
assert(counts.removed>=60 and counts.removed<=96)

local changes={}
local function tint(p,color)
 assert(p:GetAttribute("BeforeTrackFinish")==nil)
 changes[p]={color=color,cf=p.CFrame,collide=p.CanCollide}
end
local groups={}
local running={["Closure rail"]=true,["Wing rail"]=true,["Wing flare"]=true}
local guard={["Check rail"]=true,["Check flare"]=true}
local function head(v)
 local key=math.floor(v.Position.X/512).." "..math.floor(v.Position.Z/512)
 if not groups[key] then
  local m=Instance.new("Model")
  m.Name="Running surfaces "..key
  groups[key]=m
 end
 local p=block(Vector3.new(v.Size.X*.295,.032,v.Size.Z),Vector3.zero,Color3.fromRGB(129,131,132),Enum.Material.Metal)
 p.Name="Worn steel"
 p.CFrame=v.CFrame*CFrame.new(0,v.Size.Y*.5-.009,0)
 p.Parent=groups[key]
 counts.heads+=1
end
for i,p in workspace:GetDescendants() do
 if i%8000==0 then task.wait() end
 if not p:IsA("BasePart") or p:IsDescendantOf(original) then continue end
 if p.Name=="Ties" and p:IsA("MeshPart") and p.MeshId=="rbxassetid://869752370" then
  tint(p,stone(p))
  counts.stone+=1
 elseif p:IsA("MeshPart") and p.MeshId=="rbxassetid://622973432" and
  (p.Name=="MeshRail" or p:IsDescendantOf(workspace.Switches) and (running[p.Name] or guard[p.Name] or p.Name=="Blade")) then
  if p.Name=="MeshRail" then counts.rails+=1 else counts.iron+=1 end
  if p.Color:ToHex()=="55493d" or p.Color:ToHex()=="5a4c42" or p.Color:ToHex()=="5d4831" then
   local oxide=Color3.fromRGB(62,54,49)
   tint(p,(guard[p.Name] or p.Name=="Blade") and Color3.fromRGB(60,55,52) or oxide)
   if p.Anchored and p.Transparency==0 and (p.Name=="MeshRail" or running[p.Name])
    and not p:IsDescendantOf(workspace["Turn Table"]) and p.Size.Z>.5 then head(p) end
  end
 elseif p:IsA("Part") and p.Material==Enum.Material.WoodPlanks and p.Color:ToHex()=="594e49" and p.Size==Vector3.new(1,1,11.75) then
  tint(p,wood[1])
 end
end
assert(counts.rails==4531 and counts.stone==2162)
for _,m in groups do m.Parent=finish end
for k,v in original:GetAttributes() do new:SetAttribute(k,v) end
for k,v in counts do new:SetAttribute(k,v) end
for _,p in stands do assert(p.Transparency==0) end
for p,c in changes do assert(p.CFrame==c.cf) end

backup.Parent=ss
original.Parent=backup
local function install(folder)
 local children=folder:GetChildren()
 for _,v in children do v.Parent=nil end
 folder.Parent=workspace
 local size=0
 for _,v in children do
  v.Parent=folder
  size+=#v:GetChildren()
  if size>=400 then task.wait() size=0 end
 end
end
install(new)
install(finish)
local total=0
for p,c in changes do
 p:SetAttribute("BeforeTrackFinish",p.Color)
 p.Color=c.color
 total+=1
 if total%500==0 then task.wait() end
end
for _,p in stands do
 p:SetAttribute("OriginalSwitchSupport",true)
 p.Transparency=1
end
for p,c in changes do assert(p.CFrame==c.cf and p.CanCollide==c.collide) end
return game:GetService("HttpService"):JSONEncode(counts)

end
local function gradeStands()
-- Expose buried switch shoes without moving the assemblies.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local backup=game.ServerStorage.TrackFinishBackup
assert(not backup:FindFirstChild("SwitchGround"))
local terrain=workspace.Terrain
local http=game:GetService("HttpService")
local changes={}
local keys={[-1649]=true,[-1823]=true,[-14156]=true,[-1027]=true,[-17767]=true}
local seen=0
for _,s in workspace:GetDescendants() do
 if not s:GetAttribute("OriginalSwitchSupport") then continue end
 local x=math.round(s.Position.X)
 if not keys[x] then continue end
 seen+=1
 local q=s.CFrame*Vector3.new(0,.5,0)
 local r=Region3.new(q-Vector3.new(16,6,16),q+Vector3.new(16,5,16)):ExpandToGrid(4)
 local m,o=terrain:ReadVoxels(r,4)
 local start=r.CFrame.Position-r.Size*.5
 for i=1,#o do for j=1,#o[i] do for k=1,#o[i][j] do
  local p=start+Vector3.new(4*i-2,4*j-2,4*k-2)
  local v=s.CFrame:PointToObjectSpace(p)
  local factor=math.clamp((7.6-math.abs(v.X))*.28,0,1)*math.clamp((13-math.abs(v.Z))*.28,0,1)
  if m[i][j][k]==Enum.Material.Asphalt or factor==0 or (x~=-1649 and x~=-1823 and v.Z<3) or o[i][j][k]==0 then continue end
  local target=math.clamp((q.Y-.36-p.Y)/4,0,1)
  local old=o[i][j][k]
  local nextValue=math.round(math.min(old,old+(target-old)*factor)*255)/255
  if nextValue<old-.002 then
   table.insert(changes,{p.X,p.Y,p.Z,m[i][j][k].Name,old,nextValue})
  end
 end end end
end
assert(seen==5 and #changes<150)
local snapshot=Instance.new("StringValue")
snapshot.Name="SwitchGround"
snapshot.Value=http:JSONEncode(changes)
snapshot.Parent=backup
for _,c in changes do
 local p=Vector3.new(c[1],c[2],c[3])
 local v=Vector3.one*2
 terrain:WriteVoxels(Region3.new(p-v,p+v),4,{{{Enum.Material[c[4]]}}},{{{c[6]}}})
end
return #changes
end
local function addShoulders()
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local finish=workspace.RailFinish
assert(not finish:FindFirstChild("Stand ballast"))
local shoulder=Instance.new("Model")
shoulder.Name="Stand ballast"
local sample=workspace.RailTies:FindFirstChild("Ballast",true)
local heights={[-17598]=1.86,[-17246]=1.22,[-2323]=1.42,[-15393]=.84,[-17910]=.76,[749]=.68}
for _,s in workspace:GetDescendants() do
 if not s:GetAttribute("OriginalSwitchSupport") then continue end
 local depth=heights[math.round(s.Position.X)]
 if not depth then continue end
 local function stoneBlock(size,cf)
  local b=Instance.new("Part")
  b.Anchored=true b.CanCollide=false b.CanTouch=false b.CanQuery=false
  b.Size=size b.CFrame=cf b.Material=sample.Material
  b.Color=s.Position.X<-3000 and Color3.fromRGB(144,144,143) or Color3.fromRGB(130,129,127)
  return b
 end
 local body=stoneBlock(Vector3.new(5+3*depth,depth,6.6+3*depth),CFrame.identity)
 local cuts={}
 for _,angle in {0,math.pi/2,math.pi,math.pi*1.5} do
  local x=math.abs(math.cos(angle))>.5 and 2.5 or 3.3
  -- The plane slopes down 1 stud per 1.5 studs of horizontal run.
  local cf=CFrame.Angles(0,angle,0)*CFrame.new(x,depth/2,0)*CFrame.Angles(0,0,-math.atan(1/1.5))*CFrame.new(0,5,0)
  table.insert(cuts,stoneBlock(Vector3.new(20,10,20),cf))
 end
 local out=game:GetService("GeometryService"):SubtractAsync(body,cuts,{CollisionFidelity=Enum.CollisionFidelity.Box,SplitApart=false})
 assert(#out==1)
 local p=out[1]
 p.Name="Shoulder"
 p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
 p.CFrame=s.CFrame*CFrame.new(0,(depth<.9 and -.10 or .20)-depth/2,6)*p.CFrame
 p.Parent=shoulder
 body:Destroy()
 for _,b in cuts do b:Destroy() end
end
assert(#shoulder:GetChildren()==6)
shoulder.Parent=finish
return #shoulder:GetChildren()
end
local summary=finishTrack()
local cells=gradeStands()
local shoulders=addShoulders()
return {track=summary,terrainCells=cells,shoulders=shoulders}
