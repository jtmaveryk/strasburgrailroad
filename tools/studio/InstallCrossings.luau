-- Run in Studio Edit with BuildCrossing and the reviewed source strings.
-- Staging performs the same preflight and detached build without changing the place.
local function signature(site)
	local rows = {}
	for _, v in site:GetDescendants() do
		local s = v:GetFullName().."|"..v.ClassName..game.HttpService:JSONEncode(v:GetAttributes())..table.concat(v:GetTags())
		if v:IsA("LuaSourceContainer") then
			s ..= v.Source..tostring(v.Enabled)
		elseif v:IsA("BasePart") then
			s ..= tostring(v.CFrame)..tostring(v.Size)..tostring(v.Color)..v.Material.Name
				..tostring(v.Transparency)..tostring(v.CanCollide)..tostring(v.Anchored)
		elseif v:IsA("ValueBase") then
			s ..= tostring(v.Value)
		elseif v:IsA("Sound") then
			s ..= v.SoundId..tostring(v.Volume)
		elseif v:IsA("Decal") then
			s ..= v.Texture
		end
		table.insert(rows,s)
	end
	table.sort(rows)
	local h = 0
	for _,s in rows do
		for j=1,#s do h = (h*131+s:byte(j))%4294967296 end
	end
	return h
end

-- The two-sided legacy decals live outside the crossing models.
local function findPlates(c)
	local result = {}
	for _,v in workspace["Man Made Objects"]:GetChildren() do
		if v.Name~="Part" or not v:IsA("BasePart") or (v.Position-c.ControlBox.Up.Position).Magnitude>=90 then continue end
		if (v.Size-Vector3.new(.001,1,1.5)).Magnitude>.001 or v.Transparency~=1 then continue end
		if #v:GetChildren()==2 and signature(v)==130150337 then table.insert(result,v) end
	end
	assert(#result==2,"Reconcile old plate geometry")
	return result
end

local function archivePlates(plates,slot)
	local folder=Instance.new("Folder")
	folder.Name,folder.Parent="Original plates",slot
	for _,v in plates do v.Parent=folder end
end

return function(build, source, apply)
	assert(game.PlaceId==5690559708 and game.CreatorId==445190 and not game.RunService:IsRunning())
	local originals, replacements = {}, {}
	local server = game.ServerScriptService
	local clients = game.StarterPlayer.StarterPlayerScripts
	local stock = server.StockControls
	local backupName = "Crossing originals 6782"
	local function check()
		assert(not game.ServerStorage:FindFirstChild(backupName))
		assert(not server:FindFirstChild("CrossingOccupancy") and not clients:FindFirstChild("CrossingLamps"))
		assert(stock.Source==source.previousStock, "Reconcile StockControls")
		assert(#game.CollectionService:GetTagged("StrasburgCrossing")==0)
	end
	check()
	for _,v in workspace:GetDescendants() do
		if v.Name=="Railroad Crossing Signal (w/Gate)" then table.insert(originals,v) end
	end
	assert(#originals==4)
	table.sort(originals,function(a,b) return a.ControlBox.Up.Position.X>b.ControlBox.Up.Position.X end)
	local expected = {3272836659,2088785297,2265855718,4146729878}
	local counts,plates = {},{}
	for i,c in originals do
		assert(signature(c)==expected[i], "Reconcile site "..i)
		plates[i] = findPlates(c)
		local new = build(c,i)
		local box = new.ControlBox
		box.MainController.Source = source.controller
		box.FlasherCircuit.FlasherCircuitControl.Source = source.flasher
		replacements[i] = new
		counts[i] = #new:GetDescendants()
		task.wait()
	end
	if not apply then
		for _,model in replacements do model:Destroy() end
		return counts
	end
	local occupancy = Instance.new("Script")
	occupancy.Name, occupancy.Source = "CrossingOccupancy",source.occupancy
	local lamps = Instance.new("LocalScript")
	lamps.Name, lamps.Source = "CrossingLamps",source.lamps
	local archive = Instance.new("Folder")
	archive.Name = backupName
	check()
	for i,c in originals do
		assert(signature(c)==expected[i], "Changed during build")
		for _,plate in findPlates(c) do assert(table.find(plates[i],plate)) end
	end
	game.ChangeHistoryService:SetWaypoint("Before public road signals")
	archive.Parent = game.ServerStorage
	for i,c in originals do
		local slot = Instance.new("Folder")
		slot.Name = replacements[i]:GetAttribute("Road")
		local parent = Instance.new("ObjectValue")
		parent.Name, parent.Value, parent.Parent = "OriginalParent",c.Parent,slot
		slot.Parent = archive
		archivePlates(plates[i],slot)
		c.Parent = slot
		replacements[i].Parent = parent.Value
	end
	stock.Source = source.stock
	occupancy.Parent, lamps.Parent = server,clients
	game.ChangeHistoryService:SetWaypoint("Install four Strasburg crossings")
	return counts
end
