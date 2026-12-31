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

-- Refresh only the displays and client script on the 6806 installation.
return function(build,previous,lamps,apply)
	assert(game.PlaceId==5690559708 and game.CreatorId==445190 and not game.RunService:IsRunning())
	local sites=game.CollectionService:GetTagged("StrasburgCrossing")
	for i=#sites,1,-1 do
		if not sites[i]:IsDescendantOf(workspace) then table.remove(sites,i) end
	end
	assert(#sites==4)
	table.sort(sites,function(a,b) return a.ControlBox.Up.Position.X>b.ControlBox.Up.Position.X end)
	local expected={1781338078,497153199,1840283620,2544024995}
	local client=game.StarterPlayer.StarterPlayerScripts.CrossingLamps
	local staged,plates,counts,slots={},{},{},{}
	local function check(i,c)
		assert(client.Source==previous and signature(c)==expected[i],"Reconcile site "..i)
		assert(c:IsDescendantOf(workspace) and not slots[i]:FindFirstChild("Original plates"))
		for _,plate in findPlates(c) do assert(table.find(plates[i],plate)) end
	end
	for i,c in sites do
		slots[i]=game.ServerStorage["Crossing originals 6782"][c:GetAttribute("Road")]
		plates[i]=findPlates(c)
		check(i,c)
		local model=build(slots[i][c.Name],i)
		local display=model.Signals
		assert(display:GetAttribute("Revision")>=2 and model:GetAttribute("Road")==c:GetAttribute("Road"))
		assert((display:GetAttribute("Center")-c.Signals:GetAttribute("Center")).Magnitude<.01)
		display.Parent=nil
		model:Destroy()
		staged[i],counts[i]=display,#display:GetDescendants()
	end
	if not apply then
		for _,display in staged do display:Destroy() end
		return counts
	end
	for i,c in sites do check(i,c) end
	game.ChangeHistoryService:SetWaypoint("Before signal rebuild")
	for i,c in sites do
		archivePlates(plates[i],slots[i])
		local old=c.Signals
		old.Parent=nil
		staged[i].Parent=c
	end
	client.Source=lamps
	game.ChangeHistoryService:SetWaypoint("Rebuild crossing signals")
	return counts
end
