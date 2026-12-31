local A = game:GetService("AssetService")
assert(game.CreatorId == 445190 and game.CreatorType == Enum.CreatorType.Group)
local vs, ts = table.unpack(game.HttpService:JSONDecode(DATA))
local function number(s, i)
	return tonumber(s:sub(i, i + 3), 16)
end
local function q(i)
	return (number(vs, i) - 32768) / 3600
end
local me = A:CreateEditableMesh()
local verts, coords, uvs, normals = {}, {}, {}, {}
for i = 1, #vs, 12 do
	local p = Vector3.new(q(i), q(i + 4), q(i + 8))
	local id = (i - 1) / 12
	verts[id] = me:AddVertex(p)
	coords[id] = p
end
local function uv(i)
	local v = Vector2.new(number(ts, i), number(ts, i + 4)) / 65535
	local k = ts:sub(i, i + 7)
	if not uvs[k] then
		uvs[k] = me:AddUV(v)
	end
	return uvs[k]
end
for i = 1, #ts, 36 do
	local a, b, c = number(ts, i), number(ts, i + 4), number(ts, i + 8)
	local n = (coords[b] - coords[a]):Cross(coords[c] - coords[a])
	assert(n.Magnitude > 0.0000001)
	n = n.Unit
	local j = normals[n] or me:AddNormal(n)
	normals[n] = j
	local f = me:AddTriangle(verts[a], verts[b], verts[c])
	me:SetFaceNormals(f, { j, j, j })
	me:SetFaceUVs(f, { uv(i + 12), uv(i + 20), uv(i + 28) })
end
assert(#me:GetFaces() == 2140)
local status, id = A:CreateAssetAsync(
	me,
	Enum.AssetType.Mesh,
	{
		CreatorType = Enum.AssetCreatorType.Group,
		CreatorId = 445190,
		Name = "Strasburg Outhouse - Cedar and Iron",
		Description = "Blender cedar plank outbuilding with folded sheet roof and iron latch.",
	}
)
me:Destroy()
return tostring(status) .. "|" .. tostring(id)
