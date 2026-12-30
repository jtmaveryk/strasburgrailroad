-- Apply to the Rail Drive 765 after Cab765. Each ring closes the wheel face on both sides.
local ss=game:GetService("ServerStorage")
local model=ss.RailroadStock["765"]
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
assert(ss.Rail765Button.Model.Value==model and model:GetAttribute("RailDrive") and model:GetAttribute("NKP765Cab")==1)
local function finish(model)
 local changes={}
 for _,id in {"Lead","Trail0","Trail1"} do
  local axle=model[id.." axle"]
  local wheel=axle["NKP_"..id]
  local rim=axle["NKP_"..id.."_Rim"]
  assert(rim.SurfaceAppearance.ColorMap=="rbxassetid://119089014314188" and not rim.CanCollide)
  assert((wheel.Position-rim.Position).Magnitude<.001)
  -- Match both cut edges to the wheel after the two different trailing axle adjustments.
  local size=rim.MeshSize*(wheel.Size/wheel.MeshSize)
  assert((rim.Size-size).Magnitude<.05)
  changes[rim]=size
 end
 for rim,size in changes do
  rim.Size=size
  rim.SurfaceAppearance.Color=Color3.fromRGB(21,24,29)
  if rim.Name=="NKP_Lead_Rim" then
   rim.Size=size+Vector3.new(.012,.012,0)
   -- The pilot wheel has a 28-sided center and a 40-sided tire. Back the
   -- joint with a recessed black lip so daylight cannot show at the flats.
   local backing=rim.Parent:FindFirstChild("Pilot tire backing") or rim:Clone()
   backing.Name="Pilot tire backing"
   backing.Size=size-Vector3.new(.065,.065,.008)
   backing.CFrame=rim.CFrame
   backing.CanCollide,backing.CanTouch,backing.CanQuery=false,false,false
   backing.Massless=true
   backing.Parent=rim.Parent
  end
 end
end
finish(model)
return "Black pilot and trailing wheel faces fitted"
