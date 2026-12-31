assert(game.PlaceId == 5690559708 and not game:GetService("RunService"):IsRunning())
local A = game:GetService("AssetService")
local history = game:GetService("ChangeHistoryService")
local scenery = workspace.Scenery
local ref = scenery["Cherry Crest | Welcome to the Barnyard"].PaintedPlanks
local sign = scenery["Cherry Crest | Farm Tour Wagon Ride"]
local board, old = sign.EnamelBoard, sign.WagonLettering
local function check()
	assert(board.Parent == sign and old.Parent == sign and sign.PrimaryPart == board)
	assert(
		board.MeshId == "rbxassetid://135359521737449"
			and old.MeshId == "rbxassetid://112391269806101"
			and ref.MeshId == "rbxassetid://74649844250276"
	)
end
check()
local art = A:CreateMeshPartAsync(
	Content.fromAssetId(92722273167727),
	{ RenderFidelity = Enum.RenderFidelity.Precise, CollisionFidelity = Enum.CollisionFidelity.Box }
)
local artSize = Vector3.new(12.031700134277344, 3.2486026287078857, 0.11580000817775726)
assert((art.MeshSize - artSize).Magnitude < 0.01)
check()
local cf = board.CFrame
local size = board.Size
local scale = size.X / 12.868
local expected = cf * CFrame.new(Vector3.new(0.08085012435913086, 0.1109386682510376, -0.14310000091791153) * scale)
local orig = sign.TourFrame.CFrame
history:SetWaypoint("Before red wagon ride panel")
board:ApplyMesh(ref)
board.Size = size
board.CFrame = cf
board.Color = ref.Color
board.Material = ref.Material
board.MaterialVariant = ref.MaterialVariant
board.Name = "PaintedPlanks"
old:ApplyMesh(art)
old.Size = artSize * scale
old.CFrame = expected
old.Name = "TourRelief"
old.Color = Color3.new(1, 1, 1)
old.Material = Enum.Material.SmoothPlastic
art:Destroy()
history:SetWaypoint("Match Farm Tour to red Barnyard sign")
return game.HttpService:JSONEncode({
	board.MeshId,
	old.MeshId,
	board.Anchored,
	old.Anchored,
	tostring(old.Size),
	old.RenderFidelity.Name,
	board.RenderFidelity.Name,
	tostring(sign:GetPivot()),
	tostring(sign:GetExtentsSize()),
	orig == sign.TourFrame.CFrame,
})
