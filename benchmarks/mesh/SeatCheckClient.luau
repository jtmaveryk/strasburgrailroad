local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and game.PlaceId==5690559708)
local action="before"
local player=game.Players.LocalPlayer
local c=assert(player.Character)
local h=c.Humanoid
if action=="prep" then
 assert(not h.SeatPart and h.Health>0)
 c.HumanoidRootPart.Anchored=false
 if workspace.StreamingEnabled then player:RequestStreamAroundAsync(Vector3.new(395,5,37),5) end
 return "ready"
end
if action=="arm" then
 local seat=assert(h.SeatPart)
 assert(not c:FindFirstChild("StudioPassengerJump"))
 local marker=Instance.new("StringValue") marker.Name="StudioPassengerJump" marker.Parent=c
 task.spawn(function()
  local deadline=os.clock()+8
  local peak=0
  while os.clock()<deadline and h.SeatPart==seat do
   run.Heartbeat:Wait()
   local speed=c.Head:GetVelocityAtPosition(c.Head.Position).Magnitude
   peak=math.max(peak,speed)
   if speed>5 then
    h.Jump=true
    task.wait(.5)
    if marker.Parent then
     marker.Value=game.HttpService:JSONEncode({fired=true,speed=speed,aboard=h.SeatPart==seat,active=c:FindFirstChild("RemainSeated")~=nil,canJump=h.Jump})
    end
    return
   end
  end
  if marker.Parent then marker.Value=game.HttpService:JSONEncode({fired=false,peak=peak}) end
 end)
 return '{"ready":true}'
elseif action=="read" then
 local marker=assert(c:FindFirstChild("StudioPassengerJump"))
 local deadline=os.clock()+6
 while marker.Value=="" and os.clock()<deadline do task.wait(.1) end
 local out=marker.Value
 marker:Destroy()
 return out
elseif action=="jump" then h.Jump=true task.wait(.85) end
if action=="before" then task.wait(.8) end
local count=0
local f=c:FindFirstChild("RemainSeated")
if f then count=f:GetAttribute("SeatChecks") end
local neighbor=0
for _,m in workspace:GetChildren() do
 if m:GetAttribute("PassengerRemovalTest")=="neighbor" then neighbor=#m:GetDescendants() end
end
return game.HttpService:JSONEncode({active=f~=nil,events=count,seated=h.SeatPart~=nil,nearby=neighbor,
 weld=f and f.Main.Seat.Value and f.Main.Seat.Value.Parent==h.SeatPart or false,
 health=h.Health,speed=c.Head:GetVelocityAtPosition(c.Head.Position).Magnitude,camera=workspace.CurrentCamera.CameraSubject==h})
