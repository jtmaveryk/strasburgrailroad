-- Studio client test for unoccupied keyboard and stale cab requests on our own test copy.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId==5690559708)
local p=game.Players.LocalPlayer
assert(not p.Character.Humanoid.SeatPart and not p.PlayerGui:FindFirstChild("Car"))
for _,model in workspace:GetChildren() do
 if model:GetAttribute("CabTrial") and model:GetAttribute("SpawnedBy")==p.UserId then
  for _,seat in model:GetDescendants() do
   if seat:GetAttribute("StockCab") then
    assert(not seat.Occupant)
    seat.Controller:FireServer({Signal="H",Down=true})
    seat.Controller:FireServer({Signal="B"})
    task.wait(.25)
    return "Done"
   end
  end
 end
end
return "Missing"
