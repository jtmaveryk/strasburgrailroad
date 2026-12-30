local control = script.Parent
local state = control.IsOn
local values = control.CrossingValues
local config = control.Configuration
local signal = control.SignalValues.Signal1
local revision = 0

local function updateBell()
	values.Bell.Value = values.CrossingSignals.Value and state.Value
		and not (config.NoBellWhenGateLowered.Value and values.GateLowered.Value)
end

local function update()
	revision += 1
	local token = revision
	local down = state.Value
	control.Down.Material = if down then Enum.Material.Neon else Enum.Material.SmoothPlastic
	control.Up.Material = if down then Enum.Material.SmoothPlastic else Enum.Material.Neon
	if down then
		if config.EnablePreempt.Value then
			signal.Value = 2
			task.wait(4)
			if token ~= revision then return end
		end
		signal.Value = 3
		values.CrossingSignals.Value = true
		updateBell()
		task.wait(config.GateLowerDelay.Value)
		if token ~= revision then return end
		values.GateRaised.Value = false
		values.Gate.Value = true
	else
		values.Bell.Value = false
		values.Gate.Value = false
		values.GateLowered.Value = false
		if config.ActiveUntilGateRaised.Value then
			local deadline = os.clock() + 20
			while not values.GateRaised.Value and os.clock() < deadline do
				task.wait(0.2)
				if token ~= revision then return end
			end
		end
		signal.Value = 1
		values.CrossingSignals.Value = false
	end
end

values.GateLowered.Changed:Connect(updateBell)
state.Changed:Connect(update)
update()
