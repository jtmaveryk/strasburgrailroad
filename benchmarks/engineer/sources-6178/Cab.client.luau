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
local v2 = Seat:GetAttribute("EngineerV2") == true
local input = game:GetService("UserInputService")
local menu = game:GetService("GuiService")
local human = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
local function active()
	return human and human.Health > 0 and human.SeatPart == Seat and Seat:IsDescendantOf(workspace)
end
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


local cameraToggle = if v2 then player.PlayerScripts:WaitForChild("EngineerView",5) else nil
local readout, gauge, state, pressure, brakeLabel, brakeMeter
local warning, warnUntil = "", 0
local function hint(message)
	warning, warnUntil = message, os.clock()+1.65
end
local held, nextRepeat
local function action(name)
	if not active() or ButtonLock then return end
	if name == "RevUp" or name == "RevDn" then
		if Throttle ~= 0 then hint("Close throttle first") return end
		if v2 and Seat.AssemblyLinearVelocity.Magnitude > 0.45 then hint("Stop to shift") return end
		Reverser = math.clamp(Reverser + (if name == "RevUp" then 1 else -1), -1, 1)
	elseif name == "ThrUp" then
		if Reverser == 0 then hint("E forward   Q reverse") return end
		if v2 then Brakef = 0 end
		Throttle = math.min(Throttle + 1, MAX_THROTTLE)
	elseif name == "ThrDn" then
		if Throttle == 0 and v2 then Brakef = math.min(1, Brakef + 0.25) end
		Throttle = math.max(Throttle - 1, 0)
	elseif name == "Apply" and v2 then
		held = nil
		Throttle = 0
		Brakef = math.min(1, Brakef + 0.25)
	elseif name == "Release" and v2 then
		Brakef = math.max(0, Brakef - 0.25)
	elseif name == "Sand" and v2 then
		sendpacket(true)
		return
	else return end
	warnUntil = 0
	watdo()
end

function sendpacket(sand)
	if active() then Seat.Controller:FireServer({Th=Throttle/MAX_THROTTLE, Rev=Reverser, Br=Brakef, Sand=sand == true}) end
end

local map = {[Enum.KeyCode.Q]="RevDn", [Enum.KeyCode.E]="RevUp", [Enum.KeyCode.W]="ThrUp", [Enum.KeyCode.S]="ThrDn"}
if v2 then
	map[Enum.KeyCode.F], map[Enum.KeyCode.R], map[Enum.KeyCode.X] = "Apply", "Release", "Sand"
end
local function clear() held = nil end
local bindings = {
	input.InputBegan:Connect(function(key, processed)
		local name = map[key.KeyCode]
		if not name or processed or menu.MenuIsOpen or input:GetFocusedTextBox() or not active() then return end
		action(name)
		if name:sub(1,3) == "Thr" then held, nextRepeat = key.KeyCode, os.clock()+0.43 end
	end),
	input.InputEnded:Connect(function(key) if key.KeyCode == held then clear() end end),
	input.WindowFocusReleased:Connect(clear),
	input.TextBoxFocused:Connect(clear),
	menu.MenuOpened:Connect(clear),
}
local function unbind()
	if cameraToggle and CamToggle then cameraToggle:Fire(Seat,false) end
	clear()
	for _,connection in bindings do connection:Disconnect() end
end
script.Destroying:Connect(unbind)
for _,button in ImpButtons do
	button.MouseButton1Down:Connect(function() action(button.Name) end)
end

