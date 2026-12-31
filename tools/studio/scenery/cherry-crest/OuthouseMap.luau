local A = game:GetService("AssetService")
assert(game.CreatorId == 445190 and game.CreatorType == Enum.CreatorType.Group)
local resolution = ({ 1024, 512, 512, 128 })[mode]
local px = buffer.create(resolution ^ 2 * 4)
local step = 1024 / resolution
local pal = {
	{ 101, 59, 35 },
	{ 103, 55, 29 },
	{ 91, 49, 27 },
	{ 111, 63, 35 },
	{ 105, 57, 30 },
	{ 99, 56, 32 },
	{ 93, 52, 29 },
	{ 105, 61, 36 },
	{ 94, 51, 26 },
	{ 108, 61, 34 },
	{ 72, 36, 22 },
	{ 88, 46, 25 },
	{ 79, 74, 70 },
	{ 79, 74, 70 },
	{ 40, 35, 32 },
	{ 105, 94, 80 },
}
local sin, cos, exp, sqrt, floor, max = math.sin, math.cos, math.exp, math.sqrt, math.floor, math.max
local function grain(xx, y, slot)
	local noise = (sin(floor(xx) * 12.9898 + floor(y) * 78.233) * 43758.5453) % 1 - 0.5
	if slot >= 12 then
		return noise * 13 + sin(xx * 0.16 + y * 0.023) * 1.6
	end
	local x = xx - slot * 64
	local knot = 240 + ((slot * 273) % 570)
	local r = sqrt((x - (21 + slot * 19 % 26)) ^ 2 + ((y - knot) * 0.327) ^ 2)
	local wave = x
		+ 1.42 * sin(y * 0.013 + slot)
		+ 0.89 * sin(y * 0.024 + x * 0.145)
		+ 0.33 * sin(y * 0.043)
		+ exp(-r * 0.097) * 7 * sin(r * 0.29)
	return 4 * sin(wave * 0.59)
		+ 3 * sin(wave * 1.32)
		+ 5 * sin(wave * 0.22)
		+ sin(wave * 0.148 + y * 0.003) * 4
		- 16 * max(cos(wave * 1.85), 0) ^ 8
		+ noise * 14
		- 38 * exp(-r * 0.2)
		- 20 * max((y - 875) / 150, 0)
end
local function byte(v)
	return math.clamp(math.round(v), 0, 255)
end
for j = 0, resolution - 1 do
	local y = (j + 0.5) * step
	for i = 0, resolution - 1 do
		local x = (i + 0.5) * step
		local slot = floor(x / 64)
		if slot == 13 then
			slot = 12
		end
		local a, b, c
		if mode == 1 then
			local v = grain(x, y, slot)
			local p = pal[slot + 1]
			a = p[1] + v
			b = p[2] + v * 0.85
			c = p[3] + v * 0.64
		elseif mode == 2 then
			a = 128 - (grain(x + 1, y, slot) - grain(x - 1, y, slot)) * 0.81
			b = 128 + (grain(x, y + 1, slot) - grain(x, y - 1, slot)) * 0.345
			c = 254
		elseif mode == 3 then
			a = (slot == 12 and 147 or slot > 12 and 114 or 203) - grain(x, y, slot) * 0.8
			b = a
			c = a
		else
			a = slot == 12 and 142 or slot > 12 and 180 or 0
			b = a
			c = a
		end
		buffer.writeu32(px, 4 * (j * resolution + i), byte(a) + 256 * byte(b) + 65536 * byte(c) + 4278190080)
	end
	if j % 128 == 127 then
		task.wait()
	end
end
local im = A:CreateEditableImage({ Size = Vector2.one * resolution })
im:WritePixelsBuffer(Vector2.zero, im.Size, px)
local name = ({ "Cedar and Tin", "Grain Normal", "Roughness", "Metalness" })[mode]
local status, id = A:CreateAssetAsync(
	im,
	Enum.AssetType.Image,
	{
		CreatorType = Enum.AssetCreatorType.Group,
		CreatorId = 445190,
		Name = "Strasburg Outhouse " .. name,
		Description = "Cedar plank, standing seam and strap iron material for the Outhouse model.",
	}
)
im:Destroy()
return tostring(status) .. "|" .. tostring(id)
