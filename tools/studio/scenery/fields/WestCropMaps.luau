assert(game.CreatorId == 445190 and game.CreatorType == Enum.CreatorType.Group and game.PlaceId == 5690559708)
local A = game:GetService("AssetService")
local corn = key:find("Corn") ~= nil
local edge = key:find("Edge") ~= nil
local W, H = 1024, if edge then 512 else 1024
local col, nor, rough = buffer.create(W * H * 4), buffer.create(W * H * 4), buffer.create(W * H * 4)
local R = Random.new(if corn then 195 else 175)
local sin, cos, abs, min, max, sqrt, floor, exp =
	math.sin, math.cos, math.abs, math.min, math.max, math.sqrt, math.floor, math.exp
local function U(x, y)
	return R:NextNumber(x, y)
end
local function byte(x)
	return math.clamp(floor(x + 0.5), 0, 255)
end
local function rgb(r, g, b)
	return byte(r) + 256 * byte(g) + 65536 * byte(b) + 4278190080
end
local function norm(a, b)
	return rgb(127.5 + 127.5 * a, 127.5 + 127.5 * b, 127.5 + 127.5 * sqrt(max(0.01, 1 - a * a - b * b)))
end
local function put(i, r, g, b, a, c, v)
	buffer.writeu32(col, i, rgb(r, g, b))
	buffer.writeu32(nor, i, norm(a, c))
	buffer.writeu32(rough, i, 4278190080 + 65793 * byte(v))
end
-- Tapered quadratic blades, with a raised midrib in the tangent normal.
local bandStart = 0
local function blade(x, y, qx, qy, ex, ey, width, r, g, b, shape, n)
	local dx = 2 * (qx - x)
	local dy = 2 * (qy - y)
	local ax = ex - x - dx
	local ay = ey - y - dy
	for j = 0, n - 1 do
		local t = (j + 0.5) / n
		local vx, vy = dx + 2 * ax * t, dy + 2 * ay * t
		local l = sqrt(vx * vx + vy * vy) + 0.0001
		local u, v = vx / l, vy / l
		local cx, cy = x + dx * t + ax * t * t, y + dy * t + ay * t * t
		local w = max(
			0.51,
			width
				* (
					if shape == 0
						then (0.4 + 0.95 * sin(math.pi * t) ^ 0.68) * (1 - t) ^ 0.72 * (0.77 + 0.23 * cos(t * 9 + dx))
						elseif shape == 1 then 1 - 0.40 * t
						elseif shape == 2 then sin(math.pi * t) ^ 0.55
						else 1 - 0.84 * t
				)
		)
		local len = l / n * 0.55 + 0.51
		local rx, ry = abs(v) * w + abs(u) * len, abs(u) * w + abs(v) * len
		local y0, y1 = floor(cy - ry), floor(cy + ry)
		if edge then
			y0 = max(0, y0)
			y1 = min(255, y1)
		end
		local f0 = if shape == 0 then 0.76 + 0.34 * sin(math.pi * t * 0.83) else 0.89 + 0.16 * t
		for yy = y0, y1 do
			local Y = yy - cy
			local k = (H - 1 - bandStart - yy % H) * W
			for xx = floor(cx - rx), floor(cx + rx) do
				local X = xx - cx
				local s = (Y * u - X * v) / w
				if abs(s) > 1 or abs(X * u + Y * v) > len then
					continue
				end
				local f, h
				if shape == 0 then
					f = f0 * (
							1
							+ 0.075 * s
							+ 0.03 * sin(s * 31)
							+ (if abs(s) < 0.1 then 0.17 elseif abs(s) > 0.86 then -0.10 else 0)
						)
					h = 0.43 * math.tanh(s * 10) + 0.17 * s + 0.12 * cos(31 * s)
				else
					f = f0 * (1 - 0.21 * s * s)
					h = 0.65 * s
				end
				put(
					4 * (k + xx % W),
					f * r,
					f * g,
					f * b,
					-v * h,
					u * h,
					if shape == 0 then 167 + 22 * abs(s) else 196 + 17 * abs(s)
				)
			end
		end
	end
end
local function line(x, y, dx, dy, w, r, g, b, s)
	blade(x, y, x + dx * 0.5, y + dy * 0.5, x + dx, y + dy, w, r, g, b, s or 1, 4)
