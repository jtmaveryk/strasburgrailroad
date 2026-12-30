-- Most of this signal's phases do not use any flashing arrows.
local function set(ref, enabled)
	local light = ref:IsA("ObjectValue") and ref.Value
	if not light or not light.Parent then return end
	local off, on, lamp = light:FindFirstChild("Off"), light:FindFirstChild("On"), light:FindFirstChild("SurfaceLight")
	if off then off.Enabled = not enabled end
	if on then on.Enabled = enabled end
	if lamp then
		if enabled and lamp.Range ~= 30 then lamp.Range = 30 end
		lamp.Enabled = enabled
	end
end

script.ChildRemoved:Connect(function(ref) set(ref, false) end)
while true do
	if not script:FindFirstChildOfClass("ObjectValue") then
		script.ChildAdded:Wait()
	else
		for _, ref in script:GetChildren() do set(ref, true) end
		task.wait(0.5)
		for _, ref in script:GetChildren() do set(ref, false) end
		task.wait(0.5)
	end
end
