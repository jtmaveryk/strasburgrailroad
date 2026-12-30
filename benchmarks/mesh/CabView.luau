-- Read the normal client speedometer and camera during the occupied cab test.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and run:IsRunning() and game.PlaceId==5690559708)
local player=game.Players.LocalPlayer
local character=assert(player.Character)
local cam=workspace.CurrentCamera
task.wait(.2)
local panel=player.PlayerGui:FindFirstChild("Car")
local result={type=cam.CameraType.Name,subject=cam.CameraSubject and cam.CameraSubject.Name or "none",
 panel=panel~=nil,avatar=cam.CameraSubject==character.Humanoid,sitting=character.Humanoid.Sit}
if panel then
 local f=panel.Frame
 local seat=f.Seat.Value
 local toggle=f:FindFirstChild("CamToggle")
 local target=seat and seat.Parent and seat.Parent:FindFirstChild("Camera")
 result.toggle=(toggle and toggle.Visible and toggle.Active) or false
 result.cameraPart=target~=nil
 result.onCamera=target~=nil and target==cam.CameraSubject
 result.needle=f.SpedometerFrame.Needle.Rotation
 if seat then
  result.speed=seat.AssemblyLinearVelocity.Magnitude
  result.expected=math.round(result.speed*3.6)-180
 end
end
return game:GetService("HttpService"):JSONEncode(result)
