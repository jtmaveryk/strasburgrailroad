-- Run against the Rail Drive coach templates in Edit. The old shell's
-- convex collision fills the doorway. Keep it for rollback only.
assert(game.PlaceId==5690559708 and game:GetService("RunService"):IsEdit())
local function rebuild(shell)
	local function block(name,x,y,z,dx,dy,dz)
		local part=Instance.new("Part")
		part.Name=name
		part.Size=Vector3.new(dx,dy,dz)
		part.CFrame=shell.CFrame*CFrame.new(x,y,z)
		part.Anchored=true
		part.Massless=true
		part.Transparency=1
		part.CastShadow=false
		part.CanTouch=false
		part.CanCollide=true
		part.CollisionGroup=shell.CollisionGroup
		part.Parent=shell.Parent
	end
	-- Coordinates relative to the original collision shell. The separate
	-- floor and step parts stay in place, as do the automatic seats.
	block("OpenAirRoof",0,5.59,0,78.6,1.32,8.2)
	for _,side in {-1,1} do
		block("OpenAirEave",0,4.69,side*5.04,79.4,1.37,2)
		block("OpenAirSill",0,-3.03,side*5.88,75.3,3.68,.4)
		block("OpenAirCanopy",side*40.38,4.31,0,2.68,.98,12.1)
		for _,endSign in {-1,1} do
			-- Leave a straight 3.6-stud passage through both vestibules.
			block("OpenAirEnd",endSign*37.56,-.37,side*3.90,.32,8.9,4.2)
			block("PlatformRail",endSign*41.54,-3.02,side*2.94,.18,3.6,1.88)
		end
	end
	shell.CanCollide=false
	shell.CanTouch=false
	shell.CanQuery=false
	shell:SetAttribute("OpenAirPassage",true)
end

local shells={}
for _,key in {"Hourly","Half"} do
	local stock=game.ServerStorage["RailCoach_"..key].Model.Value
	assert(stock:GetAttribute("RailDrive") and stock:GetAttribute("RailCoachSet"))
	for _,v in stock:GetDescendants() do
		if v:IsA("UnionOperation") and v.Transparency==1
			and (v.Size-Vector3.new(83.5954,12.6114,12.3085)).Magnitude<.05
			and v.CFrame.UpVector.Y>.999 and v.Parent.Name:find("Open Air") then
			table.insert(shells,v)
		end
	end
end
assert(#shells==3,"Check open-air coach geometry before rebuilding")
local changed=0
for _,shell in shells do
	if not shell:GetAttribute("OpenAirPassage") then
		rebuild(shell)
		changed+=1
	end
end
return changed
