local A = game.AssetService
assert(game.CreatorId == 445190 and game.PlaceId == 5690559708)
local n = 1024
local buf = buffer.create(n * n * 4)
local pal = {
	"bfbcb0",
	"789987",
	"a6aeb1",
	"48494d",
	"242e40",
	"a4a39a",
	"893933",
	"433126",
	"20303a",
	"d4d0bf",
	"5a4331",
	"9ba19c",
	"817d74",
	"3c5228",
	"6c766e",
	"282a29",
}
local rough = { 193, 147, 139, 195, 111, 202, 180, 210, 57, 163, 212, 104, 220, 227, 166, 183 }
local metal = { 0, 65, 98, 24, 113, 0, 14, 0, 30, 0, 0, 161, 0, 0, 51, 0 }
local sin, cos, floor, clamp = math.sin, math.cos, math.floor, math.clamp
local function byte(x)
	return clamp(math.floor(x + 0.5), 0, 255)
end
for i, k in pal do
	local color = Color3.fromHex(k)
	local r, g, b = color.R * 255, color.G * 255, color.B * 255
	local roof = i == 2 or i == 3 or i == 15
	for y = 0, 255 do
		for x = 0, 255 do
			local X = x + (i - 1) % 4 * 256
			local Y = y + floor((i - 1) / 4) * 256
			local a = math.noise(X * 0.045, Y * 0.023, 0.36)
			local h = math.noise(X * 0.54, Y * 0.47, 0.45)
			local v = math.noise(X * 0.14, Y * 0.009, 0.61)
			local grain = 9 * a + 11 * h + 8 * v + 4 * sin(x * 1.8 + y * 0.017)
			local l = 0
			local dx, dy = 0, 0
			if roof or i == 1 or i == 7 or i == 8 or i == 11 then
				local w = roof and 24 or 16
				local j = (x - 8) % w
				l = j == 0 and -42 or j == 1 and 17 or j == w - 1 and -13 or (floor((x - 8) / w) % 3 - 1) * 3
				dx = j == 0 and 40 or j == 1 and -38 or 0
				if roof and y % 60 == 9 and j == 4 then
					l = -43
				end
				if i == 8 or i == 11 then
					grain = grain * 1.7
				end
			elseif i == 5 or i == 6 or i == 13 or i == 4 then
				local j = y % 16
				local x1 = (x + floor(y / 16) * 16) % 32
				l = (j == 0 or x1 == 0) and -23 or j == 1 and 7 or 0
				dy = j == 0 and 31 or j == 1 and -28 or 0
				dx = x1 == 0 and 19 or x1 == 1 and -17 or 0
			elseif i == 9 then
				grain = sin((x + y * 0.35) * 0.062) * 7 + y * 0.042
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
if not commit then
	im:Destroy()
	return name
end
local status, id = A:CreateAssetAsync(
	im,
	Enum.AssetType.Image,
	{
		CreatorType = Enum.AssetCreatorType.Group,
		CreatorId = 445190,
		Name = "Strasburg Dairy " .. name,
		Description = "Weathered metal roofs, barn siding, farmhouse trim and silo surfaces.",
	}
)
im:Destroy()
game:GetService("ChangeHistoryService"):SetWaypoint("Dairy farm material " .. name)
return tostring(status) .. "|" .. tostring(id)
