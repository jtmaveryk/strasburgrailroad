-- Studio client. Isolated local text field for testing keyboard focus without submitting chat.
local step="focus"
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsClient() and game.PlaceId==5690559708)
local p=game.Players.LocalPlayer
local gui=p.PlayerGui:FindFirstChild("RailKeyTextTest")
local u=game:GetService("UserInputService")
if step=="focus" then
 assert(not gui and not u:GetFocusedTextBox())
 gui=Instance.new("ScreenGui")
 gui.Name="RailKeyTextTest"
 gui:SetAttribute("KeyTest",true)
 local box=Instance.new("TextBox")
 box.Name="Input"
 box.Position=UDim2.fromOffset(50,65)
 box.Size=UDim2.fromOffset(210,38)
 box.Text=""
 box.PlaceholderText="Cab keys input check"
 box.Parent=gui
 gui.Parent=p.PlayerGui
 box:CaptureFocus()
 task.wait(.2)
end
assert(gui and gui:GetAttribute("KeyTest"))
local data={focus=u:GetFocusedTextBox()==gui.Input,characters=#gui.Input.Text,typed=gui.Input.Text:lower()=="hb"}
if step=="remove" then
 gui.Input:ReleaseFocus(false)
 gui:Destroy()
 task.wait(.15)
 data.cleared=not gui.Parent and not u:GetFocusedTextBox()
end
return game.HttpService:JSONEncode(data)
