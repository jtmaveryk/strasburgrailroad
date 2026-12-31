-- One batch of disjoint 4-stud column rectangles. Changes are confined to saved solid cells.
-- Operations are scan, clear, check and restore. "scan" does not edit terrain.
assert(game.PlaceId == 5690559708 and not game.RunService:IsRunning())
local data = game.HttpService:JSONDecode([=[INPUT]=])
local op = "scan"
local terrain = workspace.Terrain
local enc = game:GetService("EncodingService")
local method = Enum.CompressionAlgorithm.Zstd
local function encode(b)
	return buffer.tostring(enc:Base64Encode(enc:CompressBuffer(b, method, 6)))
end
local function decode(s)
	return enc:DecompressBuffer(enc:Base64Decode(buffer.fromstring(s)), method)
end
local function read(t)
	local x, z, nx, nz, id, lo, hi = unpack(t)
	local reg = Region3.new(Vector3.new(x, lo, z), Vector3.new(x + nx * 4, hi, z + nz * 4))
	local q = terrain:ReadVoxelChannels(reg, 4, { "SolidMaterialIndex", "SolidOccupancy", "LiquidOccupancy" })
	return q, reg
end
local function pack(q, stats)
	local nx, ny, nz = q.Size.X, q.Size.Y, q.Size.Z
	local ch, oc, liq = q.SolidMaterialIndex, q.SolidOccupancy, q.LiquidOccupancy
	local b = buffer.create(2 * nx * ny * nz)
	local n, nc, a, c = 0, 0, ny + 1, 0
	for i = 1, nx do
		local any = table.create(nz, false)
		for j = 1, ny do
			local s, o, l = ch[i][j], oc[i][j], liq[i][j]
			local off = ((i - 1) * ny + j - 1) * nz
			for k = 1, nz do
				local m = s[k]
				local u = math.round(o[k] * 255)
				if l[k] ~= 0 then
					error("Liquid found. Stop and inspect.")
				end
				if m ~= 0 or u > 0 then
					assert(m > 1 and u > 0 and math.abs(o[k] - u / 255) < 0.00001)
					buffer.writeu16(b, 2 * (off + k - 1), m * 256 + u)
					n += 1
					if not any[k] then
						nc += 1
						any[k] = true
					end
					if stats then
						stats[m] = (stats[m] or 0) + 1
					end
					a = math.min(a, j)
					c = math.max(c, j)
				end
			end
		end
	end
	return b, n, nc, a, c
end
local function change(q, reg, source)
	local nx, ny, nz = q.Size.X, q.Size.Y, q.Size.Z
	local ch, oc = q.SolidMaterialIndex, q.SolidOccupancy
	for i = 1, nx do
		for j = 1, ny do
			local s, o = ch[i][j], oc[i][j]
			local off = ((i - 1) * ny + j - 1) * nz
			for k = 1, nz do
				local v = source and buffer.readu16(source, 2 * (off + k - 1)) or 0
				s[k] = math.floor(v / 256)
				o[k] = (v % 256) / 255
			end
		end
	end
	terrain:WriteVoxelChannels(reg, 4, { SolidMaterialIndex = ch, SolidOccupancy = oc })
end
local result, stats, changed, columns, done, cells = {}, {}, 0, 0, 0, 0
local isEdit = op == "clear" or op == "restore"
if isEdit then
	game.ChangeHistoryService:SetWaypoint("Before meadow perimeter " .. op)
end
for _, t in data do
	local nx, nz, lo, hi = t[3], t[4], t[6], t[7]
	local q, reg = read(t)
	local b, n, nc, first, last = pack(q, stats)
	if op == "scan" then
		if n > 0 then
			t[8] = encode(b)
			t[9] = n
			t[10] = nc
			t[11] = lo + 4 * (first - 1)
			t[12] = lo + 4 * last
			assert(buffer.tostring(decode(t[8])) == buffer.tostring(b))
			table.insert(result, t)
		end
	elseif op == "check" then
		if n > 0 then
			table.insert(result, { t[1], t[2], n })
		end
	elseif isEdit then
		local before = decode(t[8])
		assert(buffer.len(before) == buffer.len(b))
		if op == "clear" then
			if n ~= 0 then
				assert(
					n == t[9] and buffer.tostring(b) == buffer.tostring(before),
					"Terrain changed after scan at " .. t[1] .. "/" .. t[2]
				)
				change(q, reg, nil)
				changed += n
				done += 1
			end
		elseif n == 0 then
			change(q, reg, before)
			changed += t[9]
			done += 1
		else
			assert(buffer.tostring(b) == buffer.tostring(before), "Occupied area would be overwritten")
		end
	else
		error("unsupported mode")
	end
	cells += nx * nz * (hi - lo) / 4
	if cells > 480000 then
		task.wait()
		cells = 0
	end
	columns += nc
end
if isEdit then
	game.ChangeHistoryService:SetWaypoint("Meadow perimeter " .. op)
end
local hist = {}
for k, n in stats do
	hist[tostring(k)] = n
end
return game.HttpService:JSONEncode({ records = result, materials = hist, columns = columns, changed = changed, count = done })
