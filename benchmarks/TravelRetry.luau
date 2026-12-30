-- Studio Play client. Simulate an unloaded floor above East Strasburg and immediately click that button.
assert(game.PlaceId==5690559708 and game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsClient())
local p=game.Players.LocalPlayer
local panel=p.PlayerGui.Teleport
local button=panel.Frame.ScrollingFrame["East Stras"]
local cf=p.Character.HumanoidRootPart.CFrame
local original=button.LocalScript.Place.Value
local result={}
panel.Enabled=true
panel.Frame.ScrollingFrame.CanvasPosition=Vector2.zero
button.LocalScript.Place.Value=Vector3.new(original.X,original.Y+350,original.Z)
panel:SetAttribute("MissResult",nil)
local conn
conn=button:GetPropertyChangedSignal("Text"):Connect(function()
	if button.Text=="Try again" then
		local root=p.Character:FindFirstChild("HumanoidRootPart")
		result.retry=true
		result.menuVisible=panel.Enabled
		result.displacement=(root.Position-cf.Position).Magnitude
		result.protected=result.menuVisible and result.displacement<1
		panel:SetAttribute("MissResult",game.HttpService:JSONEncode(result))
		button.LocalScript.Place.Value=original
		conn:Disconnect()
	end
end)
task.delay(14,function()
	if conn.Connected then conn:Disconnect() end
	if button.Parent then button.LocalScript.Place.Value=original end
end)
task.wait(.2)
return game.HttpService:JSONEncode({button.Text,tostring(button.AbsolutePosition)})
