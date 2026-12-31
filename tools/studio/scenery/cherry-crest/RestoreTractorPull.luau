local m = workspace.Scenery["Cherry Crest | Tractor Pull"]
local id = "rbxassetid://135864937514215"

local plan = {
	["Big tractor"] = Color3.fromRGB(96, 96, 95),
	["Little tractor"] = Color3.fromRGB(96, 96, 95),
	["Little tractor wheels"] = Color3.fromRGB(90, 90, 90),
	["Big tractor wheels"] = Color3.fromRGB(90, 90, 90),
	["Timber frame and fence"] = Color3.fromRGB(77, 79, 78),
	["Benches and pull ropes"] = Color3.fromRGB(70, 71, 71),
}
local count = 0
for name, c in plan do
	local p = m[name]
	local a = p:FindFirstChildWhichIsA("SurfaceAppearance", true)
	assert(a and a.ColorMap == id)
	local old = p:FindFirstChild("Original finish") or Instance.new("Folder")
	old.Name = "Original finish"
	old.Parent = p
	old:SetAttribute("OriginalColor", Color3.fromRGB(163, 162, 165))
	a.Parent = old
	p.TextureID = id
	p.Color = c
	count += 1
end
game.ChangeHistoryService:SetWaypoint("Tractor Pull | Restore painted timber, benches and both tractors")
return count
