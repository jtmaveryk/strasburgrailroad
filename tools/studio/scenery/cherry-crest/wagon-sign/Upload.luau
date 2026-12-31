local A = game:GetService("AssetService")
assert(game.CreatorType == Enum.CreatorType.Group and game.CreatorId == 445190)
assert(game.PlaceId == 5690559708 and not game:GetService("RunService"):IsRunning())
local colors, vs, ts, sc = table.unpack(game.HttpService:JSONDecode(DATA))
local m = A:CreateEditableMesh()
local palette, verts, coords, uvs, normals = {}, {}, {}, {}, {}
for i, v in colors do
	palette[i - 1] = m:AddColor(Color3.fromHex(v), 1)
end
local function number(s, i)
	return tonumber(s:sub(i, i + 3), 16)
end
local function q(i)
	return (number(vs, i) - 32768) / sc
end
for i = 1, #vs, 12 do
	local p = Vector3.new(q(i), q(i + 4), q(i + 8))
	local j = (i - 1) / 12
	verts[j] = m:AddVertex(p)
	coords[j] = p
	uvs[j] = {}
end
local function uv(j, axis)
	local t = uvs[j]
	if not t[axis] then
		local p = coords[j]
		t[axis] = m:AddUV(Vector2.new(if axis == 1 then p.Z else p.X, if axis == 2 then p.Z else p.Y) / 7.5)
	end
	return t[axis]
end
for i = 1, #ts, 14 do
	if i % 14000 == 1 then
		task.wait()
	end
	local a, b, c = number(ts, i), number(ts, i + 4), number(ts, i + 8)
	local n = (coords[b] - coords[a]):Cross(coords[c] - coords[a])
	assert(n.Magnitude > 0, "degenerate face")
	n = n.Unit
	local j = normals[n] or m:AddNormal(n)
	normals[n] = j
	local t = n:Abs()
	local axis = if t.X > t.Y and t.X > t.Z then 1 elseif t.Y > t.Z then 2 else 3
	local face = m:AddTriangle(verts[a], verts[b], verts[c])
	local color = palette[tonumber(ts:sub(i + 12, i + 13), 16)]
	m:SetFaceColors(face, { color, color, color })
	m:SetFaceNormals(face, { j, j, j })
	m:SetFaceUVs(face, { uv(a, axis), uv(b, axis), uv(c, axis) })
end
local nf = #m:GetFaces()
assert(nf < 20000 and nf > 0)
assert(nf == expected and #m:GetVertices() == points)
local status, asset = A:CreateAssetAsync(
	m,
	Enum.AssetType.Mesh,
	{
		CreatorId = game.CreatorId,
		CreatorType = Enum.AssetCreatorType.Group,
		Name = "Cherry Crest Farm Tour - " .. label,
		Description = "Original Blender geometry for the wagon ride gateway.",
	}
)
m:Destroy()
return tostring(status) .. "|" .. tostring(asset) .. "|" .. nf
