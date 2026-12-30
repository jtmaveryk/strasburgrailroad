-- Check this before a ride. This is read-only. Do not reassign the slab by string.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId==5690559708)
local json=game.HttpService
local function crossingRoad()
 local seen
 for _,p in workspace["Man Made Objects"]:GetChildren() do
  if p:IsA("Part") and (p.Position-Vector3.new(-10014.44,24.76,129.82)).Magnitude<.3 then
   assert(not seen and (p.Size-Vector3.new(1778,7,28.25)).Magnitude<.05 and p.Anchored and p.CanCollide)
   seen=p
  end
 end
 return assert(seen,"Missing crossing")
end

local road=crossingRoad() local ps=game:GetService("PhysicsService")
local rail=workspace.Track:FindFirstChild("MeshRail",true) local glider
 
for _,p in workspace:GetDescendants() do if p:IsA("BasePart") and p.CanCollide and p.CollisionGroup=="train" then glider=p break end end
return json:JSONEncode({group=road.CollisionGroup,id=road.CollisionGroupId,guide=glider.CollisionGroup,rail=rail.CollisionGroupId,slabToGuide=road:CanCollideWith(glider),slabToRail=road:CanCollideWith(rail),guideToRail=rail:CanCollideWith(glider),creator=game.CreatorId})
