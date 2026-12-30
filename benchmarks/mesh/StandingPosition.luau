local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsServer() and game.PlaceId==5690559708 and game.CreatorId==445190)
local storage=game.ServerStorage
local users=game.Players:GetPlayers()
assert(#users==1)
local user=users[1]
local where="shed"
local char=user.Character
local human=char.Humanoid
local root=char.HumanoidRootPart
assert(not root.Anchored and not human.Sit and not human.SeatPart and human.Health>0)
local ground=if where=="shed" then Vector3.new(-702,1.25,-110) else Vector3.new(-170,1.25,-68)
local hit=workspace:Raycast(ground+Vector3.yAxis*10,Vector3.new(0,-14,0))
assert(hit and hit.Instance.CanCollide and hit.Normal.Y>.999 and math.abs(hit.Position.Y-ground.Y)<.01)
for _,m in workspace:GetChildren() do assert(not m:GetAttribute("StockId")) end
user:RequestStreamAroundAsync(ground,6)
char:PivotTo(CFrame.lookAt(ground+Vector3.yAxis*4,ground+Vector3.yAxis*4+Vector3.zAxis))
task.wait(2)
assert((root.Position-ground).Magnitude<6 and not root.Anchored and not human.SeatPart)
return game.HttpService:JSONEncode({position=tostring(root.Position),floor=human.FloorMaterial.Name,anchored=root.Anchored,speed=root.AssemblyLinearVelocity.Magnitude,health=human.Health})
