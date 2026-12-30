-- Tagged effects follow streaming. There are no scans of the world or per-part frame events.
-- One listener per player. Legacy stock enabled this input on the first compatible spawn.
local localPlayer = game:GetService("Players").LocalPlayer
local mouse = localPlayer:GetMouse()
mouse.Button1Down:Connect(function()
	if not workspace:GetAttribute("RailStockMouse") then return end
	local backpack = localPlayer:FindFirstChildOfClass("Backpack")
	if backpack and backpack:FindFirstChild("ROBLOXInteraction") then return end
	local target = mouse.Target
	local remote = target and target:FindFirstChild("ROBLOXInteractionEvent")
	if remote and remote:IsA("RemoteEvent") then remote:FireServer() end
end)

local tags = game:GetService("CollectionService")
local function observe(name, add, remove)
	tags:GetInstanceAddedSignal(name):Connect(add)
	tags:GetInstanceRemovedSignal(name):Connect(remove)
	for _, obj in tags:GetTagged(name) do add(obj) end
end

local function watch(name, init)
	local entries = {}
	observe(name, function(item)
		local part = if item:IsA("BasePart") then item else item:FindFirstAncestorWhichIsA("BasePart")
		if part and part:IsDescendantOf(workspace) then
			local entry = { part = part }
			if init then init(item, entry) end
			entries[item] = entry
		end
	end, function(item) entries[item] = nil end)
	return entries
end

local audio = watch("RailRolling", function(sound, info)
	info.exhaust = sound.Parent.Name == "Sounds" or sound.Parent.Name == "Chuffing" or sound.Name == "Exhaust"
	info.pitch = sound:GetAttribute("PitchCurve")
	info.volume = sound:GetAttribute("VolumeCurve")
	info.distance = math.min(1200, sound.RollOffMaxDistance)
end)
local emitters = watch("RailSteam", function(emitter, info)
	info.rate = emitter:GetAttribute("BaseRate") or emitter.Rate
	info.threshold = emitter:GetAttribute("SpeedThreshold")
	info.above = emitter:GetAttribute("AboveThreshold")
	info.fire = emitter.Name == "Fire"
end)
local lamps = watch("RailDownlight", function(light, info)
	info.brightness = light:GetAttribute("NearBrightness") or light.Brightness
	info.nightPower = light:GetAttribute("CoachPower")
	if info.nightPower then info.dayColor = light.Color end
	info.shadow = light:GetAttribute("NearShadows") == true
end)
local colors = watch("RailFestoon")
local flags = watch("RailPennant")
local flagIds = {
	440821546,440821646,440821766,440822311,440823132,440823493,440823602,440823734,
	440823940,440824067,440824314,440824941,440825077,440825340,440825848,440826132,
}
local frames = {}
for i, id in flagIds do frames[i] = "rbxassetid://" .. id end

local function updateAudio(eye)
	for sound, info in audio do
		local part = info.part
		local near = (part.Position-eye).Magnitude <= info.distance and sound.SoundId ~= ""
		local velocity = part.AssemblyLinearVelocity
		local body = near and part.AssemblyRootPart
		local guided = body and body.Name=="RailBody" and body:GetAttribute("RailSpeed")
		local speed = if guided then math.abs(guided) elseif near then math.sqrt(velocity.X^2 + velocity.Z^2) else 0
		local moving = speed > (if info.running then 0.38 else 0.8)
		if not moving then
			if sound.IsPlaying then sound:Pause() end
			info.running, info.speed = false, nil
			continue
		end
		info.running = true
		local step = math.floor(speed*4 + 0.5)/4
		if step ~= info.speed then
			local p, v = info.pitch, info.volume
			if p then sound.PlaybackSpeed = math.clamp(step/p.X + p.Y, if info.exhaust then 0.38 else 0.05, 20) end
			if v then
				local base = math.clamp(step/v.X + v.Y, 0, 10)
				-- Some steam kits only reached 0.057 volume at the first notch.
				if info.exhaust then base = math.max(base, math.min(step/10, 1) * 0.52) end
				sound.Volume = base
			end
			info.speed = step
		end
		if not sound.IsPlaying and sound.Volume > 0.001 then
			local now = os.clock()
			if now >= (info.retry or 0) then
				info.retry = now + 0.35
				if sound.IsPaused and sound.TimePosition > 0 then sound:Resume() else sound:Play() end
			end
		end
	end
end

