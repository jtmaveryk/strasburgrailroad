-- Run once in Edit. Both physics modes clone the stock templates.
assert(game.PlaceId == 5690559708 and not game:GetService("RunService"):IsRunning())
local storage = game:GetService("ServerStorage")
local stock = storage.RailroadStock
local changed, converted, total = 0, 0, 0

-- The two switchers have dormant Smoke objects. ParticleEmitter supports
-- environmental lighting. Preserve their names, tint, rise speed and off state.
for _, name in {"SRC 8618", "Strasburg Mavis"} do
	for _, port in {"Smoke1", "Smoke2"} do
		local old = stock[name].Body[port].Smoke
		if old:IsA("Smoke") then
			assert(not old.Enabled and #old:GetChildren() == 0)
			local p = Instance.new("ParticleEmitter")
			p.Name = old.Name
			p.Enabled = false
			p.Texture = "rbxasset://textures/particles/smoke_main.dds"
			p.Color = ColorSequence.new(old.Color)
			p.Speed = NumberRange.new(old.RiseVelocity)
			p.Size = NumberSequence.new(old.Size, old.Size * 3)
			p.Transparency = NumberSequence.new(1 - old.Opacity, 1)
			p.Lifetime = NumberRange.new(1, 2)
			p.Rate = 10
			p.Parent = old.Parent
			old:Destroy()
			converted += 1
		end
	end
end

-- Match the fleet's smoke textures in both URL formats. Some sparks share
-- a steam texture. Fireboxes and headlight halos have their own textures.
local textures = {
	["258128463"] = true, ["5681013209"] = true, ["254711773"] = true,
	["319311816"] = true, ["8073306083"] = true, ["10034873151"] = true,
}
local function apply(p)
	if p.LightInfluence ~= 1 or p.LightEmission ~= 0 then
		p.LightInfluence = 1
		p.LightEmission = 0
		changed += 1
	end
	total += 1
end
for _, root in {stock, storage["Museum Interior"]} do
	for i, p in root:GetDescendants() do
		if i % 10000 == 0 then task.wait() end
		if p:IsA("ParticleEmitter") and p.Name ~= "Sparks"
			and (p.Texture == "rbxasset://textures/particles/smoke_main.dds" or textures[p.Texture:match("%d+$")]) then
			apply(p)
		end
	end
end

-- Display locomotives and the spare locomotive in storage. Leave the
-- RailDriveRollback backup and non-rail scenery untouched.
for _, root in {workspace.Scenery, storage} do
	for _, model in root:GetChildren() do
		if (root == storage and model.Name == "Model") or (root == workspace.Scenery and model.Name:match("^PRR #")) then
			for _, p in model:GetDescendants() do
				if p:IsA("ParticleEmitter") and p.Parent.Name == "Whistle Emitter" then apply(p) end
			end
		end
	end
end
return {changed = changed, converted = converted, total = total}
