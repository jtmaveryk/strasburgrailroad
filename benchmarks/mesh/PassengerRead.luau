local run=game:GetService("RunService")
assert(run:IsClient() and run:IsStudio() and game.PlaceId==5690559708)
local p=assert(game.Players.LocalPlayer.PlayerScripts:FindFirstChild("RailPassengerSample"))
assert(p:GetAttribute("StudioSample") and p:IsA("StringValue"))
local result=p.Value
p:Destroy()
return if result=="" then game.HttpService:JSONEncode({passed=false,error="No complete sample"}) else result
