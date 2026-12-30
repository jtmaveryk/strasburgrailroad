-- Shared server check for the hand stand and Track Switch. Inspection never
-- reserves a route. A real throw always checks the live track again.
local lockedUntil=setmetatable({},{__mode="k"})
-- A spawn can contain many coaches, even after they have been uncoupled.
-- Return the vehicle to outline and the branch to skip on the next query.
local function vehicle(part)
	local root,child,unit=part
	while root and root.Parent~=workspace do
		if root:IsA("Model") and (root:HasTag("RailCoach") or root.Name=="Tender" or root.Name=="Locomotive") then
			unit=root
		end
		child,root=root,root.Parent
	end
	if not root then return end
	if unit then return unit,unit end
	if child and child:IsA("Model") then
		-- Legacy coach and freight sets have one direct model per car.
		-- A single boxcar with two truck submodels has its own body parts.
		if not root:GetAttribute("TrainId") and not root:FindFirstChildWhichIsA("BasePart")
			and child:FindFirstChild("Connect",true) then return child,child end
		if child.Name:match("^Tender truck") or child.Name:match("^TankWheel") then
			local tender=root:FindFirstChild("Tender")
			if tender then return tender,child end
		end
	end
	return root,root
end

local function occupants(turnout,all)
	local stock,found={},{}
	for _,m in workspace:GetChildren() do
		if m:IsA("Model") and (m:GetAttribute("StockId") or m:GetAttribute("TrainId")) then
			table.insert(stock,m)
		end
	end
	if #stock==0 then return found end
	local query=OverlapParams.new()
	query.IncludeInstances=stock
	query.MaxParts=1
	local skipped={}
	for _,route in turnout:GetChildren() do
		if not route:FindFirstChild("MeshRail") then continue end
		for _,rail in route:GetChildren() do
			if rail.Name~="MeshRail" or not rail:IsA("BasePart") then continue end
			local region=rail.CFrame*CFrame.new(0,6,0)
			local size=Vector3.new(10,14,rail.Size.Z+10)
			while true do
				local part=workspace:GetPartBoundsInBox(region,size,query)[1]
				if not part then break end
				-- Throw safety only needs the first part. Selection never
				-- narrows the occupancy checks used by either control.
				if not all then return {part} end
				local target,branch=vehicle(part)
				if not target then break end
				if not table.find(found,target) then table.insert(found,target) end
				-- No. 765 is itself the engine body. After a hit on it,
				-- keep its nested tender in the search for a second hit.
				local tender=target:FindFirstChild("Tender")
				local index=tender and table.find(stock,target)
				if index and not table.find(found,tender) then
					stock[index]=tender
					for _,child in target:GetChildren() do
						if child.Name:match("^Tender truck") or child.Name:match("^TankWheel") then
							table.insert(stock,child)
						end
					end
					query.IncludeInstances=stock
				else
					table.insert(skipped,branch)
					query.ExcludeInstances=skipped
				end
			end
		end
	end
	return found
end
return function(turnout,inspect)
	-- The automatic controller already owns the disabled prompt. Check
	-- physical clearance without letting its own reservation block release.
	if inspect=="occupied" then return #occupants(turnout,false)>0 end
	local now=os.clock()
	local button=turnout:FindFirstChild("Button") or turnout:FindFirstChild("Show")
	local prompt=button and button:FindFirstChildOfClass("ProximityPrompt")
	local reserved=prompt and not prompt.Enabled
	local moving=now<(lockedUntil[turnout] or 0)
	if inspect==true then
		local stock=occupants(turnout,true)
		if reserved and #stock==0 then
			local owner=turnout:FindFirstChild("ReservedBy")
			local target=owner and owner.Value and vehicle(owner.Value)
			if target then table.insert(stock,target) end
		end
		return if #stock>0 or reserved then "blocked" elseif moving then "moving" else "clear",stock
	end
	if moving or reserved or #occupants(turnout,false)>0 then return false end
	if inspect=="available" then return true end
	lockedUntil[turnout]=now+.55
	return true
end
