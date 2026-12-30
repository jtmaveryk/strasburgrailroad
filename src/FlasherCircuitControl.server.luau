local flash = script.Parent
local active = flash.Parent.CrossingValues.CrossingSignals
local revision = 0
local function update()
	revision += 1
	local token = revision
	if not active.Value then
		-- Notify gate and lamp controllers even if the phase was already off.
		if not flash.Value then flash.Value = true end
		flash.Value = false
		return
	end
	while token == revision and active.Value do
		flash.Value = not flash.Value
		task.wait(0.5)
	end
end
active.Changed:Connect(update)
update()