end
local function straw(x, tx, h, f, sg, cl, grain)
	local drift = tx - x
	local a = drift / h + U(-0.1, 0.19) + sg
	local k = x + 0.4 * drift - U(8, 23) * a
	local c = U(0.91, 1.08) * f
	blade(x, -1, k, h * 0.73, tx, h, U(0.72, 1.22), 193 * c, 151 * c, 79 * c, 1, 10)
	for _, t in { U(0.16, 0.36), U(0.45, 0.65) } do
		local X = x * (1 - t) ^ 2 + 2 * k * (1 - t) * t + tx * t * t
		local Y = h * (1.46 * t * (1 - t) + t * t)
		local d = if cl then U(-21, 21) else U(-47, 47)
		blade(X, Y, X + d * 0.61, Y + U(30, 47), X + d, Y + U(-2, 39), U(1.3, 2.75), 185 * c, 146 * c, 74 * c, 0, 8)
	end
	if not grain then
		return
	end
	local side = if a > 0 then 1 else -1
	local scale = U(0.43, 0.58)
	for l = 0, 12 do
		local s = (-1) ^ l
		local t = l / 13
		local u, v = sin(a + t * 0.29 * side), cos(a + t * 0.29 * side)
		local w = (1 - 0.42 * t ^ 2) * scale
		local dx, dy = u * 10 * w + v * 4 * s * w, v * 10 * w - u * 4 * s * w
		if l % 2 == 0 or l > 7 then
			local length = U(14, 28) * w
			line(
				tx + dx * 0.73,
				h + dy * 0.73,
				length * u + v * 2.5 * s,
				length * v - u * 2.5 * s,
				0.52,
				243 * f,
				204 * f,
				128 * f,
				3
			)
		end
		local p = U(0.83, 1.12) * f
		blade(
			tx - v * s * w,
			h + u * s * w,
			tx + dx * 0.57 + v * s * w,
			h + dy * 0.57 - u * s * w,
			tx + dx,
			h + dy,
			2.92 * w,
			237 * p,
			192 * p,
			102 * p,
			2,
			4
		)
		tx += u * 3.62 * scale
		h += v * 3.62 * scale
	end
end
if edge and not corn then
	for j = 1, 860 do
		local x = U(0, 1024)
		local h = U(91, 171)
		local c = U(0.66, 1.19)
		blade(x, -1, x + U(-14, 14), h * 0.6, x + U(-40, 40), h, U(0.8, 1.55), 175 * c, 133 * c, 65 * c, 1, 7)
	end
	for j = 1, 272 do
		local x = U(0, 1024)
		straw(
			x,
			x + U(-38, 40),
			U(159, 200) + 7 * sin(x * 0.04),
			U(0.78, 1.05),
			U(-0.33, 0.26) + 0.19 * cos(x * 0.02),
			false,
			true
		)
	end
	bandStart = 256
	for i = 0, 7 do
		local x = i * 128 + 64
		for j = 1, 8 do
			straw(x + U(-19, 19), x + U(-36, 36), U(99, 162), U(0.78, 1.03), 0.25, true, false)
		end
		local n = ({ 8, 11, 7, 12, 8, 9, 10, 7 })[i + 1]
		for j = 0, n - 1 do
			local u = (j + U(0.24, 0.76)) / n - 0.5
			straw(
				x + u * 45 + U(-11, 11),
				x + u * 87,
				U(181, 211) - 12 * abs(u),
				U(0.89, 1.10),
				u * 0.55 + 0.32 * cos(i * 7) + U(-0.15, 0.17),
				true,
				true
			)
		end
	end
