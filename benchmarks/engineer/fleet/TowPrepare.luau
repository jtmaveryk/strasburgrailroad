-- Run in Play Solo Server, then TowClient on Client and TowServer on Server.
assert(game.PlaceId==5690559708 and game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsServer() and game:GetService("RunService"):IsRunning() and #game.Players:GetPlayers()==1)
assert(not game.ReplicatedStorage:FindFirstChild("FleetTow"))
local event=Instance.new("RemoteFunction")
event.Name="FleetTow"
event.Parent=game.ReplicatedStorage
return "Ready to install client sampler"
