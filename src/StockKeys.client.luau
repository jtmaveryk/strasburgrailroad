-- A single keyboard listener per player. Controls are active only for the occupied cab.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer
local held, heldKey, seatChanged
local bellPressed = false

local function releaseWhistle()
	local controller = held
	held, heldKey = nil, nil
	if seatChanged then
		seatChanged:Disconnect()
		seatChanged = nil
	end
	if controller and controller.Parent then
		controller:FireServer({Signal = "H", Down = false})
	end
end

local function releaseKeys()
	bellPressed = false
	releaseWhistle()
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	local key = input.KeyCode
	if key ~= Enum.KeyCode.H and key ~= Enum.KeyCode.B then return end
	if UserInputService:GetFocusedTextBox() or GuiService.MenuIsOpen then return end
	local character = player.Character
	local human = character and character:FindFirstChildOfClass("Humanoid")
	if not human or human.Health<=0 then return end
	local car = player.PlayerGui:FindFirstChild("Car")
	local remote = car and car:GetAttribute("RemoteCab") and car:FindFirstChild("RemoteState")
	local seat = remote or human.SeatPart
	if not seat or not seat:GetAttribute("StockCab") then return end
	local controller = seat:FindFirstChild("Controller")
	if not controller or not controller:IsA("RemoteEvent") then return end
	if key == Enum.KeyCode.H then
		if held or not seat:GetAttribute("StockKeyH") then return end
		held, heldKey = controller, key
		if remote then
			seatChanged = remote.AncestryChanged:Connect(function()
				if not remote:IsDescendantOf(player.PlayerGui) then releaseWhistle() end
			end)
		else
			seatChanged = human:GetPropertyChangedSignal("SeatPart"):Connect(function()
				if human.SeatPart ~= seat then releaseWhistle() end
			end)
		end
		controller:FireServer({Signal = "H", Down = true})
	elseif key == Enum.KeyCode.B and not bellPressed and seat:GetAttribute("StockKeyB") then
		bellPressed = true
		controller:FireServer({Signal = "B"})
	end
end)

-- Always accept release, including when a text box or the escape menu consumed the key-up.
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == heldKey then releaseWhistle()
	elseif input.KeyCode == Enum.KeyCode.B then bellPressed = false end
end)
UserInputService.WindowFocusReleased:Connect(releaseKeys)
UserInputService.TextBoxFocused:Connect(releaseKeys)
GuiService.MenuOpened:Connect(releaseKeys)
player.CharacterRemoving:Connect(releaseKeys)
