-- Studio Edit, canonical R6 and R15 body sizes with nominal seated joint angles.
-- Compare the same four seat anchors against the actual uploaded cab triangles.
-- The block envelope is conservative at the elbows and near the beveled seat seams.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local A=game:GetService("AssetService")
local Players=game:GetService("Players")
local tmp=game.ServerStorage.RailroadStock["765"]
assert(tmp:GetAttribute("RailDrive") and tmp:GetAttribute("NKP765Graphite")==1)
local function fmt(v)
 return string.format("%.3f %.3f %.3f",v.X,v.Y,v.Z)
end
local desc=Instance.new("HumanoidDescription")
local state={}
for _,r in {"R6","R15"} do
 state[r]=Players:CreateHumanoidModelFromDescriptionAsync(desc,Enum.HumanoidRigType[r])
end
desc:Destroy()
local function sizeRig(model,rig,seat)
 local root=rig.HumanoidRootPart
 local isR6=rig:FindFirstChild("Torso")~=nil
 local groups={}
 local function place(part,cf)
  groups[part]=cf
  for _,j in rig:GetDescendants() do
   local a,b,p0,p1
   if j:IsA("Motor6D") then a,b,p0,p1=j.Part0,j.Part1,j.C0.Position,j.C1.Position
   elseif j:IsA("AnimationConstraint") then a,b,p0,p1=j.Attachment0.Parent,j.Attachment1.Parent,j.Attachment0.Position,j.Attachment1.Position end
   if a~=part then continue end
   local tilt=0
   if j.Name:find("Hip") then tilt=if isR6 then 90 else 84
   elseif j.Name:find("Knee") then tilt=-80
   elseif j.Name:find("Ankle") then tilt=-4
   elseif j.Name:find("Shoulder") then tilt=if isR6 then 21 else 11
   elseif j.Name:find("Elbow") then tilt=41 end
   local nextCF=cf*CFrame.new(p0)*CFrame.Angles(math.rad(tilt),0,0)*CFrame.new(-p1)
   place(b,nextCF)
  end
 end
 place(root,seat.CFrame*CFrame.new(0,seat.Size.Y/2+1.5,0))
 return groups
end
local offset=Vector3.new(-600,0,-23.34495)
local test={}
for _,seat in {tmp["GUI Drive"].Drive,tmp["GUI Drive"].FiremanSeat,tmp["Left relief seat"],tmp["Right relief seat"]} do
 for _,rig in {"R6","R15"} do
  local limbs={}
  for part,cf in sizeRig(tmp,state[rig],seat) do
   if part.Name~="HumanoidRootPart" then
    local u=part.Size*.5
    local inv=cf:Inverse()
    table.insert(limbs,{id=part.Name,inv=inv,half=u,})
   end
  end
  table.insert(test,{limbs=limbs,seat=seat,rig=rig,items={}})
 end
end
local function gap(q,t)
 local w=(t.inv*q):Abs()-t.half
 return math.max(w.X,w.Y,w.Z)
end
local cnt=0
for _,p in tmp:GetDescendants() do
 if not p:IsA("MeshPart") or p.Transparency>.99 then continue end
 local cf=p.CFrame
 local half=(cf.XVector:Abs()*p.Size.X+cf.YVector:Abs()*p.Size.Y+cf.ZVector:Abs()*p.Size.Z)*.5
 local center=p.Position-offset
 if math.abs(center.X+86)>half.X+4.36 or math.abs(center.Y-14.79)>half.Y+2.90 or math.abs(center.Z)+half.Z<2.45 then continue end
 local m=A:CreateEditableMeshAsync(p.MeshContent)
 local scale=p.Size/p.MeshSize
 local joints={NKP_Reverse={"Reverse",-.31,.62,0},NKP_AutoBrake={"AutoBrake",0,.88,1},NKP_IndBrake={"IndBrake",0,.84,1},NKP_Throttle={"Throttle",0,.688,0}}
 local pts,flag={},{}
 local function query(q)
  if q.X> -682.09 or q.X< -690.26 or math.abs(q.Z-offset.Z)<2.46 or q.Y<11.09 or q.Y>17.65 then return end
  if not flag[q] then flag[q]=true table.insert(pts,q) end
 end
 for _,v in m:GetVertices() do query(p.CFrame*(m:GetPosition(v)*scale)) end
 for _,f in m:GetFaces() do
  local a,b,c=unpack(m:GetFaceVertices(f))
  local u,v,w=m:GetPosition(a),m:GetPosition(b),m:GetPosition(c)
  -- The jambs are large triangles. Include the surface behind each
  -- relief seat, where an avatar's elbow can touch between vertices.
  if p.Name=="NKP_CabReturns" then
   for i=0,24 do
    for j=0,24-i do
     query(p.CFrame*((u+(v-u)*i/24+(w-u)*j/24)*scale))
    end
   end
  end
  if (u-v).Magnitude+(v-w).Magnitude+(u-w).Magnitude>.14 then
   query(p.CFrame*((u+v+w)/3*scale))
   query(p.CFrame*((v+w)/2*scale))
   query(p.CFrame*((v+u)/2*scale))
   query(p.CFrame*((u+w)/2*scale))
  end
 end
 local travel=joints[p.Name]
 if travel then
  local pivot=tmp.AHandle[travel[1]]
  local axis=pivot.Part0.CFrame*pivot.C0
  local count=#pts
  for k=0,16 do
   local a=-(travel[2]+travel[3]*k/16)
   local motion=axis*(if travel[4]==1 then CFrame.Angles(0,a,0) else CFrame.Angles(0,0,a))*axis:Inverse()
   for i=1,count do query(motion*pts[i]) end
  end
 end
 for _,s in test do
  local front=s.seat.Position.X
  local side=s.seat.Position.Z
  local f=.0001
  local culprit
  for _,pt in pts do
   if math.abs(pt.X-front)>2.925 or math.abs(pt.Z-side)>2.148 then continue end
   for _,j in s.limbs do
    local d=gap(pt,j)
    if d<f then f=d culprit=j.id.." at "..fmt(pt-offset) end
   end
  end
  if f<-.027 then table.insert(s.items,string.format("%s (%.3f) %s",p.Name:sub(5),-f,culprit)) end
 end
 m:Destroy()
 cnt+=#pts
 task.wait()
end
local errors={}
for _,s in test do
 if #s.items>0 then table.insert(errors,s.seat.Name.." "..s.rig.." "..table.concat(s.items,", ")) end
end
state.R6:Destroy()
state.R15:Destroy()
assert(cnt>15000 and #errors==0,table.concat(errors,"\n"))
return ("%d cab surface samples and control poses clear of four seats with R6 and R15 reference rigs"):format(cnt)
