-- Studio Edit, read only. Evaluate once, before any conversion.
-- local roots, metadata, scrapAxles = (function() <paste this file here> end)()
-- roots[i] is the single root for metadata[i]. Never flatten all roots blindly.
-- "display" means anchored, not inert. Preserve joints, interaction, signs and rig parts.
-- "meshed", "original", "functional", "buried" and "stored" require separate handling.
-- For a converted root preserve its parent and optionally stamp its metadata.id as
-- StaticDisplayId on that root only. This script never assigns attributes or selects UI.
-- A missing or ambiguous root aborts the entire lookup before any results are returned.
-- The third result contains only individual scrap axles, never the enclosing scenery.
assert(game.PlaceId == 5690559708 and not game:GetService("RunService"):IsRunning(),
	"StaticTargets requires the Strasburg Railroad place in Studio Edit")
local ID_ATTRIBUTE = "StaticDisplayId"
local TOLERANCE = 0.35 -- studs. Closest same-name centers in the source are over 16 apart.
local folders, geometry = {}, {}

local function index(parent)
	local found = folders[parent]
	if found then return found end
	local named, tagged = {}, {}
	for _, child in parent:GetChildren() do
		local group = named[child.Name] or {}
		named[child.Name] = group
		table.insert(group, child)
		local id = child:GetAttribute(ID_ATTRIBUTE)
		if id ~= nil then
			assert(not tagged[id], "Duplicate StaticDisplayId under " .. parent:GetFullName() .. " / " .. tostring(id))
			tagged[id] = child
		end
	end
	found = {named = named, tagged = tagged}
	folders[parent] = found
	return found
end

local function scope(parent, name, className)
	local candidates = index(parent).named[name] or {}
	assert(#candidates == 1 and candidates[1].ClassName == className,
		"Expected one " .. className .. " under " .. parent:GetFullName() .. " / " .. name)
	return candidates[1]
end

local function positionMatches(child, center, pivot)
	local cached = geometry[child]
	if not cached then
		local pos = child:IsA("Model") and child:GetBoundingBox().Position or child.Position
		cached = {pos, child:GetPivot().Position}
		geometry[child] = cached
	end
	return (cached[1] - center).Magnitude <= TOLERANCE or (cached[2] - pivot).Magnitude <= TOLERANCE
end

local function identify(parent, name, className, center, pivot, id)
	local idx = index(parent)
	local found = id and idx.tagged[id]
	if found then
		assert(found:IsA("Model") or found:IsA("MeshPart"), "Invalid tagged root for " .. id)
	end
	for _, child in idx.named[name] or {} do
		if child == found or child.ClassName ~= className then continue end
		if positionMatches(child, center, pivot) then
			assert(not found, "Ambiguous train root under " .. parent:GetFullName() .. " / " .. (id or name))
			assert(child:GetAttribute(ID_ATTRIBUTE) == nil, "Conflicting StaticDisplayId for " .. (id or name))
			found = child
		end
	end
	assert(found, "Missing train root under " .. parent:GetFullName() .. " / " .. (id or name))
	return found
end

local scopes = {
	wm = workspace,
	sc = scope(workspace, "Scenery", "Folder"),
	mmo = scope(workspace, "Man Made Objects", "Folder"),
	ssm = game.ServerStorage,
	mm = scope(game.ServerStorage, "Museum Interior", "Folder"),
	hoppers = scope(workspace, "Hoppers Static", "Model"),
	motel = scope(workspace, "Red Caboose Motel", "Model"),
	archive = scope(game.ServerStorage, "Red Caboose Motel [Original]", "Model"),
}
scopes.motelBody = scope(scopes.motel, "Motel", "Model")
scopes.archiveBody = scope(scopes.archive, "Model", "Model")
local miniCenter = Vector3.new(-421.837, 3.469, -258.298)
scopes.mini = identify(scopes.mmo, "Model", "Model", miniCenter, miniCenter, nil)

