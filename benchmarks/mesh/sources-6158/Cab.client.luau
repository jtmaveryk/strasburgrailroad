--SPACEK531
MAX_THROTTLE = 8
task.wait(.1)
script.Parent.Visible = true
player = game.Players.LocalPlayer
mouse = player:GetMouse()
TrainId = 0
local ref = script.Parent:WaitForChild("Seat")
local deadline = os.clock() + 5
while not ref.Value and os.clock() < deadline do task.wait(0.1) end
local Seat = ref.Value
if not Seat then script.Parent.Parent:Destroy() return end
TrainObj = Seat.Parent
ButtonLock = false
Reverser = 0
Throttle = 0
Brakef = 1
GuiName = script.Parent.TrainName
Th = script.Parent.NumberFrame
Rv = script.Parent.ReverserFrame
ImpButtons = {script.Parent.RevDn, script.Parent.RevUp, script.Parent.ThrDn, script.Parent.ThrUp}
BrakeBt = script.Parent.BrakeFrame.Frame
Needle = script.Parent.SpedometerFrame.Needle
CamToggle = false
CamBtn = script.Parent.CamToggle
CamBrick = TrainObj:FindFirstChild("Camera")
Camera = workspace.CurrentCamera
if not CamBrick then
	CamBtn:Destroy()
	CamBtn = nil
end


--APPLY GUI CHANGES
function watdo()
	Th.Frame:TweenPosition(UDim2.new(0,0,0,-322+Throttle*40),"Out", "Quad",0.3,true)
	Rv.Frame:TweenPosition(UDim2.new(0,0,0,-41+Reverser*40),"Out", "Quad",0.3,true)
	for _,i in pairs (ImpButtons) do
		if string.sub(i.Name,1,3) == "Rev" then
			if not ButtonLock then
				if Throttle == 0 then
					if string.sub(i.Name,4,5) == "Up" then
						i.BorderColor3 = Reverser > 0 and Color3.new(0.3,0.3,0.3) or Color3.new(1,0,0)
					else
						i.BorderColor3 = Reverser < 0 and Color3.new(0.3,0.3,0.3) or Color3.new(1,0,0)
					end
				else
					i.BorderColor3 = Color3.new(0.3,0.3,0.3)
				end
			else
				i.BorderColor3 =Color3.new(0.3,0.3,0.3)
			end
		else
			if not ButtonLock then
				if Reverser ~= 0 then
					if string.sub(i.Name,4,5) == "Up" then
						i.BorderColor3 = Throttle == 8 and Color3.new(0.3,0.3,0.3) or Color3.new(1,0,0)
					else
						i.BorderColor3 = Throttle == 0 and Color3.new(0.3,0.3,0.3) or Color3.new(1,0,0)
					end
				else
					i.BorderColor3 = Color3.new(0.3,0.3,0.3)
				end
			else
				i.BorderColor3 =Color3.new(0.3,0.3,0.3)
			end
		end
	end
	sendpacket()
end


--GET GUI BUTTONS
for _,i in pairs(ImpButtons) do
	i.MouseButton1Down:Connect(function()
		if not ButtonLock then
			if string.sub(i.Name,1,3) == "Rev" and Throttle == 0 then
				Reverser = string.sub(i.Name,4,5) == "Up" and Reverser+1 or Reverser-1
				if math.abs(Reverser) > 1 then
					Reverser = Reverser > 0 and 1 or -1
				end
				if Reverser == 0 then
					Throttle = 0
				end
				watdo()
			elseif string.sub(i.Name,1,3) == "Thr" and Reverser ~= 0 then
				Throttle = string.sub(i.Name,4,5) == "Up" and Throttle+1 or Throttle-1
				if math.abs(Throttle-4) > 4 then
					Throttle = Throttle > 0 and 8 or 0
				end
				watdo()
			end
		end
	end)
end


--SEND THE NORMAL PACKET
function sendpacket()
	Seat.Controller:FireServer({["Th"] = Throttle/MAX_THROTTLE, ["Rev"] = Reverser, ["Br"]=Brakef})
end

BrakeBt:GetPropertyChangedSignal("Position"):Connect(function()
	local ypos = BrakeBt.Position.Y.Offset
	local tots = BrakeBt.Parent.Size.Y.Offset-BrakeBt.Size.Y.Offset
	if ypos < 0 or ypos > tots then
		ypos = ypos > 0 and tots or 0
	end
	BrakeBt.Position = UDim2.new(0,0,0,ypos)
	Brakef = if tots > 0 then math.clamp(1-ypos/tots,0,1) else 1
	sendpacket()
end)

function SwitchCamera(out)
	if out then
		Camera.CameraType = "Track"
		Camera.CameraSubject = CamBrick
	else
		Camera.CameraType = "Custom"
		Camera.CameraSubject = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	end
end
script.Parent.Destroying:Connect(function()
	if CamToggle then SwitchCamera(false) end
end)

if CamBtn then
	CamBtn.MouseButton1Down:Connect(function()
		CamToggle = not CamToggle
		SwitchCamera(CamToggle)
	end)
end
while script.Parent and Seat.Parent do
	task.wait(1/20)
	local angle = math.round(Seat.AssemblyLinearVelocity.Magnitude * 3.6) - 180
	if Needle.Rotation ~= angle then Needle.Rotation = angle end
end
