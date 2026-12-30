local p=game.Players:GetPlayers()[1]
local char=p.Character local hrp=char.HumanoidRootPart local hum=char:FindFirstChildOfClass("Humanoid")
local m=workspace:FindFirstChild("SRC 90 Present Day")
local drive=m:FindFirstChild("Drive",true)
assert(drive and drive:GetAttribute("StockCab"))
hrp.Anchored=false
char:PivotTo(drive.CFrame+Vector3.yAxis*3)
drive:Sit(hum)
task.wait(.65)
local a={}
for _,child in p.PlayerGui:GetChildren() do if child.Name=="TrainGui" or child.Name=="Car" then table.insert(a,{child.Name,child.Enabled,tostring(child.Frame:FindFirstChild("Seat") and child.Frame.Seat.Value)}) end end
return game.HttpService:JSONEncode({drive.Occupant==hum,a})
