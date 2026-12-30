local lights = script.Parent
local box = lights.Parent.Parent.ControlBox
local signal = box.CrossingValues.CrossingSignals
local phase = box.FlasherCircuit
local function update()
	for _, suffix in {"1", "1A", "2", "2A"} do
		local enabled = signal.Value and (phase.Value == (#suffix == 1))
		local side = lights["SideLight" .. suffix]
		side.Material = if enabled then Enum.Material.Neon else Enum.Material.SmoothPlastic
		side.BrickColor = BrickColor.new(if enabled then 1004 else 1003)
		local red = lights["Red" .. suffix]
		red.Lamp.Light.Visible = enabled
		red.DynamicLight.Enabled = enabled
	end
end
signal.Changed:Connect(update)
phase.Changed:Connect(update)
update()
