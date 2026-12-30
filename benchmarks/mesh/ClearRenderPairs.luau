-- Studio Play server. Discard only this test's temporary inert comparison models.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning() and game.PlaceId==5690559708)
local folder=game.ReplicatedStorage:FindFirstChild("RailRenderPairs")
if not folder then return "absent" end
assert(folder:GetAttribute("RenderTrial") and #folder:GetDescendants()==folder:GetAttribute("CheckDescendants"))
for _,m in folder:GetChildren() do assert(m.Name:match("^stock%-%d%d%d[AB]$") and m:GetAttribute("CheckParts")) end
folder:Destroy()
return "clean"
