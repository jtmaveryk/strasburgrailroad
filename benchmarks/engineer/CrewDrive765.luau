-- Disposable solo Studio Play client. Use the engineer seat on a charged
-- 765 at the shed, exit door open, crossover set toward the main. Set the
-- three merge switches against this movement for the spring switch trial.
assert(game.PlaceId==5690559708 and game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsClient() and #game.Players:GetPlayers()==1)
local pl=game.Players.LocalPlayer
local gui=pl.PlayerGui
local m=workspace["765"]
local seat=m["GUI Drive"].Drive
local ctl=seat.Controller
assert(seat:GetAttribute("Ready") and seat.Occupant==pl.Character.Humanoid)
local function act(a,v) ctl:FireServer({Action=a,Value=v}) end
act("RevDn")
task.wait(.16)
for i=1,4 do act("BlendUp") task.wait(.2) end
local now=os.clock()
repeat task.wait(.1) until seat:GetAttribute("BrakeLine")<=1 or os.clock()-now>8
act("Power",.625)
local rows={} local peak,low,high=0,10,0
local body=m.Tender.AHandle local rear=m["TankWheel5 axle"].AHandle local front=m["TankWheel0 axle"].AHandle
local function sample()
 local p=rear.Position local roll=math.abs(math.deg(math.asin(body.CFrame.ZVector.Y)))
 local speed=seat.AssemblyLinearVelocity.Magnitude
 peak=math.max(peak,roll) low=math.min(low,p.Y,front.Position.Y) high=math.max(high,p.Y,front.Position.Y)
 return string.format("%.1f %.1f %.2f %.2f %.2f %.2f %.1f",os.clock()-now,p.X,p.Z,p.Y,front.Position.Y,roll,speed)
end
local target=0 local last=0
while os.clock()-now<110 do
 task.wait(.08)
 local line=sample()
 local speed=seat.AssemblyLinearVelocity.Magnitude
 local x=rear.Position.X
 local power=seat:GetAttribute("Regulator")
 if x<target or os.clock()-last>4 then table.insert(rows,line) target=x-45 last=os.clock() end
 if speed>16 and power>0 then act("Power",0) elseif speed<14 and power==0 then act("Power",.375) end
 if x< -1820 or low<2.84 or high>3.85 or peak>6 or not gui:FindFirstChild("Car") then break end
end
act("Brake",1) table.insert(rows,sample())
return game.HttpService:JSONEncode({roll=peak,min=low,max=high,rows=rows})
