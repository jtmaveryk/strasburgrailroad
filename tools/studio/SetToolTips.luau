-- Apply in Studio Edit after installing the player tools.
assert(game.PlaceId == 5690559708 and not game:GetService("RunService"):IsRunning())
local scripts = game:GetService("ServerScriptService")
local storage = game:GetService("ServerStorage")
local tips = {
	[scripts.ClickSwitch["Track Switch"]] = "Change the route at a track switch.",
	[scripts.TrainRemote["Train Remote"]] = "Control a locomotive from a distance.",
	[scripts.Rerail.Rerail] = "Place a train back on the rails.",
	[storage.Presidents_Car_Ticket] = "Access the President’s Car.",
	[storage.First_Class_Ticket] = "Access first-class coaches.",
}
for tool, description in tips do
	tool.ToolTip = description
end
