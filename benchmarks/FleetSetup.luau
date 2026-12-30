local p=game.Players.LocalPlayer
local root=p.Character:WaitForChild("HumanoidRootPart")
local origin=Vector3.new(-702,12,-68)
if workspace.StreamingEnabled then p:RequestStreamAroundAsync(origin,8) end
root.Anchored=true
root.CFrame=CFrame.new(origin)
return game.HttpService:JSONEncode({#workspace:GetDescendants(),#game.ReplicatedStorage:GetDescendants(),game.Stats:GetTotalMemoryUsageMb(),game.Stats.InstanceCount,workspace.StreamingEnabled,tostring(workspace.CurrentCamera.ViewportSize),tostring(settings().Rendering.QualityLevel)})
