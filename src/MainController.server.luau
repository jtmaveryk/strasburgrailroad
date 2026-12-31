-- One interlock per road. Only actual travel of both arms proves an end stop.
local box = script.Parent
local display = box.Parent.Signals
local values = box.CrossingValues
local config = box.Configuration
local state = box.IsOn
local signal = box.SignalValues.Signal1
local hinges = {display.North.Drive.Servo, display.South.Drive.Servo}
local revision = 0

for _, hinge in hinges do
	local root = hinge.Attachment1.Parent
	if root:CanSetNetworkOwnership() then root:SetNetworkOwner(nil) end
end

local function prove()
	local raised, lowered = true, true
	for _, hinge in hinges do
		raised = raised and hinge.Active and hinge.CurrentAngle >= hinge.UpperAngle - 1
		lowered = lowered and hinge.Active and math.abs(hinge.CurrentAngle) <= 1
	end
	values.GateRaised.Value = raised
	values.GateLowered.Value = lowered
	return raised, lowered
end

local function update()
	revision += 1
	local token = revision
	local down = state.Value
	box.Down.Material = if down then Enum.Material.Neon else Enum.Material.SmoothPlastic
	box.Up.Material = if down then Enum.Material.SmoothPlastic else Enum.Material.Neon
	if down then
		if not values.CrossingSignals.Value and config.EnablePreempt.Value then
			signal.Value = 2
			task.wait(4)
			if token ~= revision then return end
		end
		signal.Value = 3
		if not values.CrossingSignals.Value then
			values.CrossingSignals.Value = true
			values.Bell.Value = true
			task.wait(config.GateLowerDelay.Value)
			if token ~= revision then return end
		end
	else
		values.Bell.Value = false
	end
	values.Gate.Value = down
	for _, hinge in hinges do
		hinge.TargetAngle = if down then 0 else hinge.UpperAngle
	end
	local started = os.clock()
	local warned = false
	while token == revision do
		local raised, lowered = prove()
		if down then
			values.Bell.Value = not (config.NoBellWhenGateLowered.Value and lowered)
		elseif raised or not config.ActiveUntilGateRaised.Value then
			signal.Value = 1
			values.CrossingSignals.Value = false
		end
		if (down and lowered) or (not down and raised) then return end
		if not warned and os.clock() - started > 12 then
			warned = true
			warn(box.Parent:GetAttribute("Road"), "waiting for both crossing arms")
		end
		task.wait(if warned then .5 else .1)
	end
end

values.Bell.Changed:Connect(function(on) display:SetAttribute("Ring", on) end)
state.Changed:Connect(update)
update()
