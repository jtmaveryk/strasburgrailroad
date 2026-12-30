-- 765's hanging whistle lever, built relative to the authored engineer's seat.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local m=game.ServerStorage.RailroadStock["765"]
assert(m:GetAttribute("RailDrive") and not m:FindFirstChild("WhistleLever"))
local seat=m["GUI Drive"].Drive
local pivot=seat.CFrame:PointToWorldSpace(Vector3.new(.985,7.24,-3.22))
local assembly=Instance.new("Model")
assembly.Name="WhistleLever"
local iron=Color3.fromRGB(53,49,44)
local steel=Color3.fromRGB(107,103,91)
local bronze=Color3.fromRGB(142,107,57)
local function span(parent,name,a,b,width,depth,color)
	local axis=(b-a).Unit
	local y=if math.abs(axis.Y)>.92 then Vector3.xAxis else Vector3.yAxis
	local z=axis:Cross(y).Unit
	local p=Instance.new("Part")
	p.Name=name
	if not depth then p.Shape=Enum.PartType.Cylinder end
	p.Size=Vector3.new((b-a).Magnitude,width,depth or width)
	p.CFrame=CFrame.fromMatrix(pivot+(a+b)*.5,axis,z:Cross(axis),z)
	p.Material=Enum.Material.Metal
	p.Color=color
	p.Anchored,p.Massless=true,true
	p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,false
	p.Parent=parent
	return p
end
local v=Vector3.new
span(m,"Whistle hanger",v(0,0,-.18),v(0,.85,-.18),.22,.13,iron)
span(m,"Hanger foot",v(-.22,.78,-.18),v(.22,.78,-.18),.09,.35,iron)
span(m,"Shaft bearing",v(0,0,-.36),v(0,0,-.085),.31,nil,bronze)
local hub=span(assembly,"Rockshaft",v(0,0,-2.72),v(0,0,.12),.118,nil,steel)
span(assembly,"Lever boss",v(0,0,-.09),v(0,0,.09),.26,nil,iron)
span(assembly,"Pivot nut",v(0,0,.09),v(0,0,.15),.13,nil,bronze)
span(assembly,"Whistle arm",v(0,.01,0),v(-.08,-2.46,0),.108,.073,iron)
span(assembly,"Bent shank",v(-.08,-2.43,0),v(-.28,-2.77,0),.105,.073,iron)
span(assembly,"Top ferrule",v(-.28,-2.74,0),v(-.28,-2.835,0),.185,nil,bronze)
local grip=span(assembly,"NKP_WhistleLever",v(-.28,-2.83,0),v(-.28,-3.65,0),.163,nil,Color3.fromRGB(72,61,50))
span(assembly,"Grip end",v(-.28,-3.63,0),v(-.28,-3.72,0),.20,nil,steel)
local pick=Instance.new("Attachment")
pick.Name="CabGrip"
pick.Parent=grip
local joint=Instance.new("Motor6D")
joint.Name="WhistleLever"
joint.Part0,joint.Part1=m.AHandle,hub
joint.C0=m.AHandle.CFrame:ToObjectSpace(CFrame.new(pivot))
joint.C1=hub.CFrame:ToObjectSpace(CFrame.new(pivot))
assembly.PrimaryPart=hub
assembly.Parent=m
joint.Parent=m.AHandle
seat:SetAttribute("WhistleLever",true)
return #assembly:GetChildren()
