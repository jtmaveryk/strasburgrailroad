local A = game.AssetService
assert(game.CreatorId == 445190 and game.PlaceId == 5690559708)
local n = 1024
local buf = buffer.create(n * n * 4)
local pal = string.split(
	"b7aa8e b7a88e 503932 392d2b a78869 cfcabc 19242b 2c3030 48453e 735949 624533 979797 256887 34452b 813d38 212325",
	" "
)
local rough = { 180, 183, 220, 214, 211, 158, 55, 125, 192, 171, 208, 129, 72, 232, 180, 152 }
local metal = { 0, 0, 0, 0, 0, 2, 29, 63, 0, 0, 0, 150, 18, 0, 0, 30 }
local sin, cos, floor, clamp = math.sin, math.cos, math.floor, math.clamp
local function byte(x)
	return clamp(math.floor(x + 0.5), 0, 255)
end
local function seed(x, y)
	local z = sin(x * 53.53 + y * 15.71) * 17152.31
	return z - floor(z)
end
local function stone(x, y)
	local u, v = x / 28, y / 19
	local m, s, id = 100, 100, 0
	for j = floor(v) - 1, floor(v) + 1 do
		for i = floor(u) - 1, floor(u) + 1 do
			local x1 = u - i - 0.14 - 0.72 * seed(i, j)
			local y1 = v - j - 0.13 - 0.74 * seed(j, i + 7)
			local d = x1 * x1 + y1 * y1
			if d < m then
				s = m
				m = d
				id = seed(i + 24, j)
			elseif d < s then
				s = d
			end
		end
	end
	return s - m, id
end
for i, k in pal do
	local color = Color3.fromHex(k)
	local r, g, b = color.R * 255, color.G * 255, color.B * 255
	for y = 0, 255 do
		for x = 0, 255 do
			local X = x + (i - 1) % 4 * 256
			local Y = y + floor((i - 1) / 4) * 256
			local a = math.noise(X * 0.045, Y * 0.023, 0.36)
			local h = math.noise(X * 0.54, Y * 0.47, 0.45)
			local v = math.noise(X * 0.14, Y * 0.009, 0.61)
			local grain = 8 * a + 11 * h + 6 * v
			local l, dx, dy = 0, 0, 0
			if i == 1 or i == 2 or i == 11 then
				local j = (i == 2 and y or x) % 12
				l = j == 0 and -39 or j == 1 and 13 or j == 11 and -8 or 0
				local d = j == 0 and 48 or j == 1 and -34 or 0
				if i == 2 then
					dy = d
				else
					dx = d
				end
			elseif i == 3 or i == 4 then
				local j = y % 7
				local c = floor(y / 7)
				local d = (x + floor(seed(c, 4) * 16)) % 16
				grain = h * 29 + a * 13 + 16 * (seed(floor((x + floor(seed(c, 4) * 16)) / 16), c) - 0.5)
				l = j == 0 and -16 or d == 0 and -8 or j == 1 and 7 or 0
				dy = j == 0 and 28 or j == 1 and -18 or 0
			elseif i == 5 then
				local d, id = stone(x + h * 1.15, y + a * 1.35)
				grain = 16 * a + 32 * h + 11 * v
				if d < 0.079 then
					l = -36
				else
					l = 54 * (id - 0.48) + (d < 0.17 and 15 or 0)
				end
				dx = clamp((math.min(0.26, (stone(x + 1, y))) - math.min(0.26, (stone(x - 1, y)))) * 240, -43, 43)
				dy = clamp((math.min(0.26, (stone(x, y + 1))) - math.min(0.26, (stone(x, y - 1)))) * 240, -43, 43)
			elseif i == 7 then
				grain = sin((x + y * 0.35) * 0.062) * 5 + y * 0.057
			end
			local tone = grain + l
			local u, w, z
			if mode == 1 then
				u, w, z = r + tone, g + tone, b + tone * 0.94
			elseif mode == 2 then
				u, w, z = 128 + dx + h * 9, 128 + dy + a * 6, 252
			else
				u = (mode == 3 and rough[i] - tone * 0.54 or metal[i] + (metal[i] > 0 and grain * 0.37 or 0))
				w, z = u, u
			end
			buffer.writeu32(buf, (Y * n + X) * 4, byte(u) + byte(w) * 256 + byte(z) * 65536 + 4278190080)
		end
	end
	task.wait()
end
local im = A:CreateEditableImage({ Size = Vector2.one * n })
im:WritePixelsBuffer(Vector2.zero, im.Size, buf)
local name = ({ "Paint", "Normal", "Roughness", "Metalness" })[mode]
local status, id = A:CreateAssetAsync(
	im,
	Enum.AssetType.Image,
	{
		CreatorType = Enum.AssetCreatorType.Group,
		CreatorId = 445190,
		Name = "Leacock Exterior " .. name,
		Description = "Clapboard, fieldstone, shingles and trim for the Strasburg scenery.",
	}
)
im:Destroy()
game:GetService("ChangeHistoryService"):SetWaypoint("Leacock material " .. name)
return tostring(status) .. "|" .. tostring(id)
