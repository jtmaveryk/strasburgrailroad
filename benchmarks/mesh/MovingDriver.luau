local run=game:GetService("RunService")
assert(run:IsRunning() and run:IsStudio() and run:IsClient() and game.PlaceId==5690559708)
local me=game.Players.LocalPlayer
local human=me.Character.Humanoid
assert(human.Health>0 and not human.Sit and not human.SeatPart and not me.PlayerGui:FindFirstChild("Car"))
assert(not me.PlayerScripts:FindFirstChild("RailPassengerSample") and not game:GetService("UserInputService"):GetFocusedTextBox())
workspace.CurrentCamera.CameraType=Enum.CameraType.Custom
workspace.CurrentCamera.CameraSubject=human
me.Character.HumanoidRootPart.Anchored=false
return "ready"
