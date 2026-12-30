-- Shared read-only rules for the controller and the Lead's panel.
local PA={}
PA.lines=require(script.Parent:WaitForChild("CoachPAScript"))
function PA.allowed(player)
	local rank=player:GetAttribute("RailroadRank")
	return typeof(rank)=="number" and rank>=250
end

function PA.aboard(player)
	local char=player.Character
	local hum=char and char:FindFirstChildOfClass("Humanoid")
	local root=hum and hum.RootPart
	if not root or hum.Health<=0 then return end
	local part=hum.SeatPart
	if not part then
		local feet=RaycastParams.new()
		feet.FilterDescendantsInstances={char}
		feet.RespectCanCollide=true
		local leg=char:FindFirstChild("Left Leg")
		local depth=root.Size.Y*.5+hum.HipHeight+(if leg then leg.Size.Y else 0)+1.25
		local hit=workspace:Raycast(root.Position,-Vector3.yAxis*depth,feet)
		part=hit and hit.Instance
	end
	while part and part~=workspace do
		if part:HasTag("RailCoach") and part:IsDescendantOf(workspace) then
			local body=part:FindFirstChild("RailBody")
			if body and body:GetAttribute("CoachPA") then
				local v=body.CFrame:PointToObjectSpace(root.Position)
				if math.abs(v.X)<=body:GetAttribute("CoachHalfLength")+1 and math.abs(v.Z)<8.8 and v.Y>3 and v.Y<16 then
					return part
				end
			end
			return
		end
		part=part.Parent
	end
end

function PA.decode(token)
	if typeof(token)~="string" then return end
	local i,start=token:match("^(%d+)@([%d.]+)$")
	if i and PA.lines[tonumber(i)] then return tonumber(i),tonumber(start) end
end
return PA
