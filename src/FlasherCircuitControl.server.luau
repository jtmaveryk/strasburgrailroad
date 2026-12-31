-- One phase for both approaches. Replicate a small state change, not every lens.
local flash = script.Parent
local active = flash.Parent.CrossingValues.CrossingSignals
local display = flash.Parent.Parent.Signals
local revision = 0

local function update()
	revision += 1
	local token = revision
	if not active.Value then
		flash.Value = false
		display:SetAttribute("Phase", 0)
		return
	end
	local start = os.clock()
	local interval = display:GetAttribute("HalfPeriod")
	while token == revision and active.Value do
		local step = math.floor((os.clock() - start) / interval)
		flash.Value = step % 2 == 0
		display:SetAttribute("Phase", 1 + step % 2)
		task.wait(math.max(.01, start + (step + 1) * interval - os.clock()))
	end
end
active.Changed:Connect(update)
update()
