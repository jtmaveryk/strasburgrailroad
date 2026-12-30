-- Studio Play client only. Use ArrivalServer with the converted library.
-- Fly past the seven local trains and zoom. Compare the identical camera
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
local function move(t)
 local u=(1-math.cos(t*math.pi*2))/2
 local zoom=math.max(0,1-math.abs(t-.72)/.105)
 local pos=Vector3.new(-913+1143*u,54-36*u,94-46*u)
 local aim=Vector3.new(-325+588*u,10,2)
 cam.FieldOfView=70-50*zoom*zoom*(3-2*zoom)
 cam.CFrame=CFrame.lookAt(pos,aim)
 cam.Focus=CFrame.new(aim)
end
local order={false,true,true,false,true,false,false,true}
local ok,err=pcall(function()
 cam.CameraType=Enum.CameraType.Scriptable
 for _,fade in order do
  workspace:SetAttribute("RailFinishFade",fade)
  move(0)
  updateFinishes(cam.CFrame.Position,cam)
  task.wait(1)
  local h={enabled=fade,frames={},updates={},triangles={},draws={},cpu={},gpu={}}
  local duration=14
  local elapsed,at=0,.18
  local high,low=0,1e9
  run.RenderStepped:Wait()
  repeat
   local dt=run.RenderStepped:Wait()
   elapsed+=dt
   move(math.min(1,elapsed/duration))
   if fade and elapsed>=at then
    local clock=os.clock()
    updateFinishes(cam.CFrame.Position,cam)
    table.insert(h.updates,math.round((os.clock()-clock)*1000000))
    at=elapsed+.18
   end
   table.insert(h.frames,math.round(dt*1000000))
   table.insert(h.triangles,stats.SceneTriangleCount)
   table.insert(h.draws,stats.SceneDrawcallCount)
   table.insert(h.cpu,math.round(stats.RenderCPUFrameTime*1000000))
   table.insert(h.gpu,math.round(stats.RenderGPUFrameTime*1000000))
   high=math.max(high,stats.SceneTriangleCount)
   low=math.min(low,stats.SceneTriangleCount)
  until elapsed>=duration
  assert(high-low>500000,"Frozen scene")
  local function summary(v,frame)
   table.sort(v)
   local function pick(p) return v[math.ceil(#v*p)] end
   local sum=0
   local count=0
   for _,t in v do sum+=t if frame and t>32000 then count+=1 end end
   return {mean=sum/#v,p50=pick(.5),p95=pick(.95),p99=pick(.99),worst=v[#v],count=#v,high=count}
  end
  local row={fade=fade,fps=#h.frames/elapsed,elapsed=elapsed,
   frames=summary(h.frames,true),tri=summary(h.triangles),draw=summary(h.draws),
   cpu=summary(h.cpu),gpu=summary(h.gpu)}
  if #h.updates>0 then row.updates=summary(h.updates) end
  table.insert(result.samples,row)
 end
end)
for _,v in selected do removeFinish(v) end
assert(not next(finishOwner) and not next(finishes))
workspace:SetAttribute("RailFinishFade",previous)
cam.CFrame=old cam.Focus=focus cam.CameraType=mode cam.FieldOfView=fov
if not ok then result.error=tostring(err) end
return game.HttpService:JSONEncode(result)
