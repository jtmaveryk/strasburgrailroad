local signal = script.Parent
local master = signal.MasterScript
local function bind(sensor)
	if not sensor:IsA("BasePart") then return end
	local trigger = master.Triggers:FindFirstChild(sensor.Name)
	if not trigger then return end
	sensor.Transparency = 1
	local seats = {}
	local running = false
	sensor.Touched:Connect(function(part)
		if not (part:IsA("Seat") or part:IsA("VehicleSeat")) then return end
		seats[part] = true
		if running then return end
		running = true
		local distance = math.max(sensor.Size.X, sensor.Size.Z)
		while sensor.Parent and next(seats) do
			for seat in seats do
				if not seat:IsDescendantOf(workspace) or (sensor.Position - seat.Position).Magnitude >= distance then
					seats[seat] = nil
				end
			end
			if not next(seats) then break end
			trigger.Value = true
			task.wait(0.15)
		end
		if not master.Auto.Value then trigger.Value = false end
		running = false
	end)
end
signal.Sensors.ChildAdded:Connect(bind)
for _, sensor in signal.Sensors:GetChildren() do bind(sensor) end
