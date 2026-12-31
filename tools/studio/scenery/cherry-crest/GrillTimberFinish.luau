local A = game:GetService("AssetService")
local b = workspace.Scenery["Cherry Crest | The Barn and Grill"]
local p = b:FindFirstChild("GrillOakNorth", true):FindFirstChildOfClass("SurfaceAppearance")
local im = A:CreateEditableImageAsync(p.ColorMapContent)
local pixel = im:ReadPixelsBuffer(Vector2.zero, im.Size)
local url = "rbxassetid://101592382477389"
local checked = A:CreateEditableImageAsync(Content.fromUri(url))
assert(checked and checked.Size == im.Size)
local dst = checked:ReadPixelsBuffer(Vector2.zero, im.Size)
local mismatches = 0
for y = 0, 1023, 4 do
	for x = 0, 1023, 4 do
		local i = 4 * (x + 1024 * y)
		for j = 0, 2 do
			local orig = buffer.readu8(pixel, i + j)
			local expected = if y >= 512 and y < 640 and x < 384 then math.round(orig * (0.74 + 0.01 * j)) else orig
			if math.abs(buffer.readu8(dst, i + j) - expected) > 1 then
				mismatches += 1
			end
		end
	end
end
im:Destroy()
checked:Destroy()
assert(mismatches == 0, "Texture mismatch " .. mismatches)
local targets = {
	"GrillOakNorth",
	"GrillOakSouth",
	"GrillMarquee",
	"GrillHayloftWest",
	"GrillHayloftEast",
	"GrillFrontMetal",
	"GrillRearMetal",
	"GrillRidge",
	"GrillCounter",
	"GrillService",
}
local edits = {}
for _, n in targets do
	local ap = b:FindFirstChild(n, true):FindFirstChildOfClass("SurfaceAppearance")
	assert(ap.ColorMap == "rbxassetid://119469592658244", n)
	table.insert(edits, ap)
end
local history = game:GetService("ChangeHistoryService")
history:SetWaypoint("Before oak texture revision")
for _, ap in edits do
	ap:SetAttribute("BeforeStainedOak", ap.ColorMap)
	ap.ColorMap = url
	if ap:GetAttribute("OriginalTimberTint") then
		ap.Color = ap:GetAttribute("OriginalTimberTint")
	end
end
history:SetWaypoint("Cherry Crest | Barn and Grill stained oak")
return #edits
