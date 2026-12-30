-- No. 765's boiler blowdown is separate from the cylinder cocks. The
-- outlet is surveyed at the lower lip of the flared pipe on NKP_Delivery.
local Blowdown = {}

function Blowdown.bind(model,seat)
	local port = model.NKP_Delivery.BoilerBlowdown
	local function plume(parent,name,life,speed,size,spread)
		local p=Instance.new("ParticleEmitter")
		p.Name=name
		p.Enabled=false
		p.Texture="rbxasset://textures/particles/smoke_main.dds"
		p.LightEmission,p.LightInfluence=0,1
		p.EmissionDirection=Enum.NormalId.Bottom
		p.Color=ColorSequence.new(Color3.fromRGB(215,216,214),Color3.fromRGB(241,243,246))
		p.Lifetime=life
		p.Speed=speed
		p.SpreadAngle=Vector2.new(spread,spread)
		p.Rotation=NumberRange.new(0,360)
		p.RotSpeed=NumberRange.new(-65,65)
		p.Size=NumberSequence.new({
			NumberSequenceKeypoint.new(0,size*.19),
			NumberSequenceKeypoint.new(.32,size*.58),
			NumberSequenceKeypoint.new(1,size)})
		p.Transparency=NumberSequence.new({
			NumberSequenceKeypoint.new(0,.28),
			NumberSequenceKeypoint.new(.4,.54),
			NumberSequenceKeypoint.new(1,1)})
		p.Parent=parent
		return p
	end
	local jet=plume(port,"BlowdownJet",NumberRange.new(.095,.145),NumberRange.new(14,19),1.65,13)
	jet.VelocityInheritance=.92
	local shoe=Instance.new("Attachment")
	shoe.Name="BlowdownSpread"
	shoe.CFrame=port.CFrame*CFrame.new(0,-1.43,0)
	shoe.Parent=port.Parent
	local cloud=plume(shoe,"BlowdownMist",NumberRange.new(.8,1.42),NumberRange.new(5,11),6,53)
	cloud.EmissionDirection=Enum.NormalId.Back
	cloud.Acceleration=Vector3.new(0,4,0)
	cloud.Drag=1.85
	cloud.VelocityInheritance=.23
	local rush=Instance.new("Sound")
	rush.Name="BoilerDischarge"
	rush.SoundId="rbxassetid://130730262452898"
	rush.Looped=true
	rush.RollOffMinDistance=10
	rush.RollOffMaxDistance=145
	rush.PlaybackSpeed=.82
	rush.Parent=port

	local untilTime,readyAt=0,0
	local function close()
		untilTime=0
		cloud.Enabled,jet.Enabled=false,false
		rush:Stop()
		seat:SetAttribute("BlowingDown",false)
	end
	local valve={}
	function valve.open(psi,level)
		local now=workspace:GetServerTimeNow()
		if now<readyAt or untilTime>0 or psi<40 or level<.35 then return end
		untilTime=now+3
		readyAt=untilTime+5
		seat:SetAttribute("BlowdownReadyAt",readyAt)
		seat:SetAttribute("BlowingDown",true)
		jet.Rate,cloud.Rate=115,48
		jet.Enabled,cloud.Enabled=true,true
		rush.Volume=.38
		rush:Play()
		-- Even if the simulation is parked, the discharge must stop.
		local deadline=untilTime
		task.delay(3,function()
			if seat.Parent and untilTime==deadline then close() end
		end)
	end
	function valve.step(dt,psi,level)
		if untilTime==0 then return 0 end
		local left=untilTime-workspace:GetServerTimeNow()
		if left<=0 or psi<25 or level<=.29 then close() return 0 end
		local flow=math.clamp(left*2,0,1)*math.clamp(math.sqrt(psi/235),.32,1)
		jet.Rate,cloud.Rate=math.round(160*flow),math.round(76*flow)
		rush.Volume=.63*flow
		return math.min(dt,left)*flow
	end
	return valve
end

return Blowdown