if v2 then
	local frame = script.Parent
	for _,obj in frame:GetChildren() do
		if obj:IsA("GuiObject") then obj.Visible = false end
	end
	local ink = Color3.fromRGB(18,32,30)
	local brass = Color3.fromRGB(242,197,119)
	local paper = Color3.fromRGB(255,248,225)
	local panel = Color3.fromRGB(46,68,63)
	local function round(item,radius)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0,radius)
		corner.Parent = item
	end
	frame.Style = Enum.FrameStyle.Custom
	frame.BackgroundColor3, frame.BackgroundTransparency, frame.BorderSizePixel = ink, 0.03, 0
	frame.AnchorPoint, frame.Position, frame.Size = Vector2.new(1,0.5), UDim2.new(1,-14,0.5,0), UDim2.fromOffset(254,352)
	round(frame,10)
	local scale = Instance.new("UIScale",frame)
	local function resize()
		local dims = Camera.ViewportSize
		scale.Scale = math.min(1,(dims.Y-28)/352, dims.X/628)
	end
	resize()
	table.insert(bindings, Camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize))
	local function item(name,txt,x,y,w,h,size,button)
		local b = Instance.new(if button then "TextButton" else "TextLabel")
		b.Name = name
		b.Position, b.Size = UDim2.fromOffset(x,y), UDim2.fromOffset(w,h)
		b.BorderSizePixel, b.BackgroundColor3, b.BackgroundTransparency = 0, panel, if button then 0 else 1
		b.Font, b.TextSize, b.Text = Enum.Font.GothamMedium, size, txt
		b.TextColor3 = paper
		b.ZIndex = 5
		if button then
			round(b,5)
			b.Activated:Connect(function()
				if name=="View" then
					CamToggle = not CamToggle
					SwitchCamera(CamToggle)
				elseif name=="Bell" and active() then
					Seat.Controller:FireServer({Signal="B"})
				elseif name~="Whistle" then action(name) end
			end)
		end
		b.Parent = frame
		return b
	end
	item("Title","NO. 90     /     ENGINEER V2",10,7,234,24,14).TextColor3 = brass
	readout = item("Speed","0.0 MPH",10,30,140,40,23)
	gauge = item("Gear","NEUTRAL",147,35,99,29,14)
	state = item("Status","",8,69,238,21,13)
	state.TextColor3 = brass
	pressure = item("Steam","",10,93,234,20,13)
	brakeLabel = item("Air","",10,114,234,19,13)
	local track = item("Track","",14,138,226,5,1)
	track.BackgroundTransparency=0
	brakeMeter = Instance.new("Frame",track)
	brakeMeter.BorderSizePixel, brakeMeter.BackgroundColor3, brakeMeter.ZIndex = 0, brass, 6
	for i,row in {{"RevDn","Q   Reverse","RevUp","E   Forward"},{"ThrDn","S   Power −","ThrUp","W   Power +"},
		{"Apply","F   Brake +","Release","R   Brake −"},{"Sand","X   Sand","View","Cab view"}} do
		item(row[1],row[2],12,153+(i-1)*38,112,33,13,true)
		item(row[3],row[4],130,153+(i-1)*38,112,33,13,true)
	end
	local heldSignal
	local function stopSignal()
		if not heldSignal then return end
		heldSignal = nil
		if active() then Seat.RemoteEvent:FireServer({Whistle=false}) end
	end
	local whistle = item("Whistle","H   Whistle",12,305,112,34,13,true)
	whistle.TextColor3 = brass
	whistle.InputBegan:Connect(function(key)
		if not active() or heldSignal then return end
		if key.UserInputType == Enum.UserInputType.MouseButton1 or key.UserInputType == Enum.UserInputType.Touch then
			heldSignal = key
			Seat.RemoteEvent:FireServer({Whistle=true})
		end
	end)
	table.insert(bindings,input.InputEnded:Connect(function(key) if key == heldSignal then stopSignal() end end))
	table.insert(bindings,input.WindowFocusReleased:Connect(stopSignal))
	table.insert(bindings,menu.MenuOpened:Connect(stopSignal))
	item("Bell","B   Bell",130,305,112,34,13,true).TextColor3 = brass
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
	if v2 then
		if cameraToggle then cameraToggle:Fire(Seat,out) end
		return
	end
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
while script.Parent and Seat.Parent and human and human.Parent do
	task.wait(1/20)
	local now = os.clock()
	if held and now >= nextRepeat then
		if not input:IsKeyDown(held) or input:GetFocusedTextBox() or menu.MenuIsOpen then clear()
		else action(map[held]) nextRepeat = now+0.22 end
	end
	if v2 then
		local speed = math.abs(Seat.AssemblyLinearVelocity:Dot(Seat.CFrame.LookVector))
		readout.Text = string.format("%.1f MPH",speed * (56/12)/6.4 * 3600/5280)
		local rev = Seat:GetAttribute("Direction") or 0
		gauge.Text = if rev==0 then "NEUTRAL" elseif rev==1 then "FORWARD" else "REVERSE"
		local line = (Seat:GetAttribute("BrakeLine") or 20)*5
		local power = Seat:GetAttribute("Regulator") or 0
		local slip = Seat:GetAttribute("Slipping")
		state.Text = if now < warnUntil then warning elseif slip then "WHEEL SLIP   •   X to sand"
			elseif Seat:GetAttribute("Sanding") then "SANDING" elseif line>0 then "BRAKING"
			elseif power==0 then (if speed>0.5 then "COASTING" else "READY") else "UNDER POWER"
		pressure.Text = string.format("Steam %d%%      Throttle %d / 8", Seat:GetAttribute("Pressure") or 100,power)
		brakeLabel.Text = string.format("Brake %d / 4      Applied %d%%", Seat:GetAttribute("Brake") or 0,line)
		brakeMeter.Size = UDim2.fromScale(line/100,1)
	end
	local angle = math.round(Seat.AssemblyLinearVelocity.Magnitude * 3.6) - 180
	if Needle.Rotation ~= angle then Needle.Rotation = angle end
end
unbind()
