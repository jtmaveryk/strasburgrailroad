local sound = script.Parent
local part = sound.Parent
local function update()
	if part.Material == Enum.Material.Neon then
		sound:Play()
	else
		sound:Stop()
	end
end
part:GetPropertyChangedSignal("Material"):Connect(update)
update()
