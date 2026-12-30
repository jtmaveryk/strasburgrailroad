-- Studio Edit, with the unparented archive loaded by the authoring tools.
-- Compare every active berth against the original using the same sensor.
local paradise = {
	["Empty FlatCar Freight Set Paradise"] = "Paradise 1",
	["Mixed Freight Set Paradise"] = "Paradise 2",
	["FlatCar Freight Set Paradise"] = "Paradise 3",
}

local function getBerth(board, template)
	if board.Name == "Paradise Freight Spawner" then
		local key = paradise[template.Name]
		return key and board.Parent:FindFirstChild(key)
	end
	local track = template:FindFirstChild("Track")
	local selector = board.ClickDetector.Script.ScreenGui.ViewportFrame.Script
	local ref = track and selector:FindFirstChild(track.Value)
	return ref and ref:IsA("ObjectValue") and ref.Value
end

-- Use the original track footprint. Visual meshes and inertial proxies can have
-- larger rotated bounds. The stored offset follows a moved or rotated template.
local function footprint(template)
	local relative = template:GetAttribute("StockSpawnFrame")
	local size = template:GetAttribute("StockSpawnSize")
	if typeof(relative) == "CFrame" and typeof(size) == "Vector3" then
		return template:GetPivot() * relative, size
	end
	return template:GetBoundingBox()
end

-- Extend the existing berth along the rails to cover long stock without blocking adjacent tracks.
local function region(sensor, template)
	local frame, size = sensor.CFrame, sensor.Size
	local cf, box = footprint(template)
	local alongX = size.X > size.Z
	local axis = if alongX then frame.RightVector else -frame.LookVector
	local half = (math.abs(axis:Dot(cf.RightVector)) * box.X
		+ math.abs(axis:Dot(cf.UpVector)) * box.Y
		+ math.abs(axis:Dot(cf.LookVector)) * box.Z) / 2
	local offset = axis:Dot(cf.Position - frame.Position)
	local extent = math.max(size.X, size.Z) / 2
	local low = math.min(-extent, offset - half)
	local high = math.max(extent, offset + half)
	local length = high - low
	local dims = if alongX then Vector3.new(length, size.Y, size.Z) else Vector3.new(size.X, size.Y, length)
	return frame + axis * ((low + high) / 2), dims
end
local function testRegion()
 local out={}
 for _,e in session.catalog do
  local m=e.model
  if not e.id:match("^stock") or not m:GetAttribute("StockBuild") then continue end
  local orig=session.referenceById[e.id]
  local cp,cs=m:GetBoundingBox()
  local op,os=orig:GetBoundingBox()
  local item={id=e.id,name=m.Name,checked={},converted=m:GetAttribute("RailMeshVersion")==1,center=(cp.Position-op.Position).Magnitude,extent=(cs-os).Magnitude,
   pivot=(m:GetPivot().Position-orig:GetPivot().Position).Magnitude,primary=m.PrimaryPart and m.PrimaryPart.Name or "",delta=0}
  local refs={}
  for _,board in workspace.Spawners:GetChildren() do
   if not board:FindFirstChild("ClickDetector") then continue end
   local ok,s=pcall(getBerth,board,m)
   if not ok or not s or refs[s] then continue end
   refs[s]=true
   local of,oz=region(s,orig)
   local nf,nz=region(s,m)
   local delta=(of.Position-nf.Position).Magnitude+(oz-nz).Magnitude*.5
   local d={sensor=s.Name,original=math.max(oz.X,oz.Z),new=math.max(nz.X,nz.Z),error=delta}
   item.delta=math.max(item.delta,delta)
   table.insert(item.checked,d)
  end
  table.insert(out,item)
 end
 return json:JSONEncode(out)
end
return testRegion()
