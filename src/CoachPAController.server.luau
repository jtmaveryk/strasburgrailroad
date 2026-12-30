-- Only the server chooses which physical cars carry a broadcast.
local storage=game:GetService("ReplicatedStorage")
local players=game:GetService("Players")
local PA=require(storage:WaitForChild("CoachPA"))
local cars=require(script.Parent:WaitForChild("RailCoaches"))
local event=storage:WaitForChild("CoachPAControl")
local sessions,last,lastVolume={},{},{}
local function stop(s)
	sessions[s]=nil
	for car in s.members do
		if car.Parent and car:GetAttribute("PAPlayback")==s.token then car:SetAttribute("PAPlayback",nil) end
	end
end
local function assign(s,chain)
	for car in s.members do
		if not chain[car] and car.Parent and car:GetAttribute("PAPlayback")==s.token then
			car:SetAttribute("PAPlayback",nil)
		end
	end
	for car in chain do
		if car:GetAttribute("PAVolume")~=s.volume then car:SetAttribute("PAVolume",s.volume) end
		if car:GetAttribute("PAPlayback")~=s.token then car:SetAttribute("PAPlayback",s.token) end
	end
	s.members=chain
end

event.OnServerEvent:Connect(function(player,coach,index,expected)
	if not PA.allowed(player) or typeof(coach)~="Instance" then return end
	local now=workspace:GetServerTimeNow()
	if index=="Volume" then
		-- Hundredths of normal gain. 100 = 1x and 20000 = 200x.
		if typeof(expected)~="number" or not (expected>=0 and expected<=20000) then return end
		-- Allow a drag update and its final release in the same network frame.
		local nextSlot=math.max(lastVolume[player] or 0,now-.08)
		if nextSlot>now then return end
		lastVolume[player]=nextSlot+.04
		if PA.aboard(player)~=coach then return end
		local level=math.round(expected)
		for car in cars.passengerChain(coach) do
			car:SetAttribute("PAVolume",level)
		end
		for s in sessions do
			if s.members[coach] then s.volume=level end
		end
		return
	end
	if typeof(index)~="number" or not PA.lines[index] then return end
	if now-(last[player] or 0)<.12 then return end
	last[player]=now
	if PA.aboard(player)~=coach then return end
	-- A delayed stop must never restart a clip or cancel a newer selection.
	if coach:GetAttribute("PAPlayback")~=expected then return end
	local line=PA.lines[index]
	if line.id<=0 or line.seconds<=0 then return end
	local chain=cars.passengerChain(coach)
	if not chain[coach] then return end
	local current=PA.decode(expected)
	for s in sessions do
		for car in chain do
			if s.members[car] then stop(s) break end
		end
	end
	if current==index then return end
	local start=now+.35
	local s={anchor=coach,members={},token=string.format("%d@%.4f",index,start),start=start,finish=start+line.seconds}
	s.volume=coach:GetAttribute("PAVolume") or 100
	sessions[s]=true
	assign(s,chain)
end)
players.PlayerRemoving:Connect(function(p) last[p]=nil lastVolume[p]=nil end)

-- A cut leaves the PA with the originating coach. If two active consists
-- join, keep only the more recent announcement.
local elapsed=0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	if not next(sessions) then return end
	elapsed+=dt
	if elapsed<.15 then return end
	elapsed=0
	local now=workspace:GetServerTimeNow()
	local owner={}
	local chains={}
	for s in sessions do
		if now>=s.finish or not s.anchor:IsDescendantOf(workspace) then
			stop(s)
			continue
		end
		local chain=cars.passengerChain(s.anchor)
		chains[s]=chain
		for car in chain do
			if not owner[car] or owner[car].start<s.start then owner[car]=s end
		end
	end
	for s,chain in chains do
		if owner[s.anchor]==s then assign(s,chain) else stop(s) end
	end
end)
