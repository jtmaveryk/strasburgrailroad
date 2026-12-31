local A = game:GetService("AssetService")
assert(game.CreatorId == 445190 and game.CreatorType == Enum.CreatorType.Group and game.PlaceId == 5690559708)
assert(
	not game.RunService:IsRunning()
		and workspace["West Crossing Fields"]:FindFirstChild("Leacock Corner")
		and not workspace["West Crossing Fields"]:FindFirstChild("Rail Yard Fields")
)
local b = game:GetService("EncodingService"):Base64Decode(buffer.fromstring(DATA))
assert(buffer.len(b) == nv * 12 + nt * 30)
local m = A:CreateEditableMesh()
local vs, ps, uvs, ns = {}, {}, {}, {}
local function f(i)
	return buffer.readf32(b, i)
end
for j = 0, nv - 1 do
	local p = Vector3.new(f(j * 12), f(j * 12 + 4), f(j * 12 + 8))
	ps[j] = p
	vs[j] = m:AddVertex(p)
	if j % 2000 == 1999 then
		task.wait()
	end
end
local function uv(i)
	local q = buffer.readstring(b, i + 2, 8)
	if not uvs[q] then
		uvs[q] = m:AddUV(Vector2.new(f(i + 2), f(i + 6)))
	end
	return uvs[q]
end
local normals = {}
if canopy then
	for i = nv * 12, buffer.len(b) - 30, 30 do
		local a, c, d = buffer.readu16(b, i), buffer.readu16(b, i + 10), buffer.readu16(b, i + 20)
		local n = (ps[c] - ps[a]):Cross(ps[d] - ps[a])
		if n.Unit.Y > 0.028 then
			for _, j in { a, c, d } do
				normals[j] = (normals[j] or Vector3.zero) + n
			end
		end
	end
	for j, v in normals do
		normals[j] = m:AddNormal(v.Unit)
	end
end
for i = nv * 12, buffer.len(b) - 30, 30 do
	local a, c, d = buffer.readu16(b, i), buffer.readu16(b, i + 10), buffer.readu16(b, i + 20)
	local n = (ps[c] - ps[a]):Cross(ps[d] - ps[a])
	assert(n.Magnitude > 0.00000001)
	n = n.Unit
	local face = m:AddTriangle(vs[a], vs[c], vs[d])
	if canopy and n.Y > 0.028 then
		m:SetFaceNormals(face, { normals[a], normals[c], normals[d] })
	else
		local j = ns[n] or m:AddNormal(n)
		ns[n] = j
		m:SetFaceNormals(face, { j, j, j })
	end
	if (i - nv * 12) % 45000 == 44970 then
		task.wait()
	end
	m:SetFaceUVs(face, { uv(i), uv(i + 10), uv(i + 20) })
end
assert(#m:GetFaces() == nt and nt < 20000)
local size = m:GetSize()
assert((size - expected).Magnitude < 0.01)
if not commit then
	m:Destroy()
	return tostring(size)
end
local status, id = A:CreateAssetAsync(
	m,
	Enum.AssetType.Mesh,
	{
		CreatorId = 445190,
		CreatorType = Enum.AssetCreatorType.Group,
		Name = "Rail Yard Fields D " .. key,
		Description = "Style D crop mesh for the fields adjoining the rail yard.",
	}
)
m:Destroy()
game:GetService("ChangeHistoryService"):SetWaypoint("Rail Yard Fields | asset " .. key)
return tostring(status) .. "|" .. tostring(id) .. "|" .. nt
