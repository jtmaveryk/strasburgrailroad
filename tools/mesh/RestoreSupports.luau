-- One-time edit of the converted library. Mark the original attachment frames explicitly.
-- StockRig consumes only these links. The flapping bell, hinges and running gear stay free.
local function restoreSupports(install)
 local plan,report,used={},{},{}
 local function attach(m,component,frame,kind)
  local id=m:GetAttribute("StockId")
  assert(component and component:IsA("BasePart") and component:IsDescendantOf(m),id..": missing "..kind)
  assert(frame and frame:IsA("BasePart") and frame:IsDescendantOf(m) and frame~=component,id..": invalid frame for "..kind)
  assert(component.Anchored and frame.Anchored and not used[component],id..": unexpected state in "..kind)
  assert(not component:FindFirstChild("StockRigSupport"),id.." support already exists")
  used[component]=true
  table.insert(plan,{component,frame})
  local n=#m:GetFullName()+2
  table.insert(report,{id=id,name=m.Name,kind=kind,child=component:GetFullName():sub(n),frame=frame:GetFullName():sub(n),
   position={component.Position.X,component.Position.Y,component.Position.Z},mass=component.Mass})
 end
 local total=0
 for _,m in lib:GetChildren() do
  local id=m:GetAttribute("StockId")
  local i=tonumber(id:match("^stock%-(%d+)$"))
  local start=#plan
  if table.find({3,86,99,100,101},i) then
   local tender=m["GTW E12 Tender"]
   local cap=tender["cap of the day :hat:"]
   local ref=assert(cap.Ba.PointOne:FindFirstChildOfClass("WeldConstraint"))
   assert(ref.Part0==cap.Ba.PointOne and ref.Part1.Parent==tender and ref.Enabled)
   attach(m,cap.Aa.PointTwo,ref.Part1,"cover")
   attach(m,cap.Show,ref.Part1,"cover control")
   assert(#plan==start+2)
  elseif i==39 then
   local tender=m["ex. USRA Tender"]
   for _,v in tender:GetChildren() do
    if v:IsA("Model") and v.Name=="Curve" and v:FindFirstChild("LineSegment") then
     assert(v:FindFirstChild("DetailMass") and v:FindFirstChildOfClass("MeshPart"))
     attach(m,v.LineSegment,tender.AHandle,"decorative curve")
    end
   end
   assert(#plan==start+4,"Unexpected number of holiday curves")
  elseif i==91 then
   local engine=m["ex. GTW E12"]
   for _,v in engine:GetChildren() do
    if v:IsA("Model") and v.Name=="Model" and v:FindFirstChild("Flag") then
     assert(#v:GetChildren()==1 and v.Flag:FindFirstChildOfClass("FileMesh"))
     attach(m,v.Flag,engine.AHandle,"flag")
    end
   end
   attach(m,engine["AnimatedBell Kit (Manual)"].Bell.Operator.Clicker,engine.AHandle,"bell control")
   assert(#plan==start+3)
  elseif i==41 or i==42 then
   local engine=m.Model.Engine
   for _,v in engine:GetDescendants() do
    if v:IsA("ParticleEmitter") and v.Name=="Sparks" and v.Parent.Parent:IsA("UnionOperation")
     and v.Parent:FindFirstChild("Main Light.") then
     assert(not v.Parent.CanCollide and v.Parent.Transparency==1)
     attach(m,v.Parent,v.Parent.Parent,"spark emitter")
    end
   end
   for _,horn in engine:GetDescendants() do
    if horn.Name=="Horn" and horn:IsA("BasePart") and horn.Parent:IsA("Script") and horn.Parent.Parent.Name=="On" then
     assert(horn.Transparency==1 and not horn.CanCollide and #horn:GetChildren()==0)
     attach(m,horn,engine.AHandle,"horn placeholder")
    end
   end
   assert(#plan==start+3)
  elseif i==59 then
   local engine=m.Model["SRC 4 Engine"]
   for _,v in engine:GetChildren() do
    if v.Name=="Model" and v:IsA("Model") and #v:GetChildren()==2 then
     local p=v:FindFirstChild("Part")
     if p and p:FindFirstChild("Decal") and p.Decal.Texture=="rbxassetid://10326828735" then
      for _,q in v:GetChildren() do assert(q:IsA("BasePart") and q.Decal.Texture==p.Decal.Texture) end
      assert(v:FindFirstChildWhichIsA("BasePart")==p)
      attach(m,p,engine.AHandle,"paired side markings")
     end
    end
   end
   assert(#plan==start+1)
  end
  if #plan>start then
   assert(m:GetAttribute("StockBuild")==1 and m:GetAttribute("RailMeshVersion")==1)
   total+=1
  end
 end
 assert(total==10 and #plan==24,"Support inventory changed")
 if install then
  for _,pair in plan do
   local link=Instance.new("ObjectValue")
   link.Name="StockRigSupport"
   link.Value=pair[2]
   link.Parent=pair[1]
  end
 end
 return json:JSONEncode(report)
end
