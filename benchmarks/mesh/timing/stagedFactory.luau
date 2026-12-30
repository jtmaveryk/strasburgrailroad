local Retirement = require(script.Parent:WaitForChild("StockRetirement"))
local Controls = require(script.Parent:WaitForChild("StockControls"))
local Rig = require(script.Parent:WaitForChild("StockRig"))
local Factory = {}

local function activate(model, player, confirm)
	if player then model:SetAttribute("SpawnedBy", player.UserId) end
	local objects = model:GetDescendants()
	Controls.bind(model, objects)
	-- Clone and physics registration are both expensive. Avoid paying for both in one frame.
	if #objects > 1100 then task.wait() task.wait() end
	local function register()
		if confirm then
			local reason = confirm()
			if reason then return reason end
		end
		model.Parent = workspace
		Retirement.track(model, player, objects)
	end
	local reason = Rig.assemble(model, objects, register)
	if reason then return reason end
	if model:GetAttribute("UsesStockMouse") and not workspace:GetAttribute("RailStockMouse") then
		workspace:SetAttribute("RailStockMouse", true)
	end
	local smoke = model:FindFirstChild("Idle_Smoke", true)
	local sound = smoke and smoke:FindFirstChild("Loop")
	if sound and sound:IsA("Sound") and sound.SoundId ~= "" then sound:Play() end
end

function Factory.spawn(template, player, confirm)
	local model = template:Clone()
	local ok, reason = pcall(activate, model, player, confirm)
	if not ok or reason then
		model:Destroy()
		if not ok then error(reason) end
		return nil, reason
	end
	return model
end

return Factory
