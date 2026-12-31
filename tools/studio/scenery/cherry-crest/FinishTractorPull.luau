local m = workspace.Scenery["Cherry Crest | Tractor Pull"]
local id = "rbxassetid://135864937514215"
local url = "rbxassetid://121003773822007"
local t = game:GetService("AssetService"):CreateEditableImageAsync(Content.fromUri(url))
assert(t.Size == Vector2.new(512, 384))
local sample = t:ReadPixelsBuffer(Vector2.new(32, 14), Vector2.one)
assert(buffer.readu8(sample, 0) < 120 and buffer.readu8(sample, 0) > 50)
t:Destroy()
local count = 0
for _, p in m:GetChildren() do
	if p:IsA("MeshPart") and p.TextureID == id and p:FindFirstChild("Original finish") then
		p.TextureID = url
		count += 1
	end
end
game.ChangeHistoryService:SetWaypoint("Cherry Crest | Deeper Tractor Pull enamel and timber")
return count
