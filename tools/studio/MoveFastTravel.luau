-- Run in Edit to apply the bottom-left Fast Travel layout to StarterGui.
assert(game.PlaceId == 5690559708 and not game:GetService("RunService"):IsRunning())
local gui = game:GetService("StarterGui")
local button = gui["Fast Travel Menu"].Frame
local panel = gui.Teleport.Frame
local list = panel.ScrollingFrame
local gap = 4
local buttonHeight = button.Size.Y.Offset

button.AnchorPoint = Vector2.new(0, 1)
button.Position = UDim2.fromScale(0, 1)
panel.AnchorPoint = button.AnchorPoint
panel.Position = button.Position - UDim2.fromOffset(0, buttonHeight + gap)
panel.Size = UDim2.new(0, 232, 1, -buttonHeight - 2 * gap)

-- Show five rows when there is room and keep the header above the list.
local cap = panel:FindFirstChildOfClass("UISizeConstraint") or Instance.new("UISizeConstraint")
cap.MaxSize = Vector2.new(232, 40 + 5 * 50 + 7)
cap.Parent = panel
list.Position = UDim2.fromOffset(1, 40)
list.Size = UDim2.new(0, 229, 1, -47)
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.CanvasSize = UDim2.fromOffset(0, 0)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollBarThickness = 10

local trees = gui:FindFirstChild("Foliage Hider")
if trees then trees:Destroy() end