-- id, mode, category, view, parent key, name, class, center xyz, pivot xyz.
-- Deliberately independent of GetChildren order, mesh IDs and source part counts.
local manifest = {
	{"hopper-1", "display", "hopper", "Hoppers", "hoppers", "lengthy hopper", "Model", -2136.059, 9.408, 109.98, -2136.056, 9.408, 109.98},
	{"hopper-2", "display", "hopper", "Hoppers", "hoppers", "lengthy hopper", "Model", -2071.433, 9.408, 109.98, -2071.431, 9.408, 109.98},
	{"hopper-3", "display", "hopper", "Hoppers", "hoppers", "lengthy hopper", "Model", -2006.77, 9.408, 110.034, -2006.768, 9.408, 110.034},
	{"hopper-4", "display", "hopper", "Hoppers", "hoppers", "lengthy hopper", "Model", -1942.094, 9.408, 110.034, -1942.092, 9.408, 110.034},
	{"hopper-5", "display", "hopper", "Hoppers", "hoppers", "lengthy hopper", "Model", -1877.425, 9.408, 110.034, -1877.422, 9.408, 110.034},
	{"wagon-1", "display", "hopper", "Wagons", "wm", "Prop Wagon", "Model", -19612.709, 17.364, 6250.907, -19612.709, 17.224, 6250.908},
	{"wagon-2", "display", "hopper", "Wagons", "wm", "Prop Wagon", "Model", -19567.268, 17.364, 6312.324, -19567.268, 17.224, 6312.324},
	{"rutland-9194", "display", "boxcar", "Vintage", "wm", "SRC Vintage Set \"Rutland 9194\" Boxcar", "Model", -541.34, 10.032, -48.352, -541.34, 11.1, -48.352},
	{"unnamed-coach", "display", "coach", "Coach", "wm", "Model", "Model", 1498.275, 10.549, 0.713, 1498.275, 10.549, 0.713},
	{"walnut-hollow", "display", "coach", "Vintage", "wm", "Coach No.65 \"Walnut Hollow\"", "Model", -463.28, 10.519, -48.247, -463.28, 10.519, -48.247},
	{"yard-truck-1", "display", "bogie", "SW9", "wm", "Model", "Model", -1632.075, 2.728, -81.81, -1631.689, 2.946, -81.321},
	{"yard-truck-2", "display", "bogie", "SW9", "wm", "Model", "Model", -1617.263, 2.9, -94.47, -1617.513, 3.126, -93.901},
	{"src-7312-tender", "functional", "tender", "Vintage", "wm", "SRC 7312", "Model", -554.536, 7.726, -23.258, -554.536, 7.726, -23.258},
	{"cranky-car", "functional", "handcar", "UndergroundEast", "wm", "CrankyCar", "Model", -289.616, -18.844, -19.581, -289.616, -19.094, -19.581},
	{"nw-hopper", "display", "hopper", "NW", "mmo", "N&W Heavy Coal Hopper", "Model", -19835.043, 13.84, 5670.89, -19835.045, 13.84, 5670.89},
	{"yard-locomotive", "display", "steam", "SW9", "mmo", "Locomotive", "Model", -1624.895, 11.446, -66.859, -1624.906, 11.488, -66.887},
	{"yard-tender", "display", "tender", "SW9", "mmo", "Tender", "Model", -1609.663, 6.7, -45.494, -1621.936, 1.899, -43.269},
	{"dead-sw9", "display", "diesel", "SW9", "mmo", "Dead SW-9", "Model", -1635.392, 11.957, -101.425, -1635.651, 11.596, -100.87},
	{"mini-covered-hopper", "meshed", "miniature", "Miniatures", "mini", "coveredhopperstandardlowpoly", "MeshPart", -433.495, 3.336, -260.144, -433.495, 3.336, -260.144},
	{"mini-boxcar", "meshed", "miniature", "Miniatures", "mini", "hi_cube_boxcar_1lowpoly", "MeshPart", -390.449, 3.705, -253.326, -390.449, 3.705, -253.326},
	{"mini-k4-tender", "meshed", "miniature", "Miniatures", "mini", "k4_tenderlowpoly", "MeshPart", -448.505, 3.323, -262.521, -448.505, 3.323, -262.521},
	{"mini-a5-switcher", "meshed", "miniature", "Miniatures", "mini", "a5_switcherlowpoly", "MeshPart", -458.706, 3.572, -264.137, -458.706, 3.572, -264.137},
	{"mini-flatcar", "meshed", "miniature", "Miniatures", "mini", "attx_flatcar_1lowpoly", "MeshPart", -412.935, 1.665, -256.888, -412.935, 1.665, -256.888},
	{"prr-1361", "meshed", "steam", "PRR", "sc", "PRR #1361 (Optimized)", "Model", 565.915, 8.714, -147.864, 565.913, 8.379, -147.864},
	{"prr-6755", "meshed", "steam", "PRR", "sc", "PRR #6755 (Optimized)", "Model", 583.655, 8.754, -171.114, 583.641, 8.39, -171.033},
	{"prr-460", "meshed", "steam", "PRR", "sc", "PRR #460", "Model", 423.658, 8.538, -200.218, 423.662, 8.137, -200.266},
	{"prr-5711-5809", "meshed", "diesel", "PRR", "sc", "PRR #5711 + #5809 (Optimized)", "Model", 451.171, 8.799, -169.277, 451.174, 8.572, -169.276},
	{"prr-3750", "meshed", "steam", "PRR", "sc", "PRR #3750", "Model", 498.151, 8.641, -186.54, 498.164, 8.241, -186.633},
	{"metroliner", "meshed", "electric", "Metroliner", "sc", "Metroliner", "Model", 1077.505, 10.704, -270.436, 1080.006, 12.079, -268.185},
	{"brickman-1", "buried", "gondola", "UndergroundWest", "sc", "Brickman 44ft Gondola (6.4 Untouched)", "Model", -2138.716, -21.317, 109.94, -2138.717, -21.317, 109.94},
	{"brickman-2", "buried", "gondola", "UndergroundWest", "sc", "Brickman 44ft Gondola (6.4 Untouched)", "Model", -2076.716, -21.317, 109.939, -2076.717, -21.317, 109.939},
	{"brickman-3", "buried", "gondola", "UndergroundWest", "sc", "Brickman 44ft Gondola (6.4 Untouched)", "Model", -2014.716, -21.317, 109.939, -2014.717, -21.317, 109.939},
	{"brickman-4", "buried", "gondola", "UndergroundWest", "sc", "Brickman 44ft Gondola (6.4 Untouched)", "Model", -1952.716, -21.317, 109.938, -1952.717, -21.317, 109.938},
	{"brickman-5", "buried", "gondola", "UndergroundWest", "sc", "Brickman 44ft Gondola (6.4 Untouched)", "Model", -1890.716, -21.317, 109.937, -1890.717, -21.317, 109.937},
	{"caboose-01", "display", "caboose", "CaboosesSouth", "sc", "PRR N5B (Needs Logos)", "Model", -3972.781, 37.11, 241.644, -3972.781, 37.11, 241.644},
	{"caboose-02", "display", "caboose", "CaboosesSouth", "sc", "UP N5B", "Model", -4139.948, 37.151, 282.11, -4139.948, 37.151, 282.11},
	{"caboose-03", "display", "caboose", "CaboosesSouth", "sc", "PRR N5B (Needs Logos)", "Model", -3972.786, 37.11, 282.694, -3972.786, 37.11, 282.694},
	{"caboose-04", "display", "caboose", "CaboosesSouth", "sc", "DRGW N5B (Done)", "Model", -3972.784, 37.11, 323.794, -3972.784, 37.11, 323.794},
	{"caboose-05", "display", "caboose", "CaboosesSouth", "sc", "Santa Fe N5B", "Model", -4064.628, 37.11, 331.938, -4064.628, 37.11, 331.938},
	{"caboose-06", "display", "caboose", "CaboosesSouth", "sc", "Santa Fe N5B", "Model", -3972.78, 37.11, 364.944, -3972.78, 37.11, 364.944},
	{"caboose-07", "display", "caboose", "CaboosesSouth", "sc", "PRR N5B (Needs Logos)", "Model", -3972.79, 37.11, 406.144, -3972.79, 37.11, 406.144},
	{"caboose-08", "display", "caboose", "Cabooses", "sc", "Southern N5B", "Model", -3972.785, 37.11, 447.293, -3972.785, 37.11, 447.293},
	{"caboose-09", "display", "caboose", "Cabooses", "sc", "Model", "Model", -4064.645, 37.64, 486.615, -4064.645, 37.64, 486.615},
	{"caboose-10", "display", "caboose", "Cabooses", "sc", "NP N5B (Needs Logos)", "Model", -3972.788, 37.01, 488.443, -3972.788, 37.01, 488.443},
	{"caboose-11", "display", "caboose", "Cabooses", "sc", "Model", "Model", -4120.39, 37.11, 489.213, -4120.39, 37.11, 489.213},
	{"caboose-12", "display", "caboose", "Cabooses", "sc", "Southern N5B", "Model", -3972.79, 37.01, 530.294, -3972.79, 37.01, 530.294},
	{"caboose-13", "display", "caboose", "Cabooses", "sc", "UP N5B", "Model", -4064.742, 37.2, 533.22, -4064.742, 37.2, 533.22},
	{"caboose-14", "display", "caboose", "Cabooses", "sc", "Model", "Model", -4120.244, 37.64, 536.043, -4120.244, 37.64, 536.043},
	{"caboose-15", "display", "caboose", "Cabooses", "sc", "Alaska N5B", "Model", -3972.791, 37.01, 572.394, -3972.791, 37.01, 572.394},
	{"caboose-16", "display", "caboose", "Cabooses", "sc", "Bay Window Caboose", "Model", -4064.395, 32.795, 580.74, -4064.396, 32.794, 580.74},
	{"caboose-17", "display", "caboose", "Cabooses", "sc", "Model", "Model", -4120.288, 37.145, 582.642, -4120.288, 37.145, 582.642},
	{"caboose-18", "display", "caboose", "Cabooses", "sc", "Southern N5B", "Model", -3972.795, 37.01, 615.394, -3972.795, 37.01, 615.394},
	{"caboose-19", "display", "caboose", "Cabooses", "sc", "Model", "Model", -4120.299, 37.045, 624.343, -4120.299, 37.045, 624.343},
	{"caboose-20", "display", "caboose", "CaboosesNorth", "sc", "Southern N5B", "Model", -3972.798, 37.01, 657.394, -3972.798, 37.01, 657.394},
	{"caboose-21", "display", "caboose", "CaboosesNorth", "sc", "Model", "Model", -4120.202, 37.145, 666.342, -4120.202, 37.145, 666.342},
	{"caboose-22", "display", "caboose", "CaboosesNorth", "sc", "UP N5B", "Model", -3972.8, 37.01, 699.144, -3972.8, 37.01, 699.144},
	{"caboose-23", "display", "caboose", "CaboosesNorth", "sc", "Model", "Model", -4120.244, 37.54, 713.343, -4120.244, 37.54, 713.343},
	{"caboose-24", "display", "caboose", "CaboosesNorth", "sc", "Model", "Model", -4120.05, 32.878, 766.894, -4120.05, 32.878, 766.894},
	{"caboose-25", "display", "caboose", "CaboosesNorth", "sc", "UP N5B", "Model", -4078.531, 37.025, 830.852, -4078.531, 37.025, 830.852},
	{"caboose-26", "display", "caboose", "CaboosesNorth", "sc", "UP N5B", "Model", -4014.532, 37.105, 830.937, -4014.532, 37.105, 830.937},
	{"scrap-truck-1", "display", "bogie", "TruckPair", "sc", "Model", "Model", -1177.839, 8.448, -166.248, -1184.637, 4.387, -166.102},
	{"scrap-truck-2", "display", "bogie", "TruckPair", "sc", "Model", "Model", -1162.263, 2.863, -166.664, -1162.187, 3.039, -166.901},
	{"motel-commuter-east", "meshed", "coach", "Motel", "motel", "CB&SRR Commuter - East", "Model", -3974.161, 38.285, 156.542, -3974.166, 38.285, 156.542},
	{"motel-commuter-west", "meshed", "coach", "Motel", "motel", "CB&SRR Commuter - West", "Model", -4080.317, 37.606, 155.692, -4080.31, 37.606, 155.692},
	{"motel-boxcar", "meshed", "boxcar", "Motel", "motelBody", "Boxcar", "MeshPart", -4027.294, 36.912, 126.964, -4027.294, 36.912, 126.964},
	{"museum-srr-89", "stored", "steam", "MuseumNorth", "mm", "SRR #89", "Model", 196.699, 8.745, -584.13, 196.703, 8.787, -584.131},
	{"museum-srr-31", "stored", "steam", "MuseumNorth", "mm", "SRR #31", "Model", 260.468, 8.198, -567.576, 260.456, 8.184, -567.579},
	{"museum-prr-car-1", "stored", "freight", "MuseumNorth", "mm", "Model", "Model", 363.197, 8.296, -563.061, 363.198, 8.296, -563.062},
	{"museum-steam-1", "stored", "steam", "MuseumNorth", "mm", "Model", "Model", 322.22, 9.876, -546.779, 322.188, 9.876, -546.79},
	{"museum-steam-2", "stored", "steam", "MuseumNorth", "mm", "Model", "Model", 396.216, 8.744, -515.838, 396.207, 8.745, -515.85},
	{"museum-prr-car-2", "stored", "freight", "MuseumNorth", "mm", "Model", "Model", 425.821, 7.785, -536.546, 425.822, 7.785, -536.547},
	{"museum-prr-7002", "stored", "steam", "MuseumNorth", "mm", "PRR #7002", "Model", 484.203, 8.417, -507.846, 484.238, 8.576, -507.913},
	{"museum-prr-1223", "stored", "steam", "MuseumSouth", "mm", "PRR 1223", "Model", 535.792, 9.534, -477.039, 535.787, 9.534, -477.042},
	{"museum-strasburg-20", "stored", "coach", "MuseumSouth", "mm", "Strasburg Coach #20", "Model", 371.7, 8.382, -471.475, 371.703, 8.382, -471.474},
	{"museum-strasburg-62", "stored", "coach", "MuseumSouth", "mm", "Strasburg Coach #62", "Model", 432.025, 8.28, -444.189, 432.024, 8.28, -444.19},
	{"museum-los-10", "stored", "selfPropelled", "MuseumSouth", "mm", "LO&S #10 Self - Propelled Car", "Model", 504.023, 8.718, -405.409, 504.021, 8.718, -405.41},
	{"museum-adler", "stored", "steam", "MuseumSouth", "mm", "Adler", "Model", 481.323, 10.857, -363.51, 474.467, 4.054, -366.839},
	{"museum-speeders", "stored", "speeders", "MuseumSouth", "mm", "Model", "Model", 399.027, 5.981, -402.38, 399.144, 5.981, -402.642},
	{"museum-src-33", "stored", "diesel", "MuseumSouth", "mm", "Model", "Model", 345.221, 7.37, -422.572, 345.221, 7.37, -422.572},
	{"museum-porta", "functional", "speeder", "MuseumSouth", "mm", "Model", "Model", 428.381, 6.716, -389.806, 422.998, 6.716, -392.262},
	{"museum-coach", "stored", "coach", "MuseumSouth", "mm", "Model", "Model", 294.332, 9.308, -438.28, 294.332, 9.308, -438.28},
	{"museum-srr-90", "stored", "steam", "MuseumNorth", "mm", "SRR #90", "Model", 241.781, 7.59, -514.391, 241.893, 7.472, -514.977},
	{"museum-parlor-88", "stored", "coach", "MuseumSouth", "mm", "Strasburg Parlor #88", "Model", 309.779, 8.542, -494.641, 309.779, 8.542, -494.641},
	{"museum-luxury-of-paradise", "stored", "coach", "MuseumSouth", "mm", "Model", "Model", 229.235, 8.802, -454.423, 229.235, 8.727, -454.423},
	{"template-3", "functional", "steam", "Template", "ssm", "Model", "Model", -17.311, -11.516, -89.599, -17.311, -11.516, -89.599},
	{"template-aem7", "stored", "electric", "Amtrak", "ssm", "AEM-7", "Model", 632.646, 10.029, -317.198, 632.643, 9.723, -317.195},
	{"template-amtrak", "stored", "electric", "Amtrak", "ssm", "Amtrak Engine", "Model", 635.395, 13.011, -408.542, 635.395, 13.011, -408.542},
	{"original-commuter-east", "original", "coach", "Motel", "archive", "CB&SRR Commuter", "Model", -3974.166, 38.285, 156.542, -3974.166, 38.285, 156.542},
	{"original-commuter-west", "original", "coach", "Motel", "archive", "CB&SRR Commuter", "Model", -4080.31, 37.606, 155.692, -4080.31, 37.606, 155.692},
	{"original-boxcar", "original", "boxcar", "Motel", "archiveBody", "Boxcar", "Model", -4027.294, 36.912, 126.964, -4027.294, 36.912, 125.936},
	{"detached-cab", "buried", "steamCab", "DetachedCab", "mmo", "Model", "Model", -653.477, -4.472, -102.386, -659.177, -4.234, -99.579},
}