elseif edge then
	for j = 1, 78 do
		local x = U(0, 1024)
		line(x, 0, U(-21, 21), U(65, 132), U(1.5, 3), 78, 99, 33)
		for k = 1, 3 do
			local v = U(12, 59)
			local d = U(-56, 61)
			local c = U(0.59, 1.16)
			blade(x, v, x + d * 0.55, v + U(26, 55), x + d, v + U(-23, 29), U(4, 7), 80 * c, 110 * c, 38 * c, 0, 16)
		end
	end
	for band = 0, 1 do
		bandStart = band * 256
		for j = 0, (if band == 1 then 5 else 15) do
			local x = if band == 1 then j * 144 + 72 else j * 64 + U(-18, 18)
			local h = if band == 1 then U(196, 215) else U(186, 222)
			local lean = if band == 1 then 0 else U(-22, 21)
			local f = U(0.87, 1.12)
			line(x, -1, lean, h + 1, 2.6, 121, 139, 56)
			for k = 0, 10 do
				local t = 0.178 + 0.064 * k
				local u, v = x + t * lean, h * t
				local sg = (-1) ^ (k + j)
				local reach = (if band == 1 then U(38, 62) else U(34, 89)) * (1 - 0.35 * (k / 10) ^ 3)
				local c = f * (0.81 + t * 0.3) * U(0.84, 1.10)
				local gold = k < 2 and U(0, 1) < 0.32
				local slope = if k < 2 then U(-23, 10) else U(-40, 16) + 70 * t ^ 5
				blade(
					u,
					v,
					u + sg * reach * U(0.1, 0.96),
					v + U(19, 57),
					u + sg * reach,
					v + slope,
					U(3.75, 7.25),
					if gold then 138 else 89 * c,
					121 * c,
					44 * c,
					0,
					22
				)
				if k == 5 and j % 3 ~= 2 then
					line(u, v, sg * 10, 29, 5.5, 114, 136, 41, 2)
					line(u + sg * 10, v + 26, sg * 3, 8, 2, 157, 91, 42, 3)
				end
			end
			if band == 0 or j ~= 5 then
				for k = -4, 4 do
					line(
						x + lean,
						h - 9,
						U(1.5, 4.5) * k,
						(1 - abs(k) * 0.137) * U(23, 38),
						U(0.69, 1.23),
						195,
						164,
						84,
						3
					)
				end
			end
		end
	end
elseif corn then
	for layer = 0, 2 do
		for x = 0, 1023, 128 do
			for y = 0, 1023, 54 do
				local u, v = x + U(-26, 26), y + U(-21, 21)
				for j = 1, 6 do
					local a = U(0, 6.28318)
					local r = U(57, 122) * (1 - 0.14 * layer)
					local c = U(0.63, 1.29) * (0.68 + layer * 0.20)
					blade(
						u,
						v,
						u + r * 0.65 * cos(a + 0.37),
						v + r * 0.65 * sin(a + 0.37),
						u + r * cos(a),
						v + r * sin(a),
						U(6, 13),
						91 * c,
						125 * c,
						43 * c,
						0,
						8
					)
				end
			end
			task.wait()
		end
	end
else
	for i = 1, 21900 do
		local x, y = U(0, 1024), U(0, 1024)
		local gust = sin(x * 0.019 + y * 0.012 + 0.52 * cos(y * 0.022)) + 0.53 * cos(y * 0.033 - x * 0.015)
		local a = 0.58 + 0.47 * gust + U(-0.69, 0.69)
		local r = U(5, 23)
		local dx, dy = r * sin(a), r * cos(a)
		local c = U(0.68, 1.21)
		blade(x, y, x + dx * 0.4, y + dy * 0.61, x + dx, y + dy, U(0.9, 2.8), 199 * c, 163 * c, 94 * c, 2, 3)
		if i % 2000 == 0 then
			task.wait()
		end
	end
