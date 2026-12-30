-- Studio Play client only. Use ArrivalServer with the converted library.
-- Leave the same seven local trains in place. Compare the identical camera
-- at each finish setting, then restore the player's original camera.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and run:IsRunning() and game.PlaceId==5690559708)
local stats=game:GetService("Stats")
local cam=workspace.CurrentCamera
local old,focus,mode,fov=cam.CFrame,cam.Focus,cam.CameraType,cam.FieldOfView
local result={models={},samples={},viewport=tostring(cam.ViewportSize),quality=tostring(settings().Rendering.QualityLevel),
 clock=game.Lighting.ClockTime}
local previous=workspace:GetAttribute("RailFinishFade")
assert(previous==nil)
local function take(sec)
 local ms,cpu,gpu,draw,tri={},{},{},{},{}
 local elapsed=0
 run.RenderStepped:Wait()
 repeat
  local dt=run.RenderStepped:Wait()
  elapsed+=dt
  ms[#ms+1]=dt*1000
  draw[#draw+1]=stats.SceneDrawcallCount
  tri[#tri+1]=stats.SceneTriangleCount
  cpu[#cpu+1]=stats.RenderCPUFrameTime*1000
  gpu[#gpu+1]=stats.RenderGPUFrameTime*1000
 until elapsed>=sec
 local function pct(t,p)
  table.sort(t)
  return t[math.ceil(#t*p)]
 end
 local function round(x) return math.round(x*1000)/1000 end
 return {draw=pct(draw,.5),tri=pct(tri,.5),triP10=pct(tri,.1),triP90=pct(tri,.9),frames=#ms,
  ms=round(pct(ms,.5)),p95=round(pct(ms,.95)),fps=round(#ms/elapsed),cpu=round(pct(cpu,.5)),gpu=round(pct(gpu,.5))}
end

local detailAssets = {
 ["rbxassetid://319943116"] = true,
 ["rbxassetid://10371675"] = true,
 ["rbxassetid://321649430"] = true,
}
local function measure(face,p)
 local s=p.Size
 local n=Vector3.FromNormalId(face):Abs()
 local xyz=(Vector3.one-n)*s
 local longest=math.max(xyz.X,xyz.Y,xyz.Z)
 local shortest=xyz.X+xyz.Y+xyz.Z-longest
 return longest,shortest
end
local function finishAllowed(v)
 if not v:IsA("Texture") or not detailAssets[v.Texture] or v.Transparency<.74 or v.Transparency>=1 then return false end
 local p=v.Parent
 if not p or not p:IsA("BasePart") or p.Transparency~=0 or p.Material==Enum.Material.Glass or p.Material==Enum.Material.Neon then return false end
 local major,minor=measure(v.Face,p)
 return major<=15 and minor<=5
end
-- Faint repeating finishes only. The tag is on each Texture so late arrivals
-- from streaming also join the group. Decals and window textures stay visible.
local finishes, finishOwner = {}, {}
local function addFinish(texture)
	if finishOwner[texture] or not texture:IsA("Texture") or not texture:IsDescendantOf(workspace) then return end
	local part = texture.Parent
	if not part or not part:IsA("BasePart") then return end
	local face = (Vector3.one - Vector3.FromNormalId(texture.Face):Abs()) * part.Size
	local major = math.max(face.X, face.Y, face.Z)
	local minor = face.X + face.Y + face.Z - major
	local distance = math.max(200, major * 28, minor * 100)
	local group = finishes[part]
	if not group then
		group = { layers = {}, far = 0 }
		finishes[part] = group
	end
	group.far = math.max(group.far, distance * 1.25)
	group.state = nil
	group.layers[texture] = { distance = distance, alpha = 0, original = texture.LocalTransparencyModifier }
	finishOwner[texture] = part
end

local function removeFinish(texture)
	local part = finishOwner[texture]
	if not part then return end
	local group = finishes[part]
	local layer = group.layers[texture]
	if layer.alpha ~= 0 then texture.LocalTransparencyModifier = layer.original end
	finishOwner[texture] = nil
	group.layers[texture] = nil
	if not next(group.layers) then finishes[part] = nil end
end

local function updateFinishes(eye, camera)
	if not next(finishes) then return end
	-- Keep the near range on small screens and let zoom reveal distant detail.
	local focal = math.max(1, camera.ViewportSize.Y / 764) *
		math.max(1, math.tan(math.rad(35)) / math.tan(math.rad(camera.FieldOfView * 0.5)))
	local enabled = workspace:GetAttribute("RailFinishFade") ~= false
	for part, group in finishes do
		local distance = if enabled then (part.Position - eye).Magnitude / focal else 0
		local state = if distance <= 200 then 0 elseif distance >= group.far then 1 else nil
		if state ~= nil and state == group.state then continue end
		group.state = state
		for texture, layer in group.layers do
			local alpha = state or math.clamp(math.round((distance / layer.distance - 1) * 16), 0, 4) * 0.25
			if alpha ~= layer.alpha then
				texture.LocalTransparencyModifier = layer.original + (1 - layer.original) * alpha
				layer.alpha = alpha
			end
		end
	end
end
local selected={}
for _,m in workspace:GetChildren() do
 if m:GetAttribute("RailArrivalTrial")~="RailroadStock" then continue end
 assert(m:GetAttribute("StockBuild")==1 and m:GetAttribute("RailMeshVersion")==1)
 local n=0
 for _,v in m:GetDescendants() do
  if not finishAllowed(v) then continue end
  assert(v.LocalTransparencyModifier==0)
  n+=1
  addFinish(v)
  table.insert(selected,v)
 end
 result.models[m:GetAttribute("StockId")]=n
end
assert(#selected>0)
local tag=0
for _,g in finishes do tag+=1 end
result.parts=tag
local function show(fade)
 workspace:SetAttribute("RailFinishFade",fade)
 local start=os.clock()
 updateFinishes(cam.CFrame.Position,cam)
 local first=(os.clock()-start)*1000
 task.wait(.7)
 local n,half=0,0
 for _,v in selected do
  local alpha=v.LocalTransparencyModifier
  if alpha>0 then
   assert(fade)
   if alpha==1 then n+=1 else half+=1 end
  end
 end
 local t=os.clock()
 for i=1,20 do updateFinishes(cam.CFrame.Position,cam) end
 local cost=(os.clock()-t)*50
 local counter=0
 local handle=run.Heartbeat:Connect(function(dt)
  counter+=dt
  if counter>=.18 then
   updateFinishes(cam.CFrame.Position,cam)
   counter=0
  end
 end)
 local data=take(3.5)
 handle:Disconnect()
 data.partial=half
 data.hidden=n
 data.enabled=fade
 data.update=cost
 data.change=first
 return data
end
local ok,err=pcall(function()
 cam.CameraType=Enum.CameraType.Scriptable
 local function view(name,pos,aim,angle)
  cam.FieldOfView=angle
  cam.CFrame=CFrame.lookAt(pos,aim)
  cam.Focus=CFrame.new(aim)
  task.wait(.5)
  for _,fade in {false,true,true,false} do
   local data=show(fade)
   data.name=name
   table.insert(result.samples,data)
  end
 end
 view("yard",Vector3.new(-840,60,92),Vector3.new(-350,7,1),70)
 view("platform",Vector3.new(-140,18,-55),Vector3.new(160,9,-16),70)
 view("engines",Vector3.new(-630,24,-108),Vector3.new(-683,11,-45),70)
 view("zoom",Vector3.new(-840,60,92),Vector3.new(-350,7,1),20)
end)
for _,v in selected do removeFinish(v) end
assert(not next(finishOwner) and not next(finishes))
workspace:SetAttribute("RailFinishFade",previous)
cam.CFrame=old cam.Focus=focus cam.CameraType=mode cam.FieldOfView=fov
if not ok then result.error=tostring(err) end
return game.HttpService:JSONEncode(result)
