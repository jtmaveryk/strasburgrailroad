-- Capture the physical footprint once from the backed-up Part models.
-- Run after confirming an archived source for every selectable StockId.
local function buildBerthBounds()
 local plans={}
 for _,m in lib:GetChildren() do
  if not m:GetAttribute("StockBuild") then continue end
  local id=assert(m:GetAttribute("StockId"))
  local ref=assert(session.referenceById[id])
  assert(m.Name==ref.Name and not m:GetAttribute("StockSpawnFrame") and not m:GetAttribute("StockSpawnSize"))
  local cf,size=ref:GetBoundingBox()
  local pivot=ref:GetPivot()
  assert((m:GetPivot().Position-pivot.Position).Magnitude<.01 and (m:GetPivot().RightVector-pivot.RightVector).Magnitude<.0001)
  local offset=pivot:ToObjectSpace(cf)
  assert((m:GetPivot()*offset).Position:FuzzyEq(cf.Position,.001))
  table.insert(plans,{m,offset,size})
 end
 assert(#plans==83)
 return plans
end
local function patchBounds(plans,apply)
 for _,r in plans do
  local m=r[1]
  m:SetAttribute("StockSpawnFrame",if apply then r[2] else nil)
  m:SetAttribute("StockSpawnSize",if apply then r[3] else nil)
 end
end
-- Reproduce the original menu heading, including the angled Paradise yard.
-- Calculate a tight visible box using the intact stock, before visual batches.
local function initialHeading(parts)
 table.sort(parts,function(a,b) return a[2]>b[2] end)
 local count=math.min(#parts,340)
 assert(count>0)
 local x,z=0,0
 for i=1,count do
  local p=parts[i][1].Position
  x+=p.X z+=p.Z
 end
 x/=count z/=count
 local xx,xz,zz=0,0,0
 for i=1,count do
  local p=parts[i][1].Position
  local a,b=p.X-x,p.Z-z
  xx+=a*a xz+=a*b zz+=b*b
 end
 local angle=math.atan2(2*xz,xx-zz)/2
 if math.abs(angle)<.15 then angle=0 end
 return CFrame.fromMatrix(Vector3.new(x,0,z),Vector3.new(math.cos(angle),0,math.sin(angle)),Vector3.yAxis)
end
local function calcFrame(ref)
 local items={}
 for _,p in ref:GetDescendants() do
  if not p:IsA("BasePart") or p.Transparency>=.98 or p:IsA("Seat") or p:IsA("VehicleSeat") or p:FindFirstAncestor("GUI Drive") or p.Name=="Delete" then continue end
  local s=p.Size
  local a=s.X*s.Y+s.Y*s.Z+s.X*s.Z
  if p:FindFirstChildWhichIsA("Decal") then a*=3 end
  if p:IsA("MeshPart") or p:IsA("PartOperation") then a*=1.4 end
  table.insert(items,{p,a})
 end
 local frame=initialHeading(items)
 local lo,hi=Vector3.one*math.huge,-Vector3.one*math.huge
 for _,entry in items do
  local p=entry[1]
  local cf=frame:ToObjectSpace(p.ExtentsCFrame)
  local s=p.ExtentsSize
  local m=p:FindFirstChildWhichIsA("DataModelMesh")
  if m then
   cf=frame:ToObjectSpace(p.CFrame*CFrame.new(m.Offset))
   if not m:IsA("SpecialMesh") or m.MeshType~=Enum.MeshType.FileMesh then
    s=p.Size*m.Scale:Abs()
   end
  end
  local h=(cf.XVector:Abs()*s.X+cf.YVector:Abs()*s.Y+cf.ZVector:Abs()*s.Z)*.5
  lo=lo:Min(cf.Position-h) hi=hi:Max(cf.Position+h)
 end
 local center=frame*CFrame.new((hi+lo)*.5)
 return {offset=ref:GetPivot():ToObjectSpace(center),size=hi-lo}
end
local function previewFrames()
 local out={} local n=0
 for _,m in lib:GetChildren() do
  if not m:GetAttribute("StockBuild") then continue end
  local ref=assert(session.referenceById[m:GetAttribute("StockId")])
  assert(not m:GetAttribute("StockPreviewFrame") and not m:GetAttribute("StockPreviewSize"))
  out[m]=calcFrame(ref) n+=1
  if n%3==0 then task.wait() end
 end
 assert(n==83)
 session.previewBounds=out
 return n
end
local function applyFrames(source)
 local ready=assert(session.previewBounds)
 local target=game.ServerScriptService.StockPreview
 local prior=target.Source
 local n=0
 for model,x in ready do
  assert(model.Parent==lib and model:GetAttribute("StockBuild") and not model:GetAttribute("StockPreviewFrame") and not model:GetAttribute("StockPreviewSize"))
  assert(x.size.X>0 and x.size.Y>0 and x.size.Z>0)
  n+=1
 end
 assert(n==83)
 local ok,msg=pcall(function()
  for model,x in ready do
   model:SetAttribute("StockPreviewFrame",x.offset)
   model:SetAttribute("StockPreviewSize",x.size)
  end
  target.Source=source
  assert(target.Source:find("StockPreviewFrame",1,true))
 end)
 if not ok then
  for model in ready do model:SetAttribute("StockPreviewFrame",nil) model:SetAttribute("StockPreviewSize",nil) end
  if target.Source~=prior then target.Source=prior end
  error(msg)
 end
 return n
end