local function updateEffects(eye)
	for emitter, info in emitters do
		local part = info.part
		local distance = (eye - part.Position).Magnitude
		local near = if info.fire then 125 else 265
		local far = if info.fire then 330 else 920
		local scale = if distance < near then 1 elseif distance < far then 0.35 else 0
		if info.scale ~= scale then
			emitter.Rate = info.rate * scale
			info.scale = scale
		end
		if info.threshold then
			local active = distance < far and (math.floor(part.AssemblyLinearVelocity.Magnitude) > info.threshold) == info.above
			if emitter.Enabled ~= active then emitter.Enabled = active end
		end
	end
	local dusk = math.clamp((.09-game.Lighting:GetSunDirection().Y)/.19,0,1)
	for light, info in lamps do
		local distance = (eye - info.part.Position).Magnitude
		local scale = math.clamp(math.round((460-distance)/20) / 7, 0, 1)
		if info.scale ~= scale or (info.nightPower and info.dusk ~= dusk) then
			local power = info.brightness
			if info.nightPower then
				power = math.lerp(power,info.nightPower,dusk)
				light.Color = info.dayColor:Lerp(Color3.fromRGB(255,216,162),dusk)
				info.dusk = dusk
			end
			light.Brightness = power * scale
			info.scale = scale
		end
		if info.shadow then
			local shadows = distance < (if light.Shadows then 115 else 92)
			if light.Shadows ~= shadows then light.Shadows = shadows end
		end
	end
end

-- Group trim by rigid parent and projected size. Only touch parts on a threshold crossing.
local groups, membership = {}, {}
observe("RailFineDetail", function(part)
	if not part:IsDescendantOf(workspace) then return end
	local size = part:GetAttribute("DetailSize") or part.Size.Magnitude
	local limit = if size < 0.2 then 36 elseif size < 0.42 then 68
		elseif size < 0.7 then 110 elseif size < 1.6 then 200 elseif size < 2.8 then 340 else 490
	local parent = part.Parent
	local bins = groups[parent] or {}
	groups[parent] = bins
	-- Separate front and rear clusters on long engines so a close rivet never follows a distant one.
	local key = if limit <= 110 then tostring(math.floor(part.Position.X/20)) .. "/" .. tostring(math.floor(part.Position.Z/20)) .. "/" .. limit else limit
	local group = bins[key] or { parts = {}, hidden = false, parent = parent, limit = limit, key = key }
	bins[key] = group
	group.parts[part] = true
	membership[part] = group
	part.LocalTransparencyModifier = if group.hidden then 1 else 0
end, function(part)
	local group = membership[part]
	if not group then return end
	membership[part] = nil
	group.parts[part] = nil
	if not next(group.parts) then
		local bins = groups[group.parent]
		bins[group.key] = nil
		if not next(bins) then groups[group.parent] = nil end
	end
end)

local function updateTrim(eye, camera)
	local zoom = math.clamp(0.7 / math.tan(math.rad(camera.FieldOfView * 0.5)), 0.8, 8)
	for _, bins in groups do
		for _, group in bins do
			local ref = next(group.parts)
			local distance = (eye-ref.Position).Magnitude
			local hide = distance > group.limit * zoom * (if group.hidden then 0.9 else 1)
			if hide ~= group.hidden then
				group.hidden = hide
				for part in group.parts do part.LocalTransparencyModifier = if hide then 1 else 0 end
			end
		end
	end
end

local nextAudio, nextEffect, nextColor = 0, 0, 0
while true do
	local camera = workspace.CurrentCamera
	local active = false
	if camera then
		local eye = camera.CFrame.Position
		local now = os.clock()
		if now >= nextAudio then
			updateAudio(eye)
			nextAudio = now + 0.09
		end
		if now >= nextEffect then
			updateEffects(eye)
			updateTrim(eye, camera)
			nextEffect = now + 0.18
		end
		if now >= nextColor then
			nextColor = now + 0.5
			for part in colors do
				if (eye - part.Position).Magnitude < 425 then part.BrickColor = BrickColor.Random() end
			end
		end
		if next(flags) then
			local index = math.floor(workspace:GetServerTimeNow()*24) % #frames + 1
			for mesh, info in flags do
				local near = (eye - info.part.Position).Magnitude < 360
				local desired = if near then index else 1
				if info.frame ~= desired then mesh.MeshId = frames[desired] info.frame = desired end
				active = active or near
			end
		end
	end
	task.wait(if active then 1/30 elseif next(audio) then 0.1 else 0.2)
end
