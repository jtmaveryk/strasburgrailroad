-- Preserve the truck's original driver list and behavior without logging every wheel or limb contact.
local seat = script.Parent
local allowed = {
	mrstreetcar = true,
	unbornvassily = true,
	bossbananzaman = true,
	britishrailwaysmrc = true,
}
local pending = false

seat.Touched:Connect(function(hit)
	local character = hit.Parent
	if not character or character == seat.Parent then return end
	local human = character:FindFirstChild("Humanoid")
	if not human or not human:IsA("Humanoid") or human.Health <= 0 then return end
	if not allowed[string.lower(character.Name)] then
		human.Health = 0
		return
	end
	seat.Transparency = 1
	if pending then return end
	pending = true
	task.delay(7, function()
		pending = false
		if seat.Parent then seat.Transparency = 1 end
	end)
end)