end
local freq = math.pi * 2 / 1024
local count = 0
local read = buffer.readu8
for y = 0, H - 1 do
	local t = (y % 256) / 256
	local drift = 1.6 * sin(y * freq) + 1.15 * sin(y * 3 * freq)
	for x = 0, W - 1 do
		local i = 4 * ((H - 1 - y) * W + x)
		local r, g, b = read(col, i), read(col, i + 1), read(col, i + 2)
		local nx, ny = read(nor, i) / 127.5 - 1, read(nor, i + 1) / 127.5 - 1
		local v = read(rough, i)
		local empty = read(col, i + 3) == 0
		if empty then
			nx = 0
			ny = 0
			v = 217
		end
		if edge and corn and x >= 864 and y >= 256 then
			local s = (x - 944) / 74.5
			local f = (0.75 + 0.30 * sin(2.8 * t)) * (
					1
					+ 0.07 * s
					+ 0.04 * cos(s * 59)
					+ 0.038 * sin(s * 12 + t * 5)
					+ 0.39 * exp(-abs(s) * 25)
				)
			r, g, b = 93 * f, 126 * f, 44 * f
			nx = 0.35 * math.tanh(12 * s) + 0.085 * sin(s * 55)
			v = 166
			empty = false
		end
		if edge and empty then
			local p = if corn then rgb(69, 94, 36) else rgb(182, 144, 76)
			buffer.writeu32(col, i, p - 4278190080)
			buffer.writeu32(nor, i, norm(0, 0))
			buffer.writeu32(rough, i, rgb(217, 217, 217))
			continue
		end
		count += 1
		if empty then
			if corn then
				r, g, b = 40, 58, 20
			else
				r, g, b = 125, 95, 50
			end
		end
		local shade = 1
		if edge then
			shade = (if corn then 0.56 + 0.49 * min(1, t * 1.29) else 0.59 + 0.52 * min(1, t * 1.28))
				* (1 + 0.05 * cos(x * 0.04 + y * 0.02) + 0.035 * cos(x * 0.012))
			if corn then
				r *= 0.93
				g *= 0.94
				b *= 0.97
			end
		elseif corn then
			shade = (0.92 + 0.11 * cos(x * freq * 8))
				* (
					1
					+ 0.036 * cos(freq * (3 * x + 2 * y))
					+ 0.053 * sin(freq * (5 * x - 3 * y))
					+ 0.067 * sin(freq * (x - y))
				)
			r *= 0.91
			g *= 0.89
			b *= 0.94
		else
			local d = abs(x - 512 - drift) - 40
			local line = exp(-(d / 6.5) ^ 2)
			shade = (1 - 0.24 * line - 0.055 * exp(-(d / 16) ^ 2) + 0.052 * exp(-((abs(d) - 12) / 3.8) ^ 2))
				* (
					1
					+ 0.041 * sin((2 * x + y) * freq)
					+ 0.036 * sin((x - 3 * y) * freq)
					+ 0.044 * cos((3 * x - 2 * y) * freq + 0.67 * sin(y * 4 * freq))
				)
			nx = 0.79 * nx - 0.077 * d * line * math.sign(x - 512 - drift)
			ny *= 0.79
		end
		local noise = U(-5, 5)
		put(
			i,
			r * shade + noise,
			g * shade + noise,
			b * shade + noise,
			nx + U(-0.035, 0.035),
			ny + U(-0.035, 0.035),
			v + U(-5, 5)
		)
	end
	if y % 96 == 0 then
		task.wait()
	end
end
if edge and corn then
	for y = 0, H - 1 do
		for x = 0, W - 1 do
			local sy = y % 256
			local ribbon = y >= 256 and x >= 872 and x < 1016
			if
				sy < 9
				or sy >= (if ribbon then 255 else 246)
				or (y >= 256 and ((x >= 860 and x < 872) or x < 6 or x >= 1016))
			then
				buffer.writeu8(col, 4 * ((H - 1 - y) * W + x) + 3, 0)
			end
		end
	end
end
local fraction = count / (W * H)
assert(fraction > 0.09 and (not edge or fraction < 0.95))
if not commit then
	return tostring(fraction)
end
local results = {}
for _, item in { { "Color", col }, { "Normal", nor }, { "Roughness", rough } } do
	if only and item[1] ~= only then
		continue
	end
	local im = A:CreateEditableImage({ Size = Vector2.new(W, H) })
	im:WritePixelsBuffer(Vector2.zero, im.Size, item[2])
	local ok, status, id = pcall(function()
		return A:CreateAssetAsync(
			im,
			Enum.AssetType.Image,
			{
				CreatorType = Enum.AssetCreatorType.Group,
				CreatorId = 445190,
				Name = "West Crossing D " .. key .. " " .. item[1],
				Description = "South fields - dimensional crop surface.",
			}
		)
	end)
	im:Destroy()
	table.insert(results, { item[1], tostring(status), tostring(id) })
	if not ok or not tostring(status):find("Success") then
		break
	end
	task.wait(0.6)
end
return game.HttpService:JSONEncode(results)
