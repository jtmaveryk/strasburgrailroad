-- Run in Play Solo Server, then RoadClient on Client and RoadServer on Server.
assert(game.PlaceId==5690559708 and game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsServer() and game:GetService("RunService"):IsRunning() and #game.Players:GetPlayers()==1)
assert(not game.ReplicatedStorage:FindFirstChild("FleetRoad"))
local event=Instance.new("RemoteFunction")
event.Name="FleetRoad"
event.Parent=game.ReplicatedStorage
return "Ready to install client sampler"
