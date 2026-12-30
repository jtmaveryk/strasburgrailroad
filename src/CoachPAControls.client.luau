local player=game:GetService("Players").LocalPlayer
local PA=require(game.ReplicatedStorage:WaitForChild("CoachPA"))
local event=game.ReplicatedStorage:WaitForChild("CoachPAControl")
local Panel=require(script.Parent:WaitForChild("CoachPAPanel"))
local pg=player:WaitForChild("PlayerGui")
local panel,coach,lastSeen
local function volume(level)
	if coach and PA.allowed(player) then event:FireServer(coach,"Volume",level) end
end
local function choose(i)
	if coach and PA.allowed(player) then
		event:FireServer(coach,i,coach:GetAttribute("PAPlayback"))
	end
end
while task.wait(.10) do
	if not PA.allowed(player) then
		if panel then panel.gui:Destroy() panel=nil end
		coach=nil
		continue
	end
	local unit=PA.aboard(player)
	if unit then
		coach,lastSeen=unit,os.clock()
	elseif not coach or not coach.Parent or os.clock()-lastSeen>.45 then
		if panel then panel.gui.Enabled=false end
		coach=nil
		continue
	end
	if not panel then panel=Panel.new(pg,PA.lines,choose,volume) end
	panel.gui.Enabled=true
	local i,start=PA.decode(coach:GetAttribute("PAPlayback"))
	panel.update(i,if i then workspace:GetServerTimeNow()-start else 0,coach:GetAttribute("PAVolume") or 100)
end
