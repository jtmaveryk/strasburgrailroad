local pl=game.Players.LocalPlayer
local f=pl.PlayerGui.Car.Frame local s=f.Seat.Value local a
local train=s while train and not train:GetAttribute("StockId") do train=train.Parent end
for _,v in train:GetDescendants() do if v:HasTag("RailRolling") then a=v break end end
assert(a) local t={}
local function test(n,stop)
s.Controller:FireServer({Th=n/8,Rev=1,Br=1})
task.wait(1.25)
if stop then a:Stop() end
local p=a.TimePosition local max=0 local min=math.huge
for i=1,16 do task.wait(.06) max=math.max(max,a.PlaybackLoudness) min=math.min(min,a.PlaybackLoudness) end
table.insert(t,{n,s.AssemblyLinearVelocity.Magnitude,a.Volume,a.PlaybackSpeed,a.IsPlaying,p,a.TimePosition,min,max,s.Position.X})
end
test(1) test(3) test(3,true) test(0)
s.Controller:FireServer({Th=0,Rev=0,Br=1}) return game.HttpService:JSONEncode(t)
