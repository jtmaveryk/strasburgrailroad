local Retirement = require(script.Parent:WaitForChild("StockRetirement"))
local Controls = require(script.Parent:WaitForChild("StockControls"))
local Rig = require(script.Parent:WaitForChild("StockRig"))
local Factory = {}

local RunService = game:GetService("RunService")
local phased = {["stock-026"] = 7, ["stock-029"] = 9, ["stock-056"] = 5}

-- These coach sets are independent, anchored cars. Split physics registration across
-- frames while retaining their original order. Release them together in StockRig.
local function register(model, objects)
 local expected = phased[model:GetAttribute("StockId")]
 if not expected or model:GetAttribute("RailMeshVersion") ~= 1 or model.PrimaryPart then
  model.Parent = workspace
  return
 end
 local cars = {}
 for _, child in model:GetChildren() do
  if child:IsA("Model") then
   table.insert(cars, child)
  elseif child:IsA("BasePart") then
   model.Parent = workspace
   return
  end
 end
 if #cars ~= expected then model.Parent = workspace return end
 for _, part in objects do
  if part:IsA("BasePart") and (not part.Anchored or part:IsA("VehicleSeat")) then
   model.Parent = workspace
   return
  end
 end
 -- Keep the first car in place, and retain a reference to each detached car for cleanup.
 local ok, err = pcall(function()
  for i=2,#cars do cars[i].Parent = nil end
  model.Parent = workspace
  for i=2,#cars do
   if i==2 or i%2==0 then RunService.Heartbeat:Wait() end
   assert(model.Parent == workspace and cars[i-1].Parent == model, "Car removed during registration")
   cars[i].Parent = model
  end
 end)
 if not ok then
  for _, car in cars do
   if car.Parent == nil then car:Destroy() end
  end
  error(err)
 end
end

local function activate(model, player, confirm)
	if player then model:SetAttribute("SpawnedBy", player.UserId) end
	local objects = model:GetDescendants()
	Controls.bind(model, objects)
	-- Clone and physics registration are both expensive. Avoid paying for both in one frame.
	if #objects > 1100 then task.wait() task.wait() end
	if confirm then
		local reason = confirm()
		if reason then return reason end
	end
	register(model, objects)
	Retirement.track(model, player, objects)
	Rig.assemble(model, objects)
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