local roots, metadata, seen, usedIds = {}, {}, {}, {}
for i, spec in manifest do
	local id, mode, category, view, parentKey, name, className, x, y, z, px, py, pz = table.unpack(spec)
	assert(not usedIds[id], "Repeated manifest ID " .. id)
	usedIds[id] = true
	local parent = scopes[parentKey]
	local root = identify(parent, name, className, Vector3.new(x, y, z), Vector3.new(px, py, pz), id)
	assert(not seen[root], "Repeated train instance for " .. id)
	assert(root.Parent == parent, "Parent changed for " .. id)
	seen[root] = true
	roots[i] = root
	metadata[i] = {
		id = id, mode = mode, category = category, view = view,
		sourceName = name, inWorkspace = root:IsDescendantOf(workspace),
		tagged = root:GetAttribute(ID_ATTRIBUTE) == id,
	}
end
for i, root in roots do
	local ancestor = root.Parent
	while ancestor do
		assert(not seen[ancestor], "Nested train root " .. metadata[i].id)
		ancestor = ancestor.Parent
	end
end

local scrapAxles = {}
local scrap = scope(scopes.mmo, "Yard scrap", "Model")
for _, child in scrap:GetChildren() do
	if child.Name == "Axle" and child:IsA("UnionOperation")
		and (child.Size - Vector3.new(9, 3.9, 3.9)).Magnitude < 0.12 then
		table.insert(scrapAxles, child)
	end
end
table.sort(scrapAxles, function(a, b)
	local u, v = a.Position, b.Position
	if u.X ~= v.X then return u.X < v.X end
	if u.Z ~= v.Z then return u.Z < v.Z end
	return u.Y < v.Y
end)
return roots, metadata, scrapAxles
