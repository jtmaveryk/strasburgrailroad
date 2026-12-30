-- Studio Play Client. Confirm the actual visible controls and driver before a button is pressed.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and run:IsRunning() and game.PlaceId==5690559708)
local pl=game.Players.LocalPlayer
local panel=assert(pl.PlayerGui:WaitForChild("Car",5))
local f=panel:WaitForChild("Frame")
local deadline=os.clock()+4
while not (panel.Enabled and f.Visible and f.Seat.Value and pl.Character.Humanoid.SeatPart==f.Seat.Value) do
 if os.clock()>deadline then return "Driver panel unavailable" end
 task.wait(.1)
end
local controls={}
for _,name in {"RevUp","ThrUp","ThrDn","RevDn"} do
 local b=f:FindFirstChild(name)
 assert(b and b.Visible and b:IsA("GuiButton") and b.Active)
 local pt=b.AbsolutePosition+b.AbsoluteSize*.5
 assert(pt.X>=0 and pt.X<workspace.CurrentCamera.ViewportSize.X and pt.Y>=0 and pt.Y<workspace.CurrentCamera.ViewportSize.Y)
 controls[name]={pt.X,pt.Y}
end
return game.HttpService:JSONEncode({controls=controls,caption=f.TrainName.Text,seat=f.Seat.Value.Name})
