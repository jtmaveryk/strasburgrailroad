-- Each atomic display includes both masts. No per-frame scans.
local tags = game:GetService("CollectionService")
local tween = game:GetService("TweenService")
local entries = {}
local dark = Color3.fromRGB(49, 6, 10)
local hot = Color3.fromRGB(78, 6, 6)
local dimRim = Color3.fromRGB(48, 4, 6)
local marker = Color3.fromRGB(97, 7, 7)
local led = Color3.fromRGB(151, 13, 10)

local function create(kind,parent,name)
	local obj=Instance.new(kind)
	obj.Name,obj.Parent=name,parent
	return obj
end

-- Created on the observing client only when a full-size head first lights.
local function optics(lens, focused, small)
	-- A refracted hotspot sits inside the optically dark outer glass.
	local ui=create("SurfaceGui",lens,"Fresnel")
	ui.Face,ui.CanvasSize,ui.MaxDistance=Enum.NormalId.Right,Vector2.new(160,160),420
	ui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
	ui.LightInfluence,ui.Enabled,ui.Brightness=0,false,1.6
	local radii=if small then {} elseif focused then {.84,.596,.367,.207} else {.89,.68,.445,.255}
	for i,size in radii do
		local zone=create("Frame",ui,"Fresnel zone")
		zone.AnchorPoint,zone.Position=Vector2.new(.5,.5),UDim2.fromScale(.5,.5)
		zone.Size,zone.BackgroundTransparency=UDim2.fromScale(size,size),if focused then .916-i*.025 else .825
		zone.BackgroundColor3=Color3.fromRGB(248,18+i*6,10)
		create("UICorner",zone,"Rim").CornerRadius=UDim.new(.5,0)
	end
	local core=create("Frame",ui,"Filament")
	core.AnchorPoint,core.Position=Vector2.new(.5,.5),UDim2.fromScale(.5,.5)
	core.Size,core.BackgroundColor3=if small then UDim2.fromScale(.32,.32) else UDim2.fromScale(.107,.061),Color3.fromRGB(255,135,96)
	create("UICorner",core,"Glint").CornerRadius=UDim.new(1,0)
	return ui
end

local function connect(display)
	if entries[display] or not display:IsDescendantOf(workspace) then return end
	local lamps, bell = {}, nil
	local focused = display:GetAttribute("Revision")==3
	for _, item in display:GetDescendants() do
		local phase = item:GetAttribute("LampPhase")
		if phase then
			local fade = item:GetAttribute("Filament")
			table.insert(lamps, {
				phase = phase, lens = item, head = item.Size.Y > 1, small = item:GetAttribute("SmallMarker"), spill = item:FindFirstChild("Spill"),
				warm = fade and tween:Create(item, TweenInfo.new(.075), {Color = if focused then dimRim else hot}),
				cool = fade and tween:Create(item, TweenInfo.new(.12), {Color = dark}),
			})
		elseif item:IsA("Sound") and item.Name == "MechanicalBell" then
			bell = item
		end
	end
	local function show()
		local phase = display:GetAttribute("Phase")
		for _, lamp in lamps do
			local on = phase ~= 0 and (lamp.phase == phase or lamp.phase == 3)
			if lamp.on == on then continue end
			lamp.on = on
			if lamp.spill then lamp.spill.Enabled = on end
			if on and (lamp.head or lamp.small) and not lamp.optics then
				lamp.optics = optics(lamp.lens, focused, lamp.small)
			end
			if lamp.optics then lamp.optics.Enabled = on end
			local lens = lamp.lens
			if lamp.warm then
				if on then
					lens.Material = Enum.Material.Neon
					lamp.warm:Play()
				else
					lamp.cool:Play()
					task.delay(.125, function()
						if not lamp.on and entries[display] then lens.Material = Enum.Material.Glass end
					end)
				end
			else
				lens.Material = if on then Enum.Material.Neon else Enum.Material.Glass
				lens.Color = if on then (if lamp.small then marker elseif lamp.head then Color3.fromRGB(112, 7, 5) else led) else dark
			end
		end
	end
	local fadeOut = bell and tween:Create(bell, TweenInfo.new(.47, Enum.EasingStyle.Sine), {Volume = 0})
	local function ring()
		if not bell then return end
		if display:GetAttribute("Ring") then
			fadeOut:Cancel()
			bell.Volume = bell:GetAttribute("Level")
			if not bell.Playing then bell:Play() end
		else
			if not bell.Playing then return end
			fadeOut:Play()
			task.delay(.49, function()
				if entries[display] and not display:GetAttribute("Ring") then bell:Stop() end
			end)
		end
	end
	entries[display] = {lamps = lamps, connections = {
		display:GetAttributeChangedSignal("Phase"):Connect(show),
		display:GetAttributeChangedSignal("Ring"):Connect(ring),
	}}
	show()
	ring()
end

local function remove(display)
	local entry = entries[display]
	if not entry then return end
	for _, connection in entry.connections do connection:Disconnect() end
	for _, lamp in entry.lamps do
		if lamp.optics then lamp.optics:Destroy() end
	end
	entries[display] = nil
end

tags:GetInstanceAddedSignal("CrossingDisplay"):Connect(connect)
tags:GetInstanceRemovedSignal("CrossingDisplay"):Connect(remove)
for _, display in tags:GetTagged("CrossingDisplay") do connect(display) end
