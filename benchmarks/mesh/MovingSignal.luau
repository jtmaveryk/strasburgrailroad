-- Studio server, occupied CabStart copy. Set step to arm once, read at each test boundary.
local step="read"
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning() and game.PlaceId==5690559708)
local players=game.Players:GetPlayers()
assert(#players==1)
local player=players[1]
local model,seat
for _,m in workspace:GetChildren() do
 if m:GetAttribute("CabTrial") then assert(not model) model=m end
end
assert(model and model:GetAttribute("SpawnedBy")==player.UserId)
for _,v in model:GetDescendants() do if v:GetAttribute("StockCab") then assert(not seat) seat=v end end
assert(seat and seat:IsA("VehicleSeat"))
local h=seat:GetAttribute("StockKeyH")
local b=seat:GetAttribute("StockKeyB")
local marker=model:FindFirstChild("BenchSignalLog")
local function track(k,source)
 if step~="arm" then return end
 local function record()
  if not marker.Parent then return end
  local name=k..(if source.IsPlaying then "On" else "Off")
  marker:SetAttribute(name,(marker:GetAttribute(name) or 0)+1)
 end
 source:GetPropertyChangedSignal("Playing"):Connect(record)
end
if step=="arm" then
 assert(not marker and seat.Occupant==player.Character.Humanoid)
 marker=Instance.new("Folder")
 marker.Name="BenchSignalLog"
 marker.Parent=model
 seat.Controller.OnServerEvent:Connect(function(who,packet)
  if who~=player or not marker.Parent or type(packet)~="table" then return end
  local key=if packet.Signal=="B" then "B" elseif packet.Signal=="H" then (if packet.Down then "Hold" else "Release") else "Power"
  marker:SetAttribute(key,(marker:GetAttribute(key) or 0)+1)
 end)
end
assert(marker)
local state={id=model:GetAttribute("StockId"),occupied=seat.Occupant==player.Character.Humanoid,
 panel=player.PlayerGui:FindFirstChild("Car")~=nil,whistle=h,bell=b,fx=0,horns=0,bells=0,loops=0,steam=false,
 proxySpeed=seat.Parent:FindFirstChild("GOING",true).MaxSpeed}
if step=="leave" then
 assert(state.occupied)
 player.Character.Humanoid.Sit=false
 task.wait(.55)
 state.occupied=seat.Occupant~=nil
 state.panel=player.PlayerGui:FindFirstChild("Car")~=nil
end
for _,v in model:GetDescendants() do
 if v:IsA("Sound") then
  if v.Parent==seat and v.Name:match("^Horn%d$") and v.SoundId~="" then
   track("Horn",v)
   if v.IsPlaying then state.horns+=1 end
  elseif v.Parent==seat and v.Name:match("^Bell%d$") and v.SoundId~="" then
   track("Bell",v)
   if v.IsPlaying then state.bells+=1 end
  elseif v.Name=="BellLoop" and v.SoundId~="" then
   track("Loop",v)
   if v.IsPlaying then state.loops+=1 end
  elseif v.Name=="Sound" and v.Parent.Name=="Whistle" and v.Parent.Parent==seat.Parent then
   track("Steam",v)
   state.steam=v.IsPlaying
   state.volume=v.Volume
  end
 elseif v:IsA("ParticleEmitter") and v.Parent.Name=="Whistle Emitter" and v.Enabled then state.fx+=1
 elseif v:GetAttribute("BellSwitch") then
  state.switch=v.Parent.Off.Value
  state.top=v.Parent.Parent.Top.Swing.Enabled
  state.clanger=v.Parent.Parent.Clanger.Swing.Enabled
 end
end
local proxy=seat.Parent:FindFirstChild("GOING",true)
state.direction=proxy.Throttle
state.velocity=proxy.AssemblyLinearVelocity.X
state.speed=proxy.AssemblyLinearVelocity.Magnitude
state.offset=proxy.Position.X-model:GetAttribute("TrialStart").X
state.owner=proxy:GetNetworkOwner()==player
state.motors={}
for _,v in model:GetDescendants() do
 if v:IsA("HingeConstraint") and v.ActuatorType==Enum.ActuatorType.Motor then
  table.insert(state.motors,v.AngularVelocity)
 end
end
table.sort(state.motors)
state.events=marker:GetAttributes()
return game.HttpService:JSONEncode(state)
