local gate=workspace["Man Made Objects"]:FindFirstChild("Railroad Crossing Signal (w/Gate)")
local sensor=gate:FindFirstChild("Activate")
local box=gate.ControlBox
local a={}
local function snap(name) a[name]={box.IsOn.Value,box.CrossingValues.Gate.Value,box.CrossingValues.CrossingSignals.Value} end
local function fixture()
	local m=Instance.new("Model") m.Name="CrossingTestOnly"
	local tag=Instance.new("StringValue") tag.Name="Track" tag.Parent=m
	local v=Instance.new("Part") v.Size=Vector3.new(2,2,2) v.CanCollide=false v.Position=sensor.Position+Vector3.yAxis*3 v.Parent=m
	local mover=Instance.new("BodyPosition") mover.Position=sensor.Position mover.MaxForce=Vector3.one*1e6 mover.Parent=v
	m.Parent=workspace v:SetNetworkOwner(nil) game.Debris:AddItem(m,30)
	task.wait(1)
	return m
end
snap("before")
local first=fixture() snap("first")
first:Destroy()
task.wait(3)
local second=fixture()
task.wait(8)
snap("following")
second:Destroy()
task.wait(11)
snap("clear")
return game.HttpService:JSONEncode(a)
