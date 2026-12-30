-- Run after InstallWhistleLever765 in Studio Edit. All positions are absolute
-- in the authored seat or tender frame so a re-run preserves the closed pose.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local engine=game.ServerStorage.RailroadStock["765"]
local seat=engine["GUI Drive"].Drive
local lever=engine.WhistleLever
local joint=engine.AHandle.WhistleLever
local hub=lever.Rockshaft
local button=engine.Tender.Delete
local decal=button.Decal
assert(joint.Part1==hub and lever.PrimaryPart==hub and button.ClickDetector)
assert(engine.AHandle.LeftSash and engine.AHandle.RightSash)

-- The lever hangs from the roof rib, behind the instrument case. Keep the
-- rockshaft clear of the throttle linkage and support it at both ends.
local pivot=CFrame.new(seat.CFrame:PointToWorldSpace(Vector3.new(.985,7.07,-2.91)))
local shift=pivot.Position-(joint.Part0.CFrame*joint.C0).Position
lever:PivotTo(lever:GetPivot()+shift)
hub.Size=Vector3.new(1.22,.118,.118)
hub.CFrame=pivot*CFrame.new(0,0,-.49)*hub.CFrame.Rotation
joint.C0=joint.Part0.CFrame:ToObjectSpace(pivot)
joint.C1=hub.CFrame:ToObjectSpace(pivot)
local function mount(name,copy,offset,length)
	local part=engine:FindFirstChild(name) or engine[copy]:Clone()
	part.Name=name
	if length then part.Size=Vector3.new(length,part.Size.Y,part.Size.Z) end
	part.CFrame=pivot*CFrame.new(offset)*part.CFrame.Rotation
	part.Parent=engine
end
mount("Whistle hanger",nil,Vector3.new(0,.32,-.22),.64)
mount("Hanger foot",nil,Vector3.new(0,.64,-.22))
mount("Shaft bearing",nil,Vector3.new(0,0,-.235))
mount("Inner whistle hanger","Whistle hanger",Vector3.new(0,.50,-.92),1)
mount("Inner hanger foot","Hanger foot",Vector3.new(0,1,-.92))
mount("Inner shaft bearing","Shaft bearing",Vector3.new(0,0,-.92))
local grip=lever.NKP_WhistleLever
grip.Size=Vector3.new(.75,.163,.163)
grip.CFrame=pivot*CFrame.new(-.28,-3.205,0)*grip.CFrame.Rotation
local cap=lever["Grip end"]
cap.CFrame=pivot*CFrame.new(-.28,-3.605,0)*cap.CFrame.Rotation
grip.Material=Enum.Material.Wood
grip.Color=Color3.fromRGB(106,66,40)
cap.Color=lever["Top ferrule"].Color
seat:SetAttribute("WhistleThrow",.24)
seat:SetAttribute("WhistleGripOffset",pivot:PointToObjectSpace(grip.CabGrip.WorldPosition))

-- The integral pulls extend forward of the moving stile. Leave .08 stud
-- before the fixed front sash even at the end of the opening tween.
for _,side in {"Left","Right"} do
	engine.AHandle[side.."Sash"]:SetAttribute("Travel",2.79)
end

-- Same mounting point and physical envelope, with the graphic upright.
local rear=engine.Tender.AHandle.CFrame
button.Size=Vector3.new(1,1,.4)
button.CFrame=CFrame.lookAt(button.Position,button.Position-rear.RightVector,rear.UpVector)
decal.Face=Enum.NormalId.Front
decal.Rotation=0
return "765 lever, window stops and rear delete fitted"
