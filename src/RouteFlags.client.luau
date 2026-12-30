local tags = game:GetService("CollectionService")
local flags = {}

local function add(model)
	flags[model] = model:FindFirstChild("1") or false
end

tags:GetInstanceAddedSignal("RouteFlag"):Connect(add)
tags:GetInstanceRemovedSignal("RouteFlag"):Connect(function(model)
	flags[model] = nil
end)
for _, model in tags:GetTagged("RouteFlag") do add(model) end

while true do
	local camera = workspace.CurrentCamera
	local time = workspace:GetServerTimeNow()
	local active = false
	if camera then
		for model, previous in flags do
			local first = model:FindFirstChild("1")
			if not first then continue end
			if not previous or previous.Parent ~= model then
				previous = first
				flags[model] = first
			elseif previous ~= first and first.Transparency ~= 1 then
				-- The initially visible frame may stream in after another frame was selected.
				first.Transparency = 1
			end
			local near = (camera.CFrame.Position - first.Position).Magnitude < 600
			local index = if near then math.floor(time * (model:GetAttribute("FrameRate") or 24)) % 16 + 1 else 1
			local nextFrame = model:FindFirstChild(tostring(index))
			if nextFrame and (nextFrame ~= previous or nextFrame.Transparency ~= 0) then
				if previous and previous.Parent then previous.Transparency = 1 end
				nextFrame.Transparency = 0
				flags[model] = nextFrame
			end
			active = active or near
		end
	end
	task.wait(if active then 1/30 else 0.25)
end
