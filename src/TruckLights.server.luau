local light = script.Parent
local part = light.Parent
local function update()
	light.Enabled = part.Material == Enum.Material.Neon
end
part:GetPropertyChangedSignal("Material"):Connect(update)
update()
